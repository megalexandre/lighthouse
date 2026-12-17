// Measures how long the web app takes to load in a fresh, uncached page (what
// Ctrl+F5 does), in headless Chrome driven over the DevTools protocol. No npm
// packages: Node's own WebSocket. tool/web_load_time.sh serves the build and
// runs this; it can also run alone against any server:
//
//   node tool/web_load_time.mjs <url> [runs]
//
// LOAD_MBPS=20 emulates a link of that many megabits per second each way,
// with 40 ms of latency: the local server alone costs nothing.
//
// Reports, per run and as a median: first byte, DOMContentLoaded, load, and
// Flutter's first frame (the engine's `flutter-first-frame` event, sent once
// the first frame has been drawn). Then, for the last run: the requests by
// how long they took, the bytes per kind, the hosts other than the app's
// own, and the app's log lines with the time they were printed.
//
// Headless Chrome draws with SwiftShader (the CPU), slower than a real GPU:
// the first frame here is an upper bound. The server is local, so the
// network costs nothing; the bytes say what a real network would add.
import { spawn } from 'node:child_process';
import { mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const url = process.argv[2];
const runs = Number(process.argv[3] ?? 3);
if (!url || !(runs > 0)) {
  console.error('usage: node tool/web_load_time.mjs <url> [runs]');
  process.exit(2);
}
const chromePath = process.env.CHROME_EXECUTABLE;
if (!chromePath) {
  console.error('CHROME_EXECUTABLE is not set (the dev container sets it).');
  process.exit(2);
}
const timeoutMs = Number(process.env.LOAD_TIMEOUT_MS ?? 120_000);
const mbps = Number(process.env.LOAD_MBPS ?? 0);

// --- Chrome and the protocol ------------------------------------------------

function launchChrome() {
  const profile = mkdtempSync(join(tmpdir(), 'lh-load-'));
  const chrome = spawn(chromePath, [
    '--headless=new',
    '--no-sandbox', // a container has no user namespaces for it
    '--remote-debugging-port=0',
    `--user-data-dir=${profile}`,
    '--no-first-run',
    '--no-default-browser-check',
    '--use-angle=swiftshader',
    '--enable-unsafe-swiftshader', // WebGL for CanvasKit without a GPU
    '--window-size=1920,1080',
    'about:blank',
  ], { stdio: ['ignore', 'ignore', 'pipe'] });
  const endpoint = new Promise((resolve, reject) => {
    let err = '';
    chrome.stderr.on('data', (chunk) => {
      err += chunk;
      const m = err.match(/DevTools listening on (ws:\/\/\S+)/);
      if (m) resolve(m[1]);
    });
    chrome.on('exit', (code) => reject(new Error(`Chrome exited (${code}):\n${err}`)));
  });
  const exited = new Promise((resolve) => chrome.on('exit', resolve));
  // Chrome writes to its profile until it has exited.
  const close = async () => {
    chrome.kill();
    await exited;
    rmSync(profile, { recursive: true, force: true, maxRetries: 5 });
  };
  return { endpoint, close };
}

async function connect(wsUrl) {
  const ws = new WebSocket(wsUrl);
  await new Promise((resolve, reject) => {
    ws.onopen = resolve;
    ws.onerror = reject;
  });
  let nextId = 1;
  const pending = new Map();
  const listeners = new Set();
  ws.onmessage = ({ data }) => {
    const msg = JSON.parse(data);
    if (msg.id && pending.has(msg.id)) {
      const { resolve, reject } = pending.get(msg.id);
      pending.delete(msg.id);
      msg.error ? reject(new Error(msg.error.message)) : resolve(msg.result);
    } else if (msg.method) {
      for (const l of listeners) l(msg);
    }
  };
  const send = (method, params = {}, sessionId) =>
    new Promise((resolve, reject) => {
      const id = nextId++;
      pending.set(id, { resolve, reject });
      ws.send(JSON.stringify({ id, method, params, sessionId }));
    });
  return { send, listeners, close: () => ws.close() };
}

// --- One run ----------------------------------------------------------------

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

async function measure(cdp) {
  const { targetId } = await cdp.send('Target.createTarget', { url: 'about:blank' });
  const { sessionId } = await cdp.send('Target.attachToTarget', { targetId, flatten: true });
  const send = (method, params) => cdp.send(method, params, sessionId);

  const requests = new Map();
  const logs = [];
  let navStart; // the protocol's monotonic clock, in seconds
  const onEvent = (msg) => {
    if (msg.sessionId !== sessionId) return;
    const p = msg.params;
    switch (msg.method) {
      case 'Network.requestWillBeSent':
        navStart ??= p.timestamp;
        requests.set(p.requestId, { url: p.request.url, start: p.timestamp, type: p.type });
        break;
      case 'Network.responseReceived': {
        const r = requests.get(p.requestId);
        if (r) Object.assign(r, { status: p.response.status, mime: p.response.mimeType });
        break;
      }
      case 'Network.loadingFinished': {
        const r = requests.get(p.requestId);
        if (r) Object.assign(r, { end: p.timestamp, bytes: p.encodedDataLength });
        break;
      }
      case 'Network.loadingFailed': {
        const r = requests.get(p.requestId);
        if (r) Object.assign(r, { end: p.timestamp, failed: p.errorText });
        break;
      }
      case 'Runtime.consoleAPICalled':
        logs.push({
          at: p.timestamp, // milliseconds since the epoch
          text: p.args.map((a) => a.value ?? a.description ?? '').join(' '),
        });
        break;
    }
  };
  cdp.listeners.add(onEvent);

  await send('Network.enable');
  await send('Network.setCacheDisabled', { cacheDisabled: true });
  if (mbps > 0) {
    const bytesPerSecond = (mbps * 1e6) / 8;
    await send('Network.emulateNetworkConditions', {
      offline: false,
      latency: 40,
      downloadThroughput: bytesPerSecond,
      uploadThroughput: bytesPerSecond,
    });
  }
  await send('Runtime.enable');
  await send('Page.enable');
  // performance.now() counts from the navigation's start.
  await send('Page.addScriptToEvaluateOnNewDocument', {
    source: `
      window.__lh = { epochAtZero: Date.now() - performance.now() };
      addEventListener('flutter-first-frame',
        () => { window.__lh.firstFrame = performance.now(); }, { once: true });
    `,
  });

  await send('Page.navigate', { url });
  const deadline = Date.now() + timeoutMs;
  let result;
  while (Date.now() < deadline) {
    const { result: r } = await send('Runtime.evaluate', {
      returnByValue: true,
      expression: `(() => {
        const lh = window.__lh;
        if (!lh || lh.firstFrame === undefined) return null;
        const n = performance.getEntriesByType('navigation')[0];
        return { ...lh, ttfb: n.responseStart, dcl: n.domContentLoadedEventEnd,
                 load: n.loadEventEnd };
      })()`,
    }).catch(() => ({ result: {} })); // the page is still being replaced
    if (r?.value) {
      result = r.value;
      break;
    }
    await sleep(50);
  }
  cdp.listeners.delete(onEvent);
  if (!result) {
    const { result: state } = await send('Runtime.evaluate', {
      returnByValue: true,
      expression: `({ flutterView: !!document.querySelector('flutter-view'),
                      body: document.body?.innerHTML.slice(0, 300) })`,
    });
    const failed = [...requests.values()].filter((r) => r.failed || r.status >= 400 || !r.end);
    throw new Error(
      `no first frame within ${timeoutMs / 1000} s\n` +
        `page: ${JSON.stringify(state.value)}\n` +
        `unfinished or failed requests:\n${failed.map((r) => `  ${r.status ?? ''} ${r.failed ?? ''} ${r.url}`).join('\n')}\n` +
        `console:\n${logs.map((l) => `  ${l.text.slice(0, 200)}`).join('\n')}`,
    );
  }
  await cdp.send('Target.closeTarget', { targetId });
  return { ...result, requests: [...requests.values()], logs, navStart };
}

// --- Report -----------------------------------------------------------------

const ms = (v) => (v === undefined || v === 0 ? '      -' : `${Math.round(v).toLocaleString('en').padStart(6)} ms`);
const kb = (b) => `${(b / 1024).toFixed(0).padStart(6)} KB`;
const median = (xs) => {
  const s = [...xs].sort((a, b) => a - b);
  return s[Math.floor((s.length - 1) / 2)];
};
const short = (u) => {
  try {
    const p = new URL(u);
    const path = p.pathname.length > 70 ? `…${p.pathname.slice(-69)}` : p.pathname;
    return p.origin === new URL(url).origin ? path : `${p.host}${path}`;
  } catch {
    return u.slice(0, 80);
  }
};

function report(all) {
  const link = mbps > 0 ? `, ${mbps} Mbit/s and 40 ms` : '';
  console.log(`\n${url}, ${all.length} run(s), cache off (Ctrl+F5)${link}\n`);
  console.log('run   first byte   DOMContentLoaded       load   first frame   requests        bytes');
  all.forEach((r, i) => {
    const bytes = r.requests.reduce((s, q) => s + (q.bytes ?? 0), 0);
    console.log(
      `${String(i + 1).padStart(3)}    ${ms(r.ttfb)}    ${ms(r.dcl)}  ${ms(r.load)}    ${ms(r.firstFrame)}` +
        `   ${String(r.requests.length).padStart(8)}   ${kb(bytes)}`,
    );
  });
  if (all.length > 1) {
    console.log(
      `med    ${ms(median(all.map((r) => r.ttfb)))}    ${ms(median(all.map((r) => r.dcl)))}` +
        `  ${ms(median(all.map((r) => r.load)))}    ${ms(median(all.map((r) => r.firstFrame)))}`,
    );
  }

  const last = all.at(-1);
  const rel = (t) => (t - last.navStart) * 1000;
  const reqs = last.requests.filter((r) => r.end).map((r) => ({ ...r, took: (r.end - r.start) * 1000 }));

  console.log('\nSlowest requests (last run): start → end, duration, size');
  for (const r of [...reqs].sort((a, b) => b.took - a.took).slice(0, 15)) {
    console.log(
      `  ${ms(rel(r.start))} → ${ms(rel(r.end))}  ${ms(r.took)}  ${kb(r.bytes ?? 0)}  ` +
        `${r.failed ? `FAILED ${r.failed} ` : r.status && r.status >= 400 ? `${r.status} ` : ''}${short(r.url)}`,
    );
  }

  const byKind = new Map();
  for (const r of reqs) {
    const ext = new URL(r.url).pathname.match(/\.(\w+)$/)?.[1] ?? r.type ?? 'other';
    const k = byKind.get(ext) ?? { n: 0, bytes: 0 };
    k.n++;
    k.bytes += r.bytes ?? 0;
    byKind.set(ext, k);
  }
  console.log('\nBytes by kind (last run)');
  for (const [ext, k] of [...byKind].sort((a, b) => b[1].bytes - a[1].bytes)) {
    console.log(`  ${ext.padEnd(10)} ${String(k.n).padStart(5)} files  ${kb(k.bytes)}`);
  }

  const own = new URL(url).host;
  const foreign = [...new Set(last.requests.map((r) => new URL(r.url).host))].filter(
    (h) => h && h !== own,
  );
  console.log(`\nOther hosts: ${foreign.length ? foreign.join(', ') : 'none'}`);

  if (last.logs.length) {
    console.log('\nApp log (last run), time since navigation');
    for (const l of last.logs.slice(0, 30)) {
      console.log(`  ${ms(l.at - last.epochAtZero)}  ${l.text.slice(0, 110)}`);
    }
  }
}

// --- Main -------------------------------------------------------------------

const chrome = launchChrome();
try {
  const cdp = await connect(await chrome.endpoint);
  const all = [];
  for (let i = 0; i < runs; i++) all.push(await measure(cdp));
  report(all);
  cdp.close();
} catch (e) {
  console.error(e.message);
  process.exitCode = 1;
} finally {
  await chrome.close();
}
