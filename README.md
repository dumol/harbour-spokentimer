# SpokenTimer

![SpokenTimer icon](icons/172x172/harbour-spokentimer.png)

A configurable countdown timer for Sailfish OS that says out loud at regular
times how much time has passed. Written in pure QML.

<img src="screenshots/countdown.png" width="270" alt="A running countdown"> <img src="screenshots/settings.png" width="270" alt="The timer settings">

## Build

    sfdk build

Run the tests with `qmltestrunner -import tests/stubs -input tests`.

Every push is also tested and built on
[GitHub](https://github.com/dumol/harbour-spokentimer/actions). When the version
in the spec file changes on `main`, a
[release](https://github.com/dumol/harbour-spokentimer/releases) with the RPM
is published automatically.

## Credits

The voice was generated with [Piper](https://github.com/OHF-Voice/piper1-gpl),
using a voice trained on the public domain
[LJ Speech](https://keithito.com/LJ-Speech-Dataset/) recordings.

## License

[MIT](LICENSE)
