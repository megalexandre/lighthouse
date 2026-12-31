// In the order of README.md. A new guide in docs/guides/ goes
// here too, or it has a page but no place in the menu.
/** @type {import('@docusaurus/plugin-content-docs').SidebarsConfig} */

// A guide with others under it: its name opens it and shows them.
const section = (label, id, items) => ({
  type: 'category',
  label,
  link: { type: 'doc', id },
  collapsed: false,
  items,
});

export default {
  guides: [
    { type: 'doc', id: 'README', label: 'Overview' },
    {
      type: 'category',
      label: 'Features',
      collapsed: false,
      items: [
        'docs/guides/getting-started',
        'docs/guides/browsing',
        'docs/guides/player',
        section('Series', 'docs/guides/series', [
          'docs/guides/episode-wheel',
          'docs/guides/pause-screen',
        ]),
        'docs/guides/books',
        'docs/guides/downloads',
      ],
    },
    {
      type: 'category',
      label: 'Development',
      collapsed: false,
      items: [
        'docs/guides/why-flutter',
        section('Technical overview', 'docs/guides/technical-overview', [
          'docs/guides/tech-stack',
        ]),
        'docs/guides/dev-container',
        'docs/guides/development',
        'docs/guides/streaming',
        'docs/guides/i18n',
        'docs/guides/reader-overlays',
        'docs/guides/testing',
        'docs/guides/releasing',
      ],
    },
    {
      type: 'category',
      label: 'Privacy policy',
      link: { type: 'doc', id: 'docs/guides/privacy' },
      items: ['docs/guides/privacy.pt-BR'],
    },
    'docs/guides/credits',
  ],
};
