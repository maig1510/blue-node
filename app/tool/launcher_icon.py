#!/usr/bin/env python3
"""Generates the Android launcher icon from the blue-node logo.

The logo is drawn in the app by _LogoPainter (lib/ui/core/widgets/brand.dart).
This script draws the same mark from the same proportions, so after changing
the painter, change the numbers here to match and run it again:

    cd app && python3 tool/launcher_icon.py

Writes into android/app/src/main/res:
  mipmap-anydpi-v26/ic_launcher.xml      adaptive icon (Android 8+)
  drawable/ic_launcher_foreground.xml    the mark, as a vector
  drawable/ic_launcher_monochrome.xml    themed-icon layer (Android 13+)
  values/ic_launcher_background.xml      background colour
  mipmap-*/ic_launcher.png               legacy icons for minSdk 24-25

The PNGs are rendered with ImageMagick (`magick`, built with librsvg); the
XML needs nothing beyond the standard library.
"""

import math
import shutil
import subprocess
import sys
from pathlib import Path

RES = Path(__file__).resolve().parent.parent / 'android' / 'app' / 'src' / 'main' / 'res'

# Light-theme colours from lib/ui/core/theme.dart: the water tone.
BACKGROUND = '#DCEBFF'  # blue.container
ACCENT = (0x34, 0x78, 0xCC)  # blue.accent
INK = '#FFFFFF'

# The adaptive icon is 108 dp. Launchers mask it to the middle 72 dp, and only
# a 66 dp circle survives every mask shape. The mark's box is S dp; the drop
# itself is 0.92 S tall and stays inside that circle. It is lifted a little
# because its weight sits in the round bottom.
VIEW = 108
S = 56
LIFT = 1.5

# Legacy icon: a rounded square of 44 dp in a 48 dp box.
LEGACY_INSET = 2
LEGACY_SIDE = 44
LEGACY_RADIUS = 9
LEGACY_SIZES = {
    'mdpi': 48,
    'hdpi': 72,
    'xhdpi': 96,
    'xxhdpi': 144,
    'xxxhdpi': 192,
}


def _num(value):
    return f'{value:.3f}'.rstrip('0').rstrip('.')


def _hex(rgb):
    return '#%02X%02X%02X' % tuple(round(c) for c in rgb)


def _argb(hex_rgb):
    return '#FF' + hex_rgb.lstrip('#')


def _towards_white(rgb, t):
    return tuple(c + (255 - c) * t for c in rgb)


class Mark:
    """The logo in a square box of side [s] at ([ox], [oy]).

    Proportions as in _LogoPainter.paint: a pointed drop easing into a round
    bottom, a node dot, and two arcs of signal rising from it.
    """

    # The signal arcs: from up-left to up-right, around the node.
    ARC_START = -3 * math.pi / 4
    ARC_END = -math.pi / 4
    ARC_RADII = (0.15, 0.25)
    ARC_STROKE = 0.055

    def __init__(self, s, ox, oy):
        self.s = s
        self.ox = ox
        self.oy = oy

    def _pt(self, x, y):
        return f'{_num(self.ox + x)},{_num(self.oy + y)}'

    @property
    def stroke_width(self):
        return self.ARC_STROKE * self.s

    @property
    def top(self):
        return self.oy

    @property
    def bottom(self):
        return self.oy + self.s

    def drop(self):
        s = self.s
        cx, tip, belly, r = s / 2, 0.04 * s, 0.62 * s, 0.34 * s
        return (
            f'M{self._pt(cx, tip)}'
            f'C{self._pt(cx + 0.10 * s, 0.20 * s)} '
            f'{self._pt(cx + r, belly - 0.30 * s)} {self._pt(cx + r, belly)}'
            f'A{_num(r)},{_num(r)} 0 0 1 {self._pt(cx - r, belly)}'
            f'C{self._pt(cx - r, belly - 0.30 * s)} '
            f'{self._pt(cx - 0.10 * s, 0.20 * s)} {self._pt(cx, tip)}Z'
        )

    def _node_centre(self):
        return self.s / 2, 0.70 * self.s

    def node(self):
        nx, ny = self._node_centre()
        r = 0.075 * self.s
        return (
            f'M{self._pt(nx - r, ny)}'
            f'A{_num(r)},{_num(r)} 0 1 0 {self._pt(nx + r, ny)}'
            f'A{_num(r)},{_num(r)} 0 1 0 {self._pt(nx - r, ny)}Z'
        )

    def _polar(self, radius, angle):
        nx, ny = self._node_centre()
        return self._pt(nx + radius * math.cos(angle), ny + radius * math.sin(angle))

    def arcs(self):
        """The signal arcs as centre lines, to be stroked."""
        a, b = self.ARC_START, self.ARC_END
        paths = []
        for k in self.ARC_RADII:
            r = k * self.s
            paths.append(f'M{self._polar(r, a)}A{_num(r)},{_num(r)} 0 0 1 {self._polar(r, b)}')
        return paths

    def arc_outlines(self):
        """The same arcs as closed outlines with round caps, to cut out."""
        a, b = self.ARC_START, self.ARC_END
        h = self.stroke_width / 2
        paths = []
        for k in self.ARC_RADII:
            r = k * self.s
            outer, inner = r + h, r - h
            paths.append(
                f'M{self._polar(outer, a)}'
                f'A{_num(outer)},{_num(outer)} 0 0 1 {self._polar(outer, b)}'
                f'A{_num(h)},{_num(h)} 0 0 1 {self._polar(inner, b)}'
                f'A{_num(inner)},{_num(inner)} 0 0 0 {self._polar(inner, a)}'
                f'A{_num(h)},{_num(h)} 0 0 1 {self._polar(outer, a)}Z'
            )
        return paths

    def silhouette(self):
        """The drop with node and arcs as holes (even-odd fill)."""
        return self.drop() + self.node() + ''.join(self.arc_outlines())


