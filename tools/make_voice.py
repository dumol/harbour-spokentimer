#!/usr/bin/env python3
"""Regenerates the recordings of a voice, and their lengths in WordLengths.js.

Every word is cut out of a phrase, such as "5 minutes", so that the words still
sound natural when the app joins them again.

Needs opusenc from opus-tools, numpy, and for each voice:
  john  `pip install "piper-tts[alignment]"` and Piper's en_US-john-medium
  emma  `pip install sherpa-onnx` and kokoro-multi-lang-v1_0 from sherpa-onnx

Usage: make_voice.py john path/to/en_US-john-medium.onnx [word...]
       make_voice.py emma path/to/kokoro-multi-lang-v1_0 [word...]

With words, such as "minutes hours", it leaves all other recordings alone.
"""
import io
import json
import os
import re
import subprocess
import sys
import tempfile
import wave

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LENGTHS = os.path.join(ROOT, "qml", "components", "WordLengths.js")
LOUDNESS = 0.16
NUMBERS = ("one two three four five six seven eight nine ten eleven twelve thirteen "
           "fourteen fifteen sixteen seventeen eighteen nineteen").split()
TENS = {20: "twenty", 30: "thirty", 40: "forty", 50: "fifty"}


class John:
    """A voice for Piper, which tells where each sound begins."""

    # Without random variation every recording sounds alike. But a long "s" or "f"
    # then turns into a metallic buzz, so words with one get the usual amount.
    NOISE = 0.667

    def __init__(self, path):
        from piper_tts import PiperVoice
        self.voice = PiperVoice.load(path, include_alignments=True)
        self.rate = self.voice.config.sample_rate

    def say(self, phrase, speed=1.15, noise=0.0):
        from piper_tts import SynthesisConfig
        config = SynthesisConfig(length_scale=speed, noise_scale=noise, noise_w_scale=0.0)
        chunk, = self.voice.synthesize(phrase, config, include_alignments=True)
        return chunk.audio_float_array, chunk.phoneme_alignments

    def split(self, phrase, speed=1.15, gap=0, noise=0.0):
        """Cuts a phrase in two between words, by default the first two."""
        sound, parts = self.say(phrase, speed, noise)
        position = 0
        for part in parts:
            if part.phoneme == " ":
                if gap == 0:
                    middle = position + part.num_samples // 2
                    return sound[:middle], sound[middle:]
                gap -= 1
            position += part.num_samples
        raise ValueError(phrase)

    def split_at_quietest(self, phrase, speed=1.15, noise=0.0):
        """Like split, but cuts at the quietest point just before the second word.

        An "s" fades in early, so cutting in the middle would lose its beginning.
        """
        first, second = self.split(phrase, speed, noise=noise)
        sound = np.concatenate([first, second])
        step = self.rate // 100
        starts = range(len(first) - 12 * step, len(first), step // 2)
        cut = min(starts, key=lambda i: np.mean(sound[i:i + step] ** 2)) + step // 2
        return sound[:cut], sound[cut:]

    def words(self):
        for number in range(1, 20):
            if number in (2, 3, 4, 13, 14, 15, 16):
                # These run into the "m" of "minutes", but stop before a "t".
                yield str(number), self.split_at_quietest("%d times." % number)[0]
            else:
                yield str(number), self.split("%d minute%s." % (number, "" if number == 1 else "s"),
                                              noise=self.NOISE if number in (6, 7) else 0.0)[0]
        # Cut from "40 minutes", "forty" is easily heard as "fourteen" once joined.
        for number, word in TENS.items():
            yield str(number), self.split_at_quietest(word + " times.", speed=1.0)[0]
        yield "second", self.split_at_quietest("1 second.", noise=self.NOISE)[1]
        yield "seconds", self.split_at_quietest("5 seconds.", noise=self.NOISE)[1]
        yield "minute", self.split("1 minute.")[1]
        yield "minutes", self.split("5 minutes.", noise=self.NOISE)[1]
        # Cut from a phrase, these would begin in the middle of a sound.
        yield "hour", self.say("hour.")[0]
        yield "hours", self.say("hours.", noise=self.NOISE)[0]
        yield "left", self.split("5 minutes left.", gap=1, noise=self.NOISE)[1]
        yield "time-is-up", self.say("Time is up!")[0]


class Emma:
    """A voice for Kokoro. Phrases are cut at the silence that comes before a "t"."""

    def __init__(self, path):
        import sherpa_onnx
        with open(os.path.join(path, "lexicon-gb-en.txt")) as file:
            lexicon = file.read()
        # The lexicon lacks "seconds", which would be skipped.
        sounds = re.search(r"^second (.*)$", lexicon, re.MULTILINE).group(1)
        with tempfile.NamedTemporaryFile("w", suffix=".txt") as file:
            file.write(lexicon.rstrip("\n") + "\nseconds " + sounds + " z\n")
            file.flush()
            self.voice = sherpa_onnx.OfflineTts(sherpa_onnx.OfflineTtsConfig(
                model=sherpa_onnx.OfflineTtsModelConfig(
                    kokoro=sherpa_onnx.OfflineTtsKokoroModelConfig(
                        model=os.path.join(path, "model.onnx"),
                        voices=os.path.join(path, "voices.bin"),
                        tokens=os.path.join(path, "tokens.txt"),
                        data_dir=os.path.join(path, "espeak-ng-data"),
                        lexicon=file.name))))
        self.rate = self.voice.sample_rate

    def say(self, phrase):
        sound = np.array(self.voice.generate(phrase, sid=21, speed=0.95).samples)
        loud = np.flatnonzero(np.abs(sound) > 0.04 * np.abs(sound).max())
        return sound[max(0, loud[0] - self.rate // 100):loud[-1] + self.rate // 75]

    def split(self, sound, start, end):
        """Cuts at the quietest point between two fractions of the length."""
        step = self.rate // 200
        loudness = [np.mean(sound[i:i + 4 * step] ** 2)
                    for i in range(0, len(sound) - 4 * step, step)]
        first = int(start * len(loudness))
        quietest = first + int(np.argmin(loudness[first:int(end * len(loudness))]))
        # Leaves out the quietest point, which may touch the sound after it.
        return sound[:quietest * step], sound[(quietest + 2) * step:]

    def split_final_s(self, sound):
        """Cuts where the last vowel or "n" turns into the hiss of an "s" or a "t"."""
        step = self.rate // 100
        frames = sound[:len(sound) // step * step].reshape(-1, step)
        power = np.abs(np.fft.rfft(frames * np.hanning(step))) ** 2
        # The bands are 100 Hz wide.
        voiced = (power[:, 40:].sum(axis=1) < 0.3 * power.sum(axis=1)) & (
            np.mean(frames ** 2, axis=1) > 0.02 ** 2)
        cut = (np.flatnonzero(voiced)[-1] + 1) * step
        return sound[:cut], sound[cut:]

    def say_plural(self, word):
        """At the end of a phrase the "s" is long enough to be heard, but soft."""
        start, s = self.split_final_s(self.say(word + "."))
        gain = np.minimum(1.7, 1 + np.arange(len(s)) / (0.01 * self.rate))
        # Without the fade, "minutes" ends in a tick.
        return np.concatenate([start, self.fade_out(s * gain, 0.05)])

    def fade_out(self, sound, seconds):
        count = int(seconds * self.rate)
        return np.concatenate([sound[:-count], sound[-count:] * np.linspace(1, 0, count)])

    def words(self):
        for number, word in enumerate(NUMBERS, 1):
            if number == 2:
                # "two times" runs together, and "two" alone starts with a murmur.
                sound = self.split(self.say("number two."), 0.25, 0.6)[1]
            else:
                sound = self.split(self.say(word + " times."), 0.3, 0.62)[0]
            if number in (1, 10) or number > 12:
                # The "n" runs into the "t" of "times", which sounds like "oned".
                sound = self.fade_out(self.split_final_s(sound)[0][:-self.rate // 50], 0.04)
            elif number in (7, 9, 11):
                # These stop in the middle of the "n".
                sound = self.fade_out(sound, 0.04)
            yield str(number), sound
        for number, word in TENS.items():
            yield str(number), self.split(self.say(word + " two."), 0.42, 0.72)[0]
        yield "minutes", self.say_plural("minutes")
        hours = self.say_plural("hours")
        yield "hours", hours
        for word in ("minute", "left"):
            yield word, self.say(word + ".")
        # Left alone, it ends in a stray "a". Cut from a phrase, it ends too early.
        yield "hour", self.fade_out(self.say("hour.")[:-self.rate // 25], 0.09)
        # Something has to follow these, or they end in a stray "a" as well.
        for word in ("second", "seconds"):
            rest = self.split(self.say("eight %s two." % word), 0.08, 0.3)[1]
            sound = self.split(rest, 0.5, 0.85)[0]
            if word == "seconds":
                # Its own "s" is hardly heard.
                sound = np.concatenate([self.split_final_s(sound)[0],
                                        self.split_final_s(hours)[1]])
            yield word, sound
        yield "time-is-up", self.say("Time is up!")


def pause_before(name):
    """How long to wait before a word, in seconds, once it is joined to others."""
    if name in ("second", "seconds"):
        return 0.07
    if name == "time-is-up":
        return 0.3
    # Separates the units from the tens, as in "20 4".
    return 0.08 if len(name) == 1 else 0.0


def finish(sound, rate, pause):
    loud = np.flatnonzero(np.abs(sound) > 0.01)
    # Drops a breath after the word.
    gaps = np.flatnonzero(np.diff(loud) > rate // 5)
    if len(gaps) > 0:
        loud = loud[:gaps[0] + 1]
    sound = sound[max(0, loud[0] - rate // 200):loud[-1] + rate // 100].copy()
    active = sound[np.abs(sound) > 0.02]
    sound *= min(LOUDNESS / np.sqrt(np.mean(active ** 2)), 0.95 / np.abs(sound).max())
    fade = np.linspace(0, 1, rate // 200)
    sound[:len(fade)] *= fade
    sound[-len(fade):] *= fade[::-1]
    return np.concatenate([np.zeros(int(pause * rate)), sound])


def write(path, sound, rate):
    """Returns the length in milliseconds."""
    buffer = io.BytesIO()
    with wave.open(buffer, "wb") as out:
        out.setparams((1, 2, rate, 0, "NONE", None))
        out.writeframes((sound * 32767).astype("<i2").tobytes())
    subprocess.run(["opusenc", "--quiet", "--bitrate", "24", "--speech", "--padding", "0",
                    "--serial", "1", "-", path], input=buffer.getvalue(), check=True)
    return round(1000 * len(sound) / rate)


def main():
    name, path = sys.argv[1:3]
    chosen = sys.argv[3:]
    voice = {"john": John, "emma": Emma}[name](path)
    folder = os.path.join(ROOT, "voice", name)
    os.makedirs(folder, exist_ok=True)
    with open(LENGTHS) as file:
        everything = json.loads(re.search(r"\{.*\}", file.read(), re.DOTALL).group())
    lengths = everything.setdefault(name, {})
    if not chosen:
        # Played first, to wake up the audio output.
        lengths["silence"] = write(os.path.join(folder, "silence.opus"),
                                   np.zeros(voice.rate // 10), voice.rate)
    for word, sound in voice.words():
        if chosen and word not in chosen:
            continue
        sound = finish(sound, voice.rate, pause_before(word))
        lengths[word] = write(os.path.join(folder, word + ".opus"), sound, voice.rate)

    with open(LENGTHS, "w") as out:
        out.write("// Made by tools/make_voice.py. The length of each recording in milliseconds.\n"
                  ".pragma library\n\nvar lengths = %s\n"
                  % json.dumps(everything, indent=4, sort_keys=True))


main()
