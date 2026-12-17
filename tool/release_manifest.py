#!/usr/bin/env python3
"""Writes the plugin repository's manifest.json for a release.

Jellyfin reads it from the link an admin adds (Dashboard > Plugins >
Repositories): the plugin, and every version it can install, newest
first, each with its zip's address and MD5. The plugin's own fields come
from the meta.json inside the zip (tool/build_plugin.sh writes it), so
they are written in one place.

    tool/release_manifest.py --zip build/Lighthouse-0.1.0-jellyfin-plugin.zip \\
        --url https://github.com/<owner>/<repo>/releases/download/v0.1.0/<zip> \\
        [--previous manifest.json] [--changelog "What changed"] \\
        [--image-url https://.../thumb.png] --out manifest.json

--previous is the last release's manifest: its versions are kept, so an
admin can still install an older one; the version being released
replaces its own entry if it is there. --image-url is the card the
server's catalog shows before the plugin is installed (once installed,
the thumb.png inside the zip takes over).
"""

import argparse
import hashlib
import json
import sys
import zipfile


def main() -> None:
    args = argparse.ArgumentParser()
    args.add_argument('--zip', required=True)
    args.add_argument('--url', required=True)
    args.add_argument('--previous')
    args.add_argument('--changelog', default='')
    args.add_argument('--image-url')
    args.add_argument('--out', required=True)
    a = args.parse_args()

    with zipfile.ZipFile(a.zip) as z:
        meta = json.loads(z.read('meta.json'))
    with open(a.zip, 'rb') as f:
        md5 = hashlib.md5(f.read()).hexdigest()

    version = {
        'version': meta['version'],
        'changelog': a.changelog,
        'targetAbi': meta['targetAbi'],
        'sourceUrl': a.url,
        'checksum': md5,
        'timestamp': meta['timestamp'],
    }

    older = []
    if a.previous:
        with open(a.previous) as f:
            for plugin in json.load(f):
                if plugin['guid'] == meta['guid']:
                    older = [v for v in plugin['versions'] if v['version'] != meta['version']]

    def key(v: dict) -> tuple:
        return tuple(int(part) for part in v['version'].split('.'))

    manifest = [{
        'guid': meta['guid'],
        'name': meta['name'],
        'description': meta['description'],
        'overview': meta['overview'],
        'owner': meta['owner'],
        'category': meta['category'],
        **({'imageUrl': a.image_url} if a.image_url else {}),
        'versions': sorted([version, *older], key=key, reverse=True),
    }]
    with open(a.out, 'w') as f:
        json.dump(manifest, f, indent=2)
        f.write('\n')
    print(f"{a.out}: {meta['name']} {meta['version']}, "
          f"{len(manifest[0]['versions'])} version(s)", file=sys.stderr)


if __name__ == '__main__':
    main()