def _adaptive_mark():
    return Mark(S, (VIEW - S) / 2, (VIEW - S) / 2 - LIFT)


_GENERATED = 'Generated by tool/launcher_icon.py - edit that, not this file.'


def foreground_xml():
    mark = _adaptive_mark()
    top = _hex(_towards_white(ACCENT, 0.35))
    arcs = '\n'.join(
        f'''    <path
        android:pathData="{d}"
        android:strokeColor="{_argb(INK)}"
        android:strokeWidth="{_num(mark.stroke_width)}"
        android:strokeLineCap="round" />'''
        for d in mark.arcs()
    )
    return f'''<?xml version="1.0" encoding="utf-8"?>
<!-- {_GENERATED}
     The blue-node mark: a water drop with a network node and its signal. -->
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:aapt="http://schemas.android.com/aapt"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="108"
    android:viewportHeight="108">
    <path android:pathData="{mark.drop()}">
        <aapt:attr name="android:fillColor">
            <gradient
                android:type="linear"
                android:startX="{_num(VIEW / 2)}"
                android:startY="{_num(mark.top)}"
                android:endX="{_num(VIEW / 2)}"
                android:endY="{_num(mark.bottom)}"
                android:startColor="{_argb(top)}"
                android:endColor="{_argb(_hex(ACCENT))}" />
        </aapt:attr>
    </path>
    <path
        android:pathData="{mark.node()}"
        android:fillColor="{_argb(INK)}" />
{arcs}
</vector>
'''


def monochrome_xml():
    mark = _adaptive_mark()
    return f'''<?xml version="1.0" encoding="utf-8"?>
<!-- {_GENERATED}
     Themed-icon layer: the drop with the node and its signal cut out, for
     the system to tint. -->
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="108"
    android:viewportHeight="108">
    <path
        android:fillType="evenOdd"
        android:fillColor="#FFFFFFFF"
        android:pathData="{mark.silhouette()}" />
</vector>
'''


ADAPTIVE_XML = f'''<?xml version="1.0" encoding="utf-8"?>
<!-- {_GENERATED} -->
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background" />
    <foreground android:drawable="@drawable/ic_launcher_foreground" />
    <monochrome android:drawable="@drawable/ic_launcher_monochrome" />
</adaptive-icon>
'''


def background_xml():
    return f'''<?xml version="1.0" encoding="utf-8"?>
<!-- {_GENERATED} -->
<resources>
    <color name="ic_launcher_background">{BACKGROUND}</color>
</resources>
'''


def legacy_svg():
    """The legacy icon at 48 px: the visible middle 72 dp of the adaptive
    icon, scaled into a rounded square."""
    k = LEGACY_SIDE / 72
    s = S * k
    mark = Mark(s, (48 - s) / 2, (48 - s) / 2 - LIFT * k)
    top = _hex(_towards_white(ACCENT, 0.35))
    arcs = ''.join(
        f'<path d="{d}" fill="none" stroke="{INK}" '
        f'stroke-width="{_num(mark.stroke_width)}" stroke-linecap="round"/>'
        for d in mark.arcs()
    )
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48">'
        f'<defs><linearGradient id="water" gradientUnits="userSpaceOnUse" '
        f'x1="0" y1="{_num(mark.top)}" x2="0" y2="{_num(mark.bottom)}">'
        f'<stop offset="0" stop-color="{top}"/>'
        f'<stop offset="1" stop-color="{_hex(ACCENT)}"/></linearGradient></defs>'
        f'<rect x="{LEGACY_INSET}" y="{LEGACY_INSET}" width="{LEGACY_SIDE}" '
        f'height="{LEGACY_SIDE}" rx="{LEGACY_RADIUS}" fill="{BACKGROUND}"/>'
        f'<path d="{mark.drop()}" fill="url(#water)"/>'
        f'<path d="{mark.node()}" fill="{INK}"/>{arcs}</svg>'
    )


def render_png(svg, size, out):
    # Rendered at twice the size and scaled down for smoother edges; no
    # timestamps, so an unchanged icon gives byte-identical files.
    density = 96 * size / 48 * 2
    subprocess.run(
        [
            'magick', '-background', 'none', '-density', _num(density), 'svg:-',
            '-resize', f'{size}x{size}', '-strip',
            '-define', 'png:exclude-chunks=date,time', f'png32:{out}',
        ],
        input=svg.encode(),
        check=True,
    )


def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding='utf-8')
    print(f'  {path.relative_to(RES)}')


def main():
    if shutil.which('magick') is None:
        sys.exit('ImageMagick (magick) is needed for the legacy PNG icons.')

    print(f'Writing into {RES}')
    write(RES / 'mipmap-anydpi-v26' / 'ic_launcher.xml', ADAPTIVE_XML)
    write(RES / 'drawable' / 'ic_launcher_foreground.xml', foreground_xml())
    write(RES / 'drawable' / 'ic_launcher_monochrome.xml', monochrome_xml())
    write(RES / 'values' / 'ic_launcher_background.xml', background_xml())

    svg = legacy_svg()
    for density, size in LEGACY_SIZES.items():
        out = RES / f'mipmap-{density}' / 'ic_launcher.png'
        render_png(svg, size, out)
        print(f'  {out.relative_to(RES)} ({size} px)')


if __name__ == '__main__':
    main()
