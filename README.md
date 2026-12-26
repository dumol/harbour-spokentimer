# SpokenTimer

![SpokenTimer icon](icons/172x172/harbour-spokentimer.png)

A countdown timer for Sailfish OS that says out loud how much time has passed.
Written in pure QML.

## Build

    sfdk build

Run the tests with `qmltestrunner -import tests/stubs -input tests`.

Every push is also tested and built on
[GitHub](https://github.com/dumol/harbour-spokentimer/actions), where the RPM
can be downloaded.

## Credits

The voice was generated with [Piper](https://github.com/OHF-Voice/piper1-gpl),
using a voice trained on the public domain
[LJ Speech](https://keithito.com/LJ-Speech-Dataset/) recordings.

## License

[MIT](LICENSE)
