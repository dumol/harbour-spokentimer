#!/usr/bin/env python3
"""Renders the icon in the sizes Sailfish OS uses. Needs `pip install cairosvg`."""
import os

import cairosvg

FOLDER = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "icons")

for size in (86, 108, 128, 172):
    target = os.path.join(FOLDER, "%dx%d" % (size, size))
    os.makedirs(target, exist_ok=True)
    cairosvg.svg2png(url=os.path.join(FOLDER, "harbour-spokentimer.svg"),
                     write_to=os.path.join(target, "harbour-spokentimer.png"),
                     output_width=size, output_height=size)
