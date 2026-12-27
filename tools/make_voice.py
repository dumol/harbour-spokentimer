#!/usr/bin/env python3
"""Regenerates the recordings in voice/ and their lengths in WordLengths.js.

Every word is cut out of a whole phrase, such as "5 minutes", so that the words
still sound natural when the app joins them again.

Needs opusenc from opus-tools, `pip install "piper-tts[alignment]"` and the en_US-ljspeech-high voice
for Piper, which was trained on the public domain LJ Speech recordings.

Usage: make_voice.py path/to/en_US-ljspeech-high.onnx
"""
import io
import json
import os
import subprocess
import sys
import wave

import numpy as np
from piper_tts import PiperVoice, SynthesisConfig

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FOLDER = os.path.join(ROOT, "voice")
LOUDNESS = 0.16

voice = PiperVoice.load(sys.argv[1], include_alignments=True)
rate = voice.config.sample_rate


def say(phrase, speed=1.15):
    """Speaks a phrase, and returns the sound and the phonemes with their lengths."""
    # No random variation, so that every recording sounds alike.
    config = SynthesisConfig(length_scale=speed, noise_scale=0.0, noise_w_scale=0.0)
    chunk, = voice.synthesize(phrase, config, include_alignments=True)
    return chunk.audio_float_array, chunk.phoneme_alignments


def split(phrase, speed=1.15, gap=0):
    """Speaks a phrase, and cuts it in two between words, by default the first two."""
    sound, parts = say(phrase, speed)
    position = 0
    for part in parts:
        if part.phoneme == " ":
            if gap == 0:
                middle = position + part.num_samples // 2
                return sound[:middle], sound[middle:]
            gap -= 1
        position += part.num_samples
    raise ValueError(phrase)


def split_before_s(phrase):
    """Like split, but cuts at the quietest point just before the second word.

    An "s" fades in early, so cutting in the middle would lose its beginning.
    """
    first, second = split(phrase)
    sound = np.concatenate([first, second])
    step = rate // 100
    starts = range(len(first) - 12 * step, len(first), step // 2)
    cut = min(starts, key=lambda i: np.mean(sound[i:i + step] ** 2)) + step // 2
    return sound[:cut], sound[cut:]


def save(name, sound, pause=0.0):
    loud = np.flatnonzero(np.abs(sound) > 0.01)
    sound = sound[max(0, loud[0] - rate // 200):loud[-1] + rate // 100].copy()
    active = sound[np.abs(sound) > 0.02]
    sound *= min(LOUDNESS / np.sqrt(np.mean(active ** 2)), 0.95 / np.abs(sound).max())
    fade = np.linspace(0, 1, rate // 200)
    sound[:len(fade)] *= fade
    sound[-len(fade):] *= fade[::-1]
    write(name, np.concatenate([np.zeros(int(pause * rate)), sound]))


def write(name, sound):
    buffer = io.BytesIO()
    with wave.open(buffer, "wb") as out:
        out.setparams((1, 2, rate, 0, "NONE", None))
        out.writeframes((sound * 32767).astype("<i2").tobytes())
    subprocess.run(["opusenc", "--quiet", "--bitrate", "24", "--speech", "--padding", "0",
                    "--serial", "1", "-", os.path.join(FOLDER, name + ".opus")],
                   input=buffer.getvalue(), check=True)
    lengths[name] = round(1000 * len(sound) / rate)


lengths = {}
os.makedirs(FOLDER, exist_ok=True)
# Played first, to wake up the audio output.
write("silence", np.zeros(rate // 10))
for number in range(1, 20):
    save(str(number), split("%d minute%s." % (number, "" if number == 1 else "s"))[0])
# Cut from "40 minutes", "forty" is easily heard as "fourteen" once joined.
for number, word in ((20, "twenty"), (30, "thirty"), (40, "forty"), (50, "fifty")):
    save(str(number), split(word + " one.", speed=1.0)[0])
# "seconds" needs a short pause before it, or it runs into the number.
save("second", split_before_s("1 second.")[1], pause=0.07)
save("seconds", split_before_s("5 seconds.")[1], pause=0.07)
for unit in ("minute", "hour"):
    save(unit, split("1 %s." % unit)[1])
    save(unit + "s", split("5 %ss." % unit)[1])

save("left", split("5 minutes left.", gap=1)[1])
# Follows the last time, so it starts with a longer pause.
save("time-is-up", say("Time is up!")[0], pause=0.3)

with open(os.path.join(ROOT, "qml", "components", "WordLengths.js"), "w") as out:
    out.write("// Made by tools/make_voice.py. The length of each recording in milliseconds.\n"
              ".pragma library\n\nvar lengths = %s\n" % json.dumps(lengths, indent=4))
