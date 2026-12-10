// The documentation site, published to GitHub Pages by each release
// (.github/workflows/flutter.yml, job docs-deploy). Its pages are
// lighthouse/README.md and docs/guides/*.md, read where they are: the
// site has no copy of its own to fall behind.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { themes as prismThemes } from 'prism-react-renderer';
import featureFiles from './plugins/feature-files.mjs';
import outsideLinks from './plugins/outside-links.mjs';

const lighthouseDir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const repoRoot = path.dirname(lighthouseDir);
const repo = 'megalexandre/lighthouse';
// The release's tag in CI, so links to the code match the release.
const ref = process.env.DOCS_REF || 'main';
const version = fs
  .readFileSync(path.join(lighthouseDir, 'pubspec.yaml'), 'utf8')
  .match(/^version:\s*([^+\s]+)/m)[1];

const pages = ['README.md', 'docs/guides/*.md'];
const isPage = (file) => {
  const relative = path.relative(lighthouseDir, file).split(path.sep).join('/');
  return relative === 'README.md' || /^docs\/guides\/[^/]+\.md$/.test(relative);
};

/** @type {import('@docusaurus/types').Config} */
export default {
  title: 'Lighthouse',
  tagline: 'A Jellyfin client with a native Flutter UI',
  favicon: 'img/favicon.png',
  url: 'https://megalexandre.github.io',
  baseUrl: '/lighthouse/',
  organizationName: 'megalexandre',
  projectName: 'lighthouse',
  trailingSlash: false,

  // docs/images served as they are, at the site's root (/lighthouse/app/...):
  // a <video> in a page is raw HTML, which Docusaurus does not copy as an asset.
  staticDirectories: ['static', '../docs/images'],

  onBrokenLinks: 'throw',
  onBrokenAnchors: 'throw',
  markdown: {
    // .md files as CommonMark, not MDX: the guides are plain Markdown, and
    // MDX would read their `{`, `<` and ASCII drawings as code.
    format: 'detect',
    hooks: { onBrokenMarkdownLinks: 'throw' },
  },

  presets: [
    [
      'classic',
      /** @type {import('@docusaurus/preset-classic').Options} */
      ({
        docs: {
          path: lighthouseDir,
          include: pages,
          // README.md is the index of its folder: the site's home, at /.
          routeBasePath: '/',
          sidebarPath: './sidebars.mjs',
          beforeDefaultRemarkPlugins: [
            // Before outsideLinks: it reads the .feature files the links name.
            featureFiles,
            [
              outsideLinks,
              {
                repoRoot,
                blobBase: `https://github.com/${repo}/blob/${ref}`,
                treeBase: `https://github.com/${repo}/tree/${ref}`,
                isPage,
              },
            ],
          ],
        },
        blog: false,
        pages: false,
      }),
    ],
  ],

  themeConfig:
    /** @type {import('@docusaurus/preset-classic').ThemeConfig} */
    ({
      colorMode: { respectPrefersColorScheme: true },
      navbar: {
        title: 'Lighthouse',
        logo: { alt: 'Lighthouse', src: 'img/favicon.png' },
        items: [
          {
            href: `https://github.com/${repo}/releases/tag/v${version}`,
            label: `v${version}`,
            position: 'right',
          },
          { href: `https://github.com/${repo}`, label: 'GitHub', position: 'right' },
        ],
      },
      footer: {
        style: 'dark',
        copyright: 'Lighthouse is free software, under the GPL-3.0-or-later.',
      },
      prism: {
        theme: prismThemes.github,
        darkTheme: prismThemes.dracula,
        additionalLanguages: ['bash', 'dart', 'csharp', 'yaml', 'json', 'gherkin'],
      },
    }),
};
