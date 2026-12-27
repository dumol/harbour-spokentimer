import QtQuick 2.6
import QtMultimedia 5.6
import "WordLengths.js" as WordLengths

// Says a phrase by joining recordings of single words. A phrase names the voice,
// and then the words from Phrases.js, such as "emma 1 hour 40 5 minutes left".
//
// Starting a compressed recording takes a while. So every word of a phrase gets
// a player of its own, which is loaded early and then only has to be started.
//
// Players are created once, and are left alone while they load or play, because
// the media backend may not cope well with being interrupted.
Item {
    id: root

    property bool speaking: false

    // Must not jump when the clock of the device is changed.
    property var clock: function() { return Date.now() }

    // The phrase that will be said next, so that its words can load early.
    property string upcoming

    // Sent when a phrase starts to be said, or could not be said because the
    // system did not let the app play, such as during a call.
    signal said()
    signal lost(int time)

    // The silence, and at most "20 3 hours 50 9 minutes 50 9 seconds left".
    readonly property int _playerCount: 11

    // The players, in the order of the words.
    property var _players: []

    // Of the loaded phrase.
    property string _voice
    // The recordings to play, in order.
    property var _words: []
    property string _speakPhrase
    property int _speakTime
    // Said after the current phrase, if say() was called while speaking.
    property string _queuedPhrase
    property int _queuedTime
    // The phrase whose words are loaded and have not been played.
    property string _loadedPhrase
    property double _loadStart: 0
    property int _next: 0
    // When the current word should have started.
    property double _wordTime: 0

    // Time is only passed on, to say what was lost.
    function say(phrase, time) {
        if (speaking) {
            _queuedPhrase = phrase
            _queuedTime = time
            return
        }
        speaking = true
        _speakPhrase = phrase
        _speakTime = time
        giveUpTimer.restart()
        _prepare()
    }

    // Loads the phrase to say now or next, once earlier loading is done.
    function _prepare() {
        var phrase = speaking ? _speakPhrase : upcoming
        if (_players.length === 0 || phrase === "") {
            return
        }
        if (_loadedPhrase !== phrase) {
            // Loading normally takes much less than two seconds.
            if (_words.some(_isLoading) && clock() - _loadStart < 2000) {
                prepareTimer.restart()
                return
            }
            _load(phrase)
        }
        _startWhenLoaded()
    }

    function _load(phrase) {
        // The silence wakes up the audio output, and waits until the system
        // lets the app play.
        var words = phrase.split(" ")
        _voice = words[0]
        _words = ["silence"].concat(words.slice(1))
        _loadedPhrase = phrase
        _loadStart = clock()
        _next = 0
        _words.forEach(function(word, i) {
            var player = _players[i]
            var source = Qt.resolvedUrl("../../voice/" + _voice + "/" + word + ".opus")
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
        if (speaking && _next === 0 && _loadedPhrase === _speakPhrase && !_words.some(_isLoading)) {
            _next = 1
            _players[0].play()
        }
    }

    function _silenceEnded() {
        if (speaking && _next === 1) {
            giveUpTimer.stop()
            said()
            _wordTime = clock()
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
        _wordTime += WordLengths.lengths[_voice][_words[_next]]
        _next++
        wordTimer.interval = Math.max(1, _wordTime - clock())
        wordTimer.restart()
    }

    function _giveUp() {
        if (_next === 1) {
            // Otherwise it would still be waiting to play.
            _players[0].stop()
        }
        lost(_speakTime)
        _finish()
    }

    function _finish() {
        wordTimer.stop()
        endTimer.stop()
        giveUpTimer.stop()
        _loadedPhrase = ""
        speaking = false
        if (_queuedPhrase !== "") {
            var phrase = _queuedPhrase
            _queuedPhrase = ""
            say(phrase, _queuedTime)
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
        onTriggered: root._giveUp()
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
