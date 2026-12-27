#!/usr/bin/env python3
"""Checks the recordings in voice/.

They have to match the lengths in WordLengths.js, and be free of the faults that
earlier ones had. The limits lie between those and the recordings that sounded
right, so a word that passes can still sound odd: always listen to new ones.

Needs opusdec from opus-tools, and numpy.
"""
import json
import os
import re
import struct
import subprocess
import sys

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def milliseconds(path):
    """The length of an Opus file, from its header and its last page."""
    with open(path, "rb") as file:
        data = file.read()
    pre_skip, = struct.unpack_from("<H", data, data.index(b"OpusHead") + 10)
    samples, = struct.unpack_from("<q", data, data.rindex(b"OggS") + 6)
    return (samples - pre_skip) / 48


RATE = 24000
STEP = RATE // 100
ENDS_IN_N = {"1", "7", "9", "10", "11", "13", "14", "15", "16", "17", "18", "19"}
ENDS_IN_S = {"seconds", "minutes", "hours"}
# Nothing may follow these, so a cut is heard more easily.
MAY_BE_LAST = ENDS_IN_S | {"second", "minute", "hour", "left", "time-is-up"}


def decode(path):
    data = subprocess.run(["opusdec", "--quiet", "--rate", str(RATE), path, "-"],
                          stdout=subprocess.PIPE, check=True).stdout
    return np.frombuffer(data, "<i2") / 32768


def loudness(sound, step=STEP):
    count = len(sound) // step
    return np.sqrt(np.mean(sound[:count * step].reshape(count, step) ** 2, axis=1))


def decibels(value):
    return 20 * np.log10(value + 1e-6)


def buzz(sound):
    """How alike the hiss of an "s" or "f" stays: about 0 for real hiss, 1 for a tone."""
    size = 1024
    shapes = []
    for start in range(0, len(sound) - size, size // 2):
        part = sound[start:start + size]
        power = np.abs(np.fft.rfft(part * np.hanning(size))) ** 2
        if np.sqrt(np.mean(part ** 2)) > 0.008 and power[size * 4000 // RATE:].sum() > 0.35 * power.sum():
            fine = np.log(power[size * 3000 // RATE:size * 9500 // RATE] + 1e-9)
            shapes.append((fine - np.convolve(fine, np.ones(15) / 15, "same"))[8:-8])
    # Compares only parts that don't overlap.
    alike = [np.corrcoef(a, b)[0, 1] for a, b in zip(shapes, shapes[2:])]
    return np.mean(alike) if len(alike) >= 3 else 0


def hiss_at_end(sound):
    """The loudest hiss in the last 60 ms."""
    loudest = 0
    for start in range(len(sound) - 6 * STEP, len(sound) - STEP + 1, STEP // 2):
        part = sound[start:start + STEP]
        power = np.abs(np.fft.rfft(part * np.hanning(STEP))) ** 2
        # The bands are 100 Hz wide.
        loudest = max(loudest, np.sqrt(power[30:].sum() / power.sum() * np.mean(part ** 2)))
    return loudest


def faults(word, sound):
    heard = np.flatnonzero(np.abs(sound) > 0.002)
    sound = sound[heard[0]:heard[-1] + 1]
    word_level = np.sort(loudness(sound))[-5:].mean()
    # Skips the 5 ms in which every recording fades in and out.
    start = decibels(np.sqrt(np.mean(sound[STEP // 2:2 * STEP] ** 2)) / word_level)
    end = decibels(np.sqrt(np.mean(sound[-2 * STEP:-STEP // 2] ** 2)) / word_level)
    fine = loudness(sound, STEP // 2)
    fading = 5 * (len(fine) - 1 - np.flatnonzero(fine > word_level / 2)[-1])
    if start > -4:
        yield "begins in the middle of a sound (%.1f dB)" % start
    if end > (-22 if word in ENDS_IN_S else -8):
        yield "stops while still loud (%.1f dB)" % end
    if word in MAY_BE_LAST and fading < 45:
        yield "ends too suddenly (fades for %d ms)" % fading
    if word in ENDS_IN_N:
        hiss = decibels(hiss_at_end(sound) / word_level)
        if hiss > -22:
            yield "has a leftover sound after the \"n\" (%.1f dB)" % hiss
    if buzz(sound) > 0.16:
        yield "has a metallic buzz (%.2f)" % buzz(sound)


def main():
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
            if word != "silence":
                problems += ["%s/%s: %s" % (voice, word, fault)
                             for fault in faults(word, decode(os.path.join(folder, word + ".opus")))]

    print("\n".join(problems) or "%d recordings are fine" % count)
    sys.exit(bool(problems))


if __name__ == "__main__":
    main()
