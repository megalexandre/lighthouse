// Wraps every page of the site (Docusaurus's Root): adds the cookie notice.
// It shows only where plugins/analytics.mjs loaded Google Analytics, until
// the visitor answers; "Cookie settings" in the footer brings it back.
import React, { useEffect, useState } from 'react';
import { consentKey } from '../../plugins/analytics.mjs';

function storedChoice() {
  try {
    return localStorage.getItem(consentKey);
  } catch {
    // Storage turned off: ask on every page rather than count unasked.
    return null;
  }
}

function storeChoice(choice) {
  try {
    localStorage.setItem(consentKey, choice);
  } catch {
    // Nowhere to keep it: the choice holds for this page only.
  }
}

// Saying no after a yes: denying storage stops new cookies, but the ones
// Google already set stay until they expire. _ga and _ga_<id> sit on the
// site's host or on its parent domain, so both are cleared.
function forgetAnalyticsCookies() {
  const host = window.location.hostname;
  for (const cookie of document.cookie.split(';')) {
    const name = cookie.split('=')[0].trim();
    if (!name.startsWith('_ga')) continue;
    for (const domain of ['', `; domain=${host}`, `; domain=.${host}`]) {
      document.cookie = `${name}=; Max-Age=0; path=/${domain}`;
    }
  }
}

function CookieNotice() {
  const [open, setOpen] = useState(false);

  useEffect(() => {
    if (typeof window.gtag !== 'function') return undefined;
    // Shows the footer's "Cookie settings" (src/css/custom.css).
    document.documentElement.dataset.analytics = '';
    if (storedChoice() === null) setOpen(true);
    const reopen = (event) => {
      if (event.target instanceof Element && event.target.closest('[data-cookie-settings]')) {
        setOpen(true);
      }
    };
    document.addEventListener('click', reopen);
    return () => document.removeEventListener('click', reopen);
  }, []);

  if (!open) return null;

  const choose = (allowed) => {
    const choice = allowed ? 'granted' : 'denied';
    storeChoice(choice);
    window.gtag('consent', 'update', { analytics_storage: choice });
    if (!allowed) forgetAnalyticsCookies();
    setOpen(false);
  };

  return (
    <section className="cookie-notice" aria-label="Cookies">
      <p>
        This site counts its visits with Google Analytics, which keeps cookies in your browser.
        May it?
      </p>
      <div className="cookie-notice__buttons">
        <button type="button" className="button button--secondary" onClick={() => choose(false)}>
          No, thanks
        </button>
        <button type="button" className="button button--primary" onClick={() => choose(true)}>
          Allow
        </button>
      </div>
    </section>
  );
}

export default function Root({ children }) {
  return (
    <>
      {children}
      <CookieNotice />
    </>
  );
}
