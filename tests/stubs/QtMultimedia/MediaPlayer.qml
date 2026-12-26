import QtQuick 2.6

// Loads after a moment, and then plays for a moment, without any sound.
Item {
    id: root

    enum Status { UnknownStatus, NoMedia, Loading, Loaded, Stalled, Buffering, Buffered, EndOfMedia, InvalidMedia }

    property url source
    property int status: MediaPlayer.NoMedia
    // For the tests: whether loading finishes, and what went wrong.
    property bool stuck: false
    property int interruptions: 0

    function play() {
        if (status !== MediaPlayer.Loaded) {
            interruptions++
            return
        }
        status = MediaPlayer.Buffered
        playTimer.start()
    }

    onSourceChanged: {
        if (loadTimer.running || playTimer.running) {
            interruptions++
        }
        playTimer.stop()
        loadTimer.stop()
        if (source.toString() === "") {
            status = MediaPlayer.NoMedia
        } else {
            status = MediaPlayer.Loading
            loadTimer.start()
        }
    }

    Timer {
        id: loadTimer
        interval: 30
        onTriggered: if (!root.stuck) root.status = MediaPlayer.Loaded
    }

    Timer {
        id: playTimer
        interval: 100
        onTriggered: root.status = MediaPlayer.EndOfMedia
    }
}
