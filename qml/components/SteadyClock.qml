import QtQuick 2.6

// The time in milliseconds, which keeps running evenly when the clock of the
// device is changed. It also counts the time the device spends suspended.
QtObject {
    id: root

    // Replaced by the tests.
    property var wallClock: function() { return Date.now() }
    property var uptime: function() {
        // Reading it takes well below a millisecond on a computer.
        var request = new XMLHttpRequest()
        request.open("GET", "file:///proc/uptime", false)
        request.send()
        return parseFloat(request.responseText) * 1000
    }

    // What to add to the wall clock, as of the last reading of the uptime.
    property double _offset: 0
    property double _lastRead: NaN
    property double _lastTime: 0

    function now() {
        var wall = wallClock()
        // Reads the uptime once a second at most, unless the clock has been
        // changed or the device has been suspended.
        if (!(wall >= _lastTime && wall - _lastRead < 1000)) {
            var up = uptime()
            // Without the uptime, this is just the wall clock.
            if (up > 0) {
                _offset = up - wall
            }
            _lastRead = wall
        }
        _lastTime = wall
        return wall + _offset
    }
}
