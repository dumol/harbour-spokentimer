# SpokenTimer

![SpokenTimer icon](icons/172x172/harbour-spokentimer.png)

A configurable timer for Sailfish OS that says out loud at regular times how much
time has passed, or how much is left. Written in pure QML.

<img src="screenshots/countdown.png" width="270" alt="A running timer"> <img src="screenshots/settings.png" width="270" alt="The settings">

## Build

    sfdk build

Run the tests with `qmltestrunner -import tests/stubs -input tests`.

Every push is also tested and built on
[GitHub](https://github.com/dumol/harbour-spokentimer/actions). When the version
in the spec file changes on `main`, a
[release](https://github.com/dumol/harbour-spokentimer/releases) with the RPM
is published automatically.

## Contributing

See [AGENTS.md](AGENTS.md), written for people and for AI tools.

## Credits

Emma's voice was generated with
[Kokoro](https://huggingface.co/hexgrad/Kokoro-82M). John's voice was generated
with [Piper](https://github.com/OHF-Voice/piper1-gpl), using a
[voice](https://brycebeattie.com/files/tts/) trained on public domain
[LibriVox](https://librivox.org) recordings.

## License

[MIT](LICENSE)
