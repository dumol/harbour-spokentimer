# Working on SpokenTimer

For people contributing with the help of an AI tool, and for the tool itself.

## What it is

A timer for Sailfish OS that says the time out loud, written in pure QML and
started by `sailfish-qml`, so nothing is compiled. The package works on every
device, and should stay small. The most important rule for users: the main screen,
the cover and the voice always tell the same time, either left (the default) or
passed.

- `qml/harbour-spokentimer.qml` connects everything and holds the settings.
- `qml/pages` holds the main page, the settings to its right, and the About page,
  which opens from the pull-down menu. `qml/cover` holds the cover.
- `qml/components/Countdown.qml` keeps the time, without any user interface.
- `TimeWheels.qml` shows and sets a time in hours, minutes and seconds, with three
  of the wheels in `Wheel.qml`.
- `Announcer.qml` plays the phrases that `Phrases.js` puts together.
- `SuspendControl.qml`, `SteadyClock.qml` and `LostNotices.qml` deal with sleep,
  clock changes and phone calls.
- `tests/stubs` holds simple stand-ins for the Sailfish OS modules and for
  QtMultimedia, so the tests run on a computer.

## Limits of the phone

- Sailfish OS uses Qt 5.6. Write ES5 JavaScript: no `let`, `const`, arrow
  functions, template strings or promises, and no newer methods such as
  `includes()`, `startsWith()` or `Object.assign()`.
- Import nothing newer than QtQuick 2.6 and QtMultimedia 5.6. Newer QML syntax
  doesn't work either, whatever you import: no `enum`, inline `component`,
  `required property`, or `function onClicked()` inside `Connections`.
- **The tests don't catch any of this**, because they run on a newer Qt. The files
  in `tests/stubs` do use `enum`, but they never run on a phone.
- The stubs only have what the app uses. If you add a Silica type or property,
  check that it exists in the [Silica documentation](https://sailfishos.org/develop/docs/silica/sailfish-silica-all.html),
  and add it to the stub.
- The app runs in a sandbox. Its permissions are in the `.desktop` file. A new QML
  module also needs its package under `Requires` in the spec file.

## Decisions to keep, and why

- **Players are created once and never interrupted** while they load or play.
  This came out of chasing crashes that could not be reproduced. Their cause was
  never proven, but they have not come back. `Announcer.qml` has two exceptions
  on purpose: `_giveUp()` stops the silence that could not play, and `_prepare()`
  stops waiting for recordings that take over 2 seconds to load. Keep them.
- **One recording per word.** Whole phrases would take far more space. Words are
  started by the clock and by the lengths in `WordLengths.js`, because waiting for
  each one to report its end leaves gaps.
- **A silent recording comes first.** It wakes up the audio output, and shows
  whether the system lets the app play.
- **Time comes from `/proc/uptime`**, not only from the clock, which the user or
  the network may change. Use `SteadyClock` and not `Date.now()` for measuring.
- **The phone may sleep between announcements** to save battery. `SuspendControl`
  asks to be woken 10 to 15 seconds early. A `Timer` does not run during sleep.
- **Nothing is said late.** What could not be said during a call becomes a
  notification: one for the first loss, and one for the end if that is lost too.
- **`Wheel.qml` handles the touch itself** and is not a `PathView`, because dragging
  down on the page also opens the menu, and a swipe to the left opens the settings,
  also when it starts on a wheel. A wheel only turns once the finger moves more up or
  down than sideways, and the page can't scroll while a wheel is touched.
- **The settings are an attached page**, to the right of the main page. They have no
  "Save": every change counts at once, also while the timer runs. Silica draws the
  dots in the corners that hint at the swipe.
- **The main screen keeps its layout** when the timer starts. The same wheels set the
  times and count them.
- **The `.desktop` file names an organization and an application**, because the
  Jolla Store asks for both. The system creates folders with these names in
  `~/.config`, `~/.cache` and `~/.local/share`, so don't change them. They stay
  empty: the settings are in dconf, under `/apps/harbour-spokentimer`. Renaming a
  key there loses what users have saved.
- **`Requires` in the spec file have no versions**, which is another rule of the
  Jolla Store.

## Checking a change

On Ubuntu 24.04, install `qtdeclarative5-dev-tools`, `qml-module-qtquick2`,
`qml-module-qtquick-window2`, `qml-module-qttest`, `opus-tools` and
`python3-numpy`. Then run:

    python3 tests/check_voice.py
    QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software QML_XHR_ALLOW_FILE_READ=1 \
        /usr/lib/qt5/bin/qmltestrunner -import tests/stubs -input tests

The tests take two to three minutes, and should print no warnings, except for a
missing icon if the app is not installed. Add a test for what you change. Never skip
or weaken one to make it pass.

Build the RPM with `sfdk build` from the Sailfish SDK. Without the SDK, follow the
`rpm` job in `.github/workflows/build.yml`, which also checks the package against
the Jolla Store rules. It packs the last commit, so commit your changes first.
GitHub runs all of this on every push.

Only a real phone shows how the app sounds and looks, and whether it works while
the phone sleeps, is unplugged, or is in a call. Close the app before installing a
new RPM, or the old version keeps running. Without a phone, the emulator in the SDK
at least shows whether the app starts. The stubs don't swipe between pages or open
the menu, so try that on a phone too when you change the wheels or the pages. Say in
the pull request what was tested on a phone and what was not.

## The voices

`tools/make_voice.py` makes the recordings and `WordLengths.js`. Don't edit either
by hand. Its first lines say what to install. The models are `.tar.bz2` files in the
[sherpa-onnx releases](https://github.com/k2-fsa/sherpa-onnx/releases/tag/tts-models):

- Emma, the default: `kokoro-multi-lang-v1_0`, speaker 21, Apache 2.0 license.
- John: `vits-piper-en_US-john-medium`, trained on public domain recordings.

**Name the words to change**, as in `make_voice.py emma <model> minutes hours`.
Without words, a run replaces all the recordings of that voice, and they come out
different: Emma's on every run, some of John's too, and the rest of his on another
computer. The ones in the repository were approved by ear. `check_voice.py` finds the
faults that earlier ones had: words that begin or stop in the middle of a sound, a bit
of the next word after an "n", and a buzzing "s" or "f". It misses fainter ones, such
as a murmur before a word. So after a run, listen to every new word, and to joined
phrases such as "24 seconds", "50 minutes" and "15 minutes".

The script cuts most words out of longer phrases, so that they sound natural when
joined, and adds the pauses. A new voice needs a license that allows using it, an
entry in `make_voice.py`, in `Voices.js` and in the menu in `SettingsPage.qml`,
and credits in both `README.md` and `AboutPage.qml`.

## Contributing

- Use one branch and one pull request per change, against `main`.
- **Merging a new version publishes a release.** When `Version` in
  `rpm/harbour-spokentimer.spec` has no release yet, a push to `main` creates one
  with the RPM. So test on a phone before merging.
- Raise `Version` when the app changes, and again for every RPM given to someone
  to test, so that no two different RPMs share a number. Leave it alone when only
  documentation, tests or tools change.
- The titles of pull requests become the release notes, so write them for users.
  Pull requests that don't change the app get the label `not-in-release-notes`.
- When the main screen or the settings look different, replace the pictures in
  `screenshots` with new ones from a phone, 540 pixels wide.
- Keep the README short, and texts in the app plain and brief.
- Don't commit personal data, such as a private email address.
