// The guides link to files the site does not carry (docs/PLAN.md, the
// LICENSE, .devcontainer/README.md...): links that work on GitHub but
// would be broken links here, and break the build. This points each of
// them at the file on GitHub, at the ref the site is built from (the
// release's tag), so the site and the repository never disagree.
// Links between the pages the site carries are left to Docusaurus.
import fs from 'node:fs';
import path from 'node:path';

/**
 * @param {{repoRoot: string, blobBase: string, treeBase: string, isPage: (file: string) => boolean}} options
 */
export default function outsideLinks({ repoRoot, blobBase, treeBase, isPage }) {
  return (tree, file) => {
    const dir = path.dirname(file.path);
    const visit = (node) => {
      if ((node.type === 'link' || node.type === 'definition') && typeof node.url === 'string') {
        node.url = rewrite(node.url, dir);
      }
      node.children?.forEach(visit);
    };
    visit(tree);
  };

  function rewrite(url, dir) {
    // Absolute URLs, mail links and anchors on the same page stay as they are.
    if (/^[a-z][a-z0-9+.-]*:/i.test(url) || url.startsWith('#') || url.startsWith('/')) return url;
    const [target, hash] = splitHash(url);
    const resolved = path.resolve(dir, decodeURI(target));
    if (isPage(resolved)) return url;
    const relative = path.relative(repoRoot, resolved).split(path.sep).join('/');
    if (relative.startsWith('..')) {
      throw new Error(`${url} (from ${dir}) is outside the repository`);
    }
    const isDir = fs.existsSync(resolved) && fs.statSync(resolved).isDirectory();
    return `${isDir ? treeBase : blobBase}/${encodeURI(relative)}${hash}`;
  }
}

function splitHash(url) {
  const i = url.indexOf('#');
  return i < 0 ? [url, ''] : [url.slice(0, i), url.slice(i)];
}
