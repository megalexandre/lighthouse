#!/usr/bin/env python3
"""Writes the app icon, a lighthouse monogram "L", for every platform (then committed).

Drawn here as SVG, our own (the old one was Jellyfin's logo), and rasterised
by ffmpeg's librsvg decoder, so nothing beyond the dev container is needed:

  linux/packaging/<app id>.png    256 px, rounded tile (AppImage, .desktop)
  android/.../mipmap-*/ic_launcher.png   48 to 192 px, rounded tile
  web/icons/Icon-{192,512}.png    rounded tile
  web/icons/Icon-maskable-*.png   full bleed: the browser cuts its own shape,
                                  so the drawing shrinks into the safe circle
  web/favicon.png                 16 px
  plugin/thumb.png                640x360, the Jellyfin plugin's card
                                  (Dashboard > Plugins, wide like its cards)
  android/.../drawable-xhdpi/banner.png   640x360, the Android TV launcher's
                                  banner (320x180 dp), with the app's name

Run again only to change the icon: python3 tool/gen_icons.py
"""

import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
APP_ID = 'io.github.megalexandre.lighthouse'

# On a 512 grid: the tower and its base make an "L", the lamp throws one beam.
# Amber ground, night ink, pale light.
BG = '#FFC857'
DRAWING = '''
  <polygon points="214,152 400,92 400,212" fill="#FFF4D6"/>
  <polygon points="168,184 216,184 230,384 154,384" fill="#10213F"/>
  <rect x="138" y="380" width="236" height="56" rx="10" fill="#10213F"/>
  <rect x="160" y="174" width="64" height="12" rx="3" fill="#10213F"/>
  <rect x="170" y="128" width="44" height="46" rx="4" fill="#10213F"/>
  <rect x="184" y="138" width="16" height="26" rx="3" fill="#FFF4D6"/>
  <polygon points="160,130 224,130 192,96" fill="#10213F"/>
'''


def svg(size: int, maskable: bool) -> str:
    # A maskable icon fills its square; the platform cuts the shape and
    # only the middle 80% is sure to show.
    if maskable:
        tile = f'<rect width="512" height="512" fill="{BG}"/>'
        body = f'<g transform="translate(51.2 51.2) scale(0.8)">{DRAWING}</g>'
        return (
            f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" '
            f'height="{size}" viewBox="0 0 512 512">{tile}{body}</svg>'
        )
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" '
        f'height="{size}" viewBox="0 0 512 512">'
        '<clipPath id="tile"><rect x="16" y="16" width="480" height="480" '
        'rx="108"/></clipPath>'
        '<g clip-path="url(#tile)">'
        f'<rect width="512" height="512" fill="{BG}"/>'
        f'{DRAWING}</g></svg>'
    )


def card(width: int, height: int) -> str:
    # The drawing centred on a wide ground; the server's dashboard crops
    # nothing, so no safe zone.
    scale = height * 0.8 / 512
    x = (width - 512 * scale) / 2
    y = (height - 512 * scale) / 2
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" '
        f'height="{height}" viewBox="0 0 {width} {height}">'
        f'<rect width="{width}" height="{height}" fill="{BG}"/>'
        f'<g transform="translate({x} {y}) scale({scale})">{DRAWING}</g></svg>'
    )


def banner(width: int, height: int) -> str:
    # The TV launcher shows the banner in a row of others, the name in it
    # (Android asks for one): the drawing, then the name in the app's own
    # font (assets/fonts), centred together.
    left, top, right, bottom = 138, 92, 400, 436  # the drawing's bounds
    scale = height * 0.56 / (bottom - top)
    size = height * 0.16
    # Inter Bold's "Lighthouse" is about 5.4 times its size wide.
    gap, text = size * 0.45, size * 5.4
    x = (width - (right - left) * scale - gap - text) / 2
    y = (height - (bottom - top) * scale) / 2
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" '
        f'height="{height}" viewBox="0 0 {width} {height}">'
        f'<rect width="{width}" height="{height}" fill="{BG}"/>'
        f'<g transform="translate({x - left * scale} {y - top * scale}) '
        f'scale({scale})">{DRAWING}</g>'
        f'<text x="{x + (right - left) * scale + gap}" '
        f'y="{height / 2 + size * 0.36}" font-family="Inter" '
        f'font-weight="700" font-size="{size}" fill="#10213F">Lighthouse</text>'
        '</svg>'
    )


def render(size: int, out: Path, maskable: bool = False,
           source_svg: str | None = None) -> None:
    with tempfile.TemporaryDirectory() as tmp:
        source = Path(tmp) / 'icon.svg'
        source.write_text(source_svg or svg(size, maskable))
        # Only the app's fonts: the text looks the same on any machine.
        fonts = Path(tmp) / 'fonts.conf'
        fonts.write_text(
            '<?xml version="1.0"?><fontconfig>'
            f'<dir>{ROOT / "assets/fonts"}</dir>'
            f'<cachedir>{Path(tmp) / "cache"}</cachedir></fontconfig>'
        )
        subprocess.run(
            ['ffmpeg', '-v', 'error', '-y', '-i', str(source),
             '-frames:v', '1', '-pix_fmt', 'rgba', str(out)],
            check=True,
            env={**os.environ, 'FONTCONFIG_FILE': str(fonts)},
        )
    print(out.relative_to(ROOT))


def main() -> int:
    render(256, ROOT / 'linux/packaging' / f'{APP_ID}.png')
    res = ROOT / 'android/app/src/main/res'
    for density, size in [('mdpi', 48), ('hdpi', 72), ('xhdpi', 96),
                          ('xxhdpi', 144), ('xxxhdpi', 192)]:
        render(size, res / f'mipmap-{density}' / 'ic_launcher.png')
    (res / 'drawable-xhdpi').mkdir(exist_ok=True)
    render(0, res / 'drawable-xhdpi' / 'banner.png',
           source_svg=banner(640, 360))
    web = ROOT / 'web'
    render(16, web / 'favicon.png')
    for size in (192, 512):
        render(size, web / 'icons' / f'Icon-{size}.png')
        render(size, web / 'icons' / f'Icon-maskable-{size}.png', maskable=True)
    render(0, ROOT / 'plugin' / 'thumb.png', source_svg=card(640, 360))
    return 0


if __name__ == '__main__':
    sys.exit(main())
