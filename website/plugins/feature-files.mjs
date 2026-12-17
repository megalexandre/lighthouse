// A guide lists the behaviour scenarios that check it as links to their
// .feature files. On GitHub that is all a reader sees; on the site, each
// link that is a list item of its own also gets the file's text under it,
// coloured and folded (<details>), so the scenarios can be read in place.
// Runs before outside-links, which then points the link itself at GitHub.
import fs from 'node:fs';
import path from 'node:path';

export default function featureFiles() {
  return (tree, file) => {
    const dir = path.dirname(file.path);
    const visit = (node) => {
      if (node.type === 'listItem') {
        const feature = featureLink(node);
        if (feature) node.children.push(details(read(feature.url, dir, file)));
      }
      node.children?.forEach(visit);
    };
    visit(tree);
  };
}

/** The link when it is the item's only content and names a .feature file. */
function featureLink(item) {
  if (item.children.length !== 1) return null;
  const [paragraph] = item.children;
  if (paragraph.type !== 'paragraph' || paragraph.children.length !== 1) return null;
  const [link] = paragraph.children;
  if (link.type !== 'link' || /^[a-z][a-z0-9+.-]*:/i.test(link.url)) return null;
  return link.url.split('#')[0].endsWith('.feature') ? link : null;
}

function read(url, dir, file) {
  const target = path.resolve(dir, decodeURI(url.split('#')[0]));
  try {
    return fs.readFileSync(target, 'utf8').trimEnd();
  } catch {
    // The same rule as a broken link: the build stops here.
    throw new Error(`${url} (from ${file.path}) is not a file`);
  }
}

/** <details><summary>Scenarios</summary><pre>…</pre></details>, as mdast. */
function details(text) {
  return {
    type: 'featureDetails',
    data: { hName: 'details' },
    children: [
      {
        type: 'paragraph',
        data: { hName: 'summary' },
        children: [{ type: 'text', value: 'Scenarios' }],
      },
      { type: 'code', lang: 'gherkin', value: text },
    ],
  };
}
