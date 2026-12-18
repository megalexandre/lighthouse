// Google Analytics 4, only after the visitor allows it (the notice is
// src/theme/Root.js). Not @docusaurus/plugin-google-gtag: Docusaurus puts
// the site's own headTags after every plugin's, so a consent default given
// there would reach Google after the plugin's gtag('config'), which has
// already counted the visit with cookies. Here the default comes first.
//
// Page views on the site's own navigation (it is a single-page app) come
// from GA4's enhanced measurement, "page changes based on browser history
// events", which is on by default; sending them here too would count
// each one twice.

// Where the visitor's choice is kept; src/theme/Root.js reads it too.
export const consentKey = 'lighthouse.analytics';

/**
 * @param {import('@docusaurus/types').LoadContext} context
 * @param {{measurementId?: string}} options
 */
export default function analytics(context, { measurementId }) {
  // Builds without an id (forks, `npm start`) count nobody and show no notice.
  if (!measurementId || process.env.NODE_ENV !== 'production') return null;
  // It goes into a script as it is.
  if (!/^G-[A-Z0-9]+$/.test(measurementId)) {
    throw new Error(`GA_MEASUREMENT_ID is not a GA4 measurement id: ${measurementId}`);
  }
  return {
    name: 'lighthouse-analytics',
    injectHtmlTags() {
      return {
        headTags: [
          {
            tagName: 'script',
            innerHTML: `
window.dataLayer = window.dataLayer || [];
function gtag(){dataLayer.push(arguments);}
var choice = null;
try { choice = localStorage.getItem('${consentKey}'); } catch (e) {}
gtag('consent', 'default', {
  analytics_storage: choice === 'granted' ? 'granted' : 'denied',
  ad_storage: 'denied',
  ad_user_data: 'denied',
  ad_personalization: 'denied',
});
gtag('js', new Date());
gtag('config', '${measurementId}');
`,
          },
          {
            tagName: 'script',
            attributes: {
              async: true,
              src: `https://www.googletagmanager.com/gtag/js?id=${measurementId}`,
            },
          },
        ],
      };
    },
  };
}
