#!/usr/bin/env python3
"""Checks that the recordings in voice/ match the lengths in WordLengths.js."""
import json
import os
import re
import struct
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def milliseconds(path):
    """The length of an Opus file, from its header and its last page."""
    with open(path, "rb") as file:
        data = file.read()
    pre_skip, = struct.unpack_from("<H", data, data.index(b"OpusHead") + 10)
    samples, = struct.unpack_from("<q", data, data.rindex(b"OggS") + 6)
    return (samples - pre_skip) / 48


with open(os.path.join(ROOT, "qml", "components", "WordLengths.js")) as file:
    lengths = json.loads(re.search(r"\{.*\}", file.read(), re.DOTALL).group())

files = {name[:-len(".opus")] for name in os.listdir(os.path.join(ROOT, "voice"))}
problems = ["%s: only in one of voice/ and WordLengths.js" % word
            for word in sorted(files ^ set(lengths))]
for word in sorted(files & set(lengths)):
    actual = milliseconds(os.path.join(ROOT, "voice", word + ".opus"))
    if abs(actual - lengths[word]) > 2:
        problems.append("%s: %.0f ms, but listed as %d ms" % (word, actual, lengths[word]))

print("\n".join(problems) or "%d recordings match" % len(files))
sys.exit(bool(problems))
