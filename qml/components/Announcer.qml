import QtQuick 2.6
import QtMultimedia 5.6
import "WordLengths.js" as WordLengths

// Says a time such as "2 minutes" or "1 hour 45 minutes" by joining recordings
// of single words. Times are in seconds.
//
// Starting a compressed recording takes a while. So every word of a phrase gets
// a player of its own, which is loaded early and then only has to be started.
//
// Players are created once, and are left alone while they load or play, because
// the media backend may not cope well with being interrupted.
Item {
    id: root

    property bool speaking: false

    // The time that will be said next, so that its words can load early.
    property int upcoming: 0

    // How often to try again, in milliseconds, when the system does not let the
    // app play, such as during a call.
    property int retryInterval: 5000

    // The silence, and at most "20 3 hours 50 9 minutes 50 9 seconds".
    readonly property int _playerCount: 10

    // The players, in the order of the words.
    property var _players: []

    // The recordings to play, in order.
    property var _words: []
    property int _speakTime: -1
    // Said after the current time, if say() was called while speaking.
    property int _queuedTime: -1
    property bool _queuedFinal: false
    // How many more times to try, and whether that has begun.
    property int _retriesLeft: 0
    property bool _retrying: false
    // The time whose words are loaded and have not been played.
    property int _loadedTime: -1
    property double _loadStart: 0
    property int _next: 0
    // When the current word should have started.
    property double _wordTime: 0

    // If the system does not let the app play, the last time of a countdown is
    // said as soon as it does, within an hour. Any other time is only said up
    // to about half a minute late, because it would be misleading after that.
    function say(time, isFinal) {
        if (_retrying) {
            // The new time replaces the one that could not be said.
            forget()
        }
        if (speaking) {
            _queuedTime = time
            _queuedFinal = isFinal === true
            return
        }
        speaking = true
        _speakTime = time
        _retriesLeft = Math.round((isFinal ? 3600000 : 30000) / retryInterval)
        giveUpTimer.restart()
        _prepare()
    }

    // Stops trying to say what could not be said so far.
    function forget() {
        _queuedTime = -1
        _retriesLeft = 0
        if (_retrying) {
            _finish()
        }
    }

    function wordsFor(time) {
        return _count(Math.floor(time / 3600), "hour")
                .concat(_count(Math.floor(time / 60) % 60, "minute"))
                .concat(_count(Math.floor(time) % 60, "second"))
    }

    // For example "40", "5", "minutes".
    function _count(number, unit) {
        if (number === 0) {
            return []
        }
        var words = []
        if (number < 20) {
            words.push(String(number))
        } else {
            words.push(String(number - number % 10))
            if (number % 10 > 0) {
                words.push(String(number % 10))
            }
        }
        words.push(number === 1 ? unit : unit + "s")
        return words
    }

    // Loads the time to say now or next, once earlier loading is done.
    function _prepare() {
        var time = speaking ? _speakTime : upcoming
        if (_players.length === 0 || time <= 0) {
            return
        }
        if (_loadedTime !== time) {
            // Loading normally takes much less than two seconds.
            if (_words.some(_isLoading) && Date.now() - _loadStart < 2000) {
                prepareTimer.restart()
                return
            }
            _load(time)
        }
        _startWhenLoaded()
    }

    function _load(time) {
        // The silence wakes up the audio output, and waits until the system
        // lets the app play.
        _words = ["silence"].concat(wordsFor(time))
        _loadedTime = time
        _loadStart = Date.now()
        _next = 0
        _words.forEach(function(word, i) {
            var player = _players[i]
            var source = Qt.resolvedUrl("../../voice/" + word + ".opus")
            if (player.source.toString() === source.toString()) {
                if (player.status === MediaPlayer.Loaded) {
                    return
                }
                // Setting the same source again would not go back to the start.
                player.source = ""
            }
            player.source = source
        })
    }

    function _isLoading(word, i) {
        var status = _players[i].status
        return status === MediaPlayer.NoMedia || status === MediaPlayer.Loading
    }

    function _startWhenLoaded() {
        if (speaking && _next === 0 && _loadedTime === _speakTime && !_words.some(_isLoading)) {
            _next = 1
            _players[0].play()
        }
    }

    function _silenceEnded() {
        if (speaking && _next === 1) {
            giveUpTimer.stop()
            retryTimer.stop()
            _retrying = false
            _wordTime = Date.now()
            _playNext()
        }
    }

    // Starts each word by the clock. Waiting for the previous word to report
    // that it has ended would leave a gap.
    function _playNext() {
        if (_next === _words.length) {
            endTimer.restart()
            return
        }
        _players[_next].play()
        _wordTime += WordLengths.lengths[_words[_next]]
        _next++
        wordTimer.interval = Math.max(1, _wordTime - Date.now())
        wordTimer.restart()
    }

    // Called when the silence has not been played.
    function _playLater() {
        if (_next === 1 && _retriesLeft > 0 && _queuedTime < 0) {
            _retrying = true
            _retriesLeft--
            retryTimer.restart()
            _players[0].play()
        } else {
            _finish()
        }
    }

    function _finish() {
        wordTimer.stop()
        endTimer.stop()
        giveUpTimer.stop()
        retryTimer.stop()
        if (_retrying) {
            _retrying = false
            _players[0].stop()
        }
        _loadedTime = -1
        speaking = false
        if (_queuedTime >= 0) {
            var time = _queuedTime
            _queuedTime = -1
            say(time, _queuedFinal)
        } else {
            _prepare()
        }
    }

    // Waits a moment, because changed settings arrive one by one.
    onUpcomingChanged: prepareTimer.restart()

    Component.onCompleted: {
        var players = []
        for (var i = 0; i < _playerCount; i++) {
            players.push(playerComponent.createObject(root, { index: i }))
        }
        _players = players
        _prepare()
    }

    Timer {
        id: prepareTimer
        interval: 100
        onTriggered: root._prepare()
    }

    Timer {
        id: wordTimer
        onTriggered: root._playNext()
    }

    // Lets the last word fade out.
    Timer {
        id: endTimer
        interval: 500
        onTriggered: root._finish()
    }

    // For when the system does not let the app play, such as during a call.
    Timer {
        id: giveUpTimer
        interval: 4000
        onTriggered: root._playLater()
    }

    Timer {
        id: retryTimer
        interval: root.retryInterval
        onTriggered: root._playLater()
    }

    Component {
        id: playerComponent

        MediaPlayer {
            property int index

            onStatusChanged: {
                if (index === 0 && status === MediaPlayer.EndOfMedia) {
                    root._silenceEnded()
                } else {
                    root._startWhenLoaded()
                }
            }
        }
    }
}
