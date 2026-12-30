import QtQuick 2.6

// The countdown itself, without any user interface. Times are in milliseconds.
Item {
    id: root

    property int duration: 120000
    property bool announceEnabled: true
    property int announceEvery: 60000

    readonly property bool running: _running
    readonly property int remaining: _remaining
    readonly property bool done: _remaining === 0
    // Whether it would start from the beginning, so that the times can be set.
    // At the end, that is only once the end has been said.
    readonly property bool ready: !_running && (done ? !speaking : _rewound)
    property bool speaking: false

    // What to show: the time left, or otherwise the time passed. Before the
    // start it is the whole time in both cases.
    property bool showLeft: false
    readonly property int shownSeconds: ready ? duration / 1000
                                              : showLeft ? _secondsLeft : duration / 1000 - _secondsLeft
    readonly property string shownTime: format(shownSeconds * 1000)
    // The same for the current interval. The last one may be cut short by the end.
    readonly property int shownInterval: {
        var interval = announceEvery / 1000
        if (ready) {
            return interval
        }
        var passed = (duration / 1000 - _secondsLeft) % interval
        if (done && passed === 0) {
            // Nothing follows, so the last interval stays complete.
            passed = interval
        }
        return showLeft ? interval - passed : passed
    }

    // The time passed that will be announced next.
    readonly property int nextAnnouncement: announceEnabled && announceEvery > 0
                                            ? Math.min(duration, (_announced + 1) * announceEvery)
                                            : duration

    readonly property int untilAnnouncement: nextAnnouncement - (duration - _remaining)

    // Whether someone is looking at the app. If not, the phone may sleep.
    property bool watched: true

    // Must not jump when the clock of the device is changed.
    property var clock: function() { return Date.now() }

    property bool _running: false
    property int _remaining: duration
    readonly property int _secondsLeft: Math.ceil(_remaining / 1000)
    // Stays true while the duration is being changed.
    property bool _rewound: true
    property int _announced: 0
    property double _endTime: 0

    // Sent every announceEvery milliseconds, and once at the end with the
    // full duration.
    signal announce(int elapsed)

    // Sent when the countdown goes back to its beginning.
    signal rewound()

    function start() {
        if (_running || duration <= 0) {
            return
        }
        if (done) {
            reset()
        }
        _rewound = false
        _endTime = clock() + _remaining
        _running = true
    }

    function pause() {
        tick()
        _running = false
    }

    function reset() {
        _running = false
        _announced = 0
        _remaining = duration
        _rewound = true
        rewound()
    }

    // Works from the end time instead of counting ticks, so late ticks
    // cannot make the countdown drift.
    function tick() {
        if (!_running) {
            return
        }
        _remaining = Math.max(0, Math.min(duration, _endTime - clock()))
        if (_remaining === 0) {
            _running = false
            announce(duration)
        } else if (announceEnabled && announceEvery > 0) {
            // After a long gap only the latest time is announced.
            var count = Math.floor((duration - _remaining) / announceEvery)
            if (count > _announced) {
                // In this order, so that nextAnnouncement does not move on
                // before the time it names has been announced.
                announce(count * announceEvery)
                _announced = count
            }
        }
    }

    // Such as "2:00", or "1:02:00" from one hour up.
    function format(milliseconds) {
        var seconds = Math.ceil(milliseconds / 1000)
        var hours = Math.floor(seconds / 3600)
        var minutes = Math.floor(seconds / 60) % 60
        return (hours > 0 ? hours + ":" + _twoDigits(minutes) : minutes)
                + ":" + _twoDigits(seconds % 60)
    }

    function _twoDigits(number) {
        return (number < 10 ? "0" : "") + number
    }

    onDurationChanged: reset()
    // What was due while announcements were off is not said late.
    onAnnounceEnabledChanged: {
        if (announceEvery > 0) {
            _announced = Math.floor((duration - _remaining) / announceEvery)
        }
    }
    onWatchedChanged: tick()

    Timer {
        // Once a second, just when the time shown changes. Announcements are
        // due at whole seconds too, so they are not late.
        interval: root._remaining % 1000 || 1000
        repeat: true
        running: root._running
        onTriggered: root.tick()
    }
}
