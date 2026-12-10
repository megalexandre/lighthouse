// In the order of lighthouse/README.md. A new guide in docs/guides/ goes
// here too, or it has a page but no place in the menu.
/** @type {import('@docusaurus/plugin-content-docs').SidebarsConfig} */
export default {
  guides: [
    { 
      type: 'doc', 
      id: 'README', 
      label: 'Overview' },
    {
      type: 'category',
      label: 'Guides',
      collapsed: false,
      items: [
        'docs/guides/why-flutter',
        'docs/guides/technical-overview',
        'docs/guides/tech-stack',
        'docs/guides/series',
        'docs/guides/episode-wheel',
        'docs/guides/pause-screen',
        'docs/guides/books',
        'docs/guides/reader-overlays',
        'docs/guides/i18n',
        'docs/guides/credits',
        'docs/guides/dev-container',
        'docs/guides/development',
        'docs/guides/testing',
        'docs/guides/releasing',
      ],
    },
  ],
};
