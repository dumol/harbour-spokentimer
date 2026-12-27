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

problems = ["%s: only in one of voice/ and WordLengths.js" % voice
            for voice in sorted(set(os.listdir(os.path.join(ROOT, "voice"))) ^ set(lengths))]
words = set.union(*map(set, lengths.values()))
count = 0
for voice in sorted(lengths):
    folder = os.path.join(ROOT, "voice", voice)
    files = {name[:-len(".opus")] for name in os.listdir(folder)}
    problems += ["%s/%s: missing, or not listed in WordLengths.js" % (voice, word)
                 for word in sorted((files ^ set(lengths[voice])) | (words - files))]
    for word in sorted(files & set(lengths[voice])):
        count += 1
        actual = milliseconds(os.path.join(folder, word + ".opus"))
        if abs(actual - lengths[voice][word]) > 2:
            problems.append("%s/%s: %.0f ms, but listed as %d ms"
                            % (voice, word, actual, lengths[voice][word]))

print("\n".join(problems) or "%d recordings match" % count)
sys.exit(bool(problems))
