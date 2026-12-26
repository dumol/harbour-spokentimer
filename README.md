# SpokenTimer

![SpokenTimer icon](icons/172x172/harbour-spokentimer.png)

A pure QML countdown timer for Sailfish OS that says out loud how much time has
passed. It counts down from 2 minutes and says "1 minute" and "2 minutes" along
the way. Pull down and choose *Timer settings* to change the length and how
often it speaks.

## Build and install

With the Sailfish SDK:

    sfdk build
    sfdk deploy --sdk

Or copy a built RPM to the phone and, with developer mode on:

    devel-su pkcon install-local harbour-spokentimer-0.5.0-1.noarch.rpm

## Layout

- `qml/components/Countdown.qml`: the countdown logic, with no user interface
- `qml/components/Announcer.qml`: says a time by joining recorded words
- `qml/pages`, `qml/cover`: the screens
- `voice`: one Opus recording per word, made by `tools/make_voice.py`
- `icons`: drawn in `harbour-spokentimer.svg`, rendered by `tools/make_icons.py`
- `tests`: run with `qmltestrunner -input tests`

## Credits

The voice was generated with [Piper](https://github.com/OHF-Voice/piper1-gpl)
and its `en_US-ljspeech-high` voice, trained on the public domain
[LJ Speech](https://keithito.com/LJ-Speech-Dataset/) recordings. The icon uses
the Sailfish OS app icon shape.

## License

MIT, see [LICENSE](LICENSE).
