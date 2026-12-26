import QtQuick 2.6
import QtTest 1.1
import "../qml/components"

TestCase {
    id: test

    property double wall: 0
    property double up: 0
    property int readings: 0

    name: "SteadyClock"

    Component {
        id: clockComponent

        SteadyClock {
            wallClock: function() { return test.wall }
            uptime: function() {
                test.readings++
                return test.up
            }
        }
    }

    Component {
        id: realClockComponent
        SteadyClock {}
    }

    Component {
        id: countdownComponent
        Countdown {}
    }

    function init() {
        wall = 1700000000000
        up = 5000000
        readings = 0
    }

    function pass(milliseconds) {
        wall += milliseconds
        up += milliseconds
    }

    function test_readsTheUptimeOncePerSecond() {
        var clock = createTemporaryObject(clockComponent, test)
        var start = clock.now()
        for (var i = 0; i < 100; i++) {
            pass(33)
            compare(clock.now() - start, (i + 1) * 33)
        }
        verify(readings <= 5, readings)
    }

    function test_clockChanges_data() {
        return [
            { tag: "hour forward", change: 3600000 },
            { tag: "hour back", change: -3600000 },
            { tag: "second back", change: -1000 },
            { tag: "years back", change: -1600000000000 }
        ]
    }

    function test_clockChanges(data) {
        var clock = createTemporaryObject(clockComponent, test)
        var countdown = createTemporaryObject(countdownComponent, test, { clock: clock.now })
        countdown.start()
        pass(30000)
        countdown.tick()
        compare(countdown.remaining, 90000)
        wall += data.change
        pass(33)
        countdown.tick()
        compare(countdown.remaining, 89967)
        pass(29967)
        countdown.tick()
        compare(countdown.remaining, 60000)
        compare(countdown.running, true)
    }

    function test_clockChangesWhileSuspended() {
        var clock = createTemporaryObject(clockComponent, test)
        var start = clock.now()
        pass(50000)
        wall -= 3600000
        compare(clock.now() - start, 50000)
        pass(50000)
        wall += 3600000
        compare(clock.now() - start, 100000)
    }

    function test_withoutTheUptime() {
        up = NaN
        var clock = createTemporaryObject(clockComponent, test)
        var start = clock.now()
        wall += 5000
        compare(clock.now() - start, 5000)
    }

    function test_realUptime() {
        var clock = createTemporaryObject(realClockComponent, test)
        verify(clock.uptime() > 0)
        var start = clock.now()
        wait(1500)
        verify(Math.abs(clock.now() - start - 1500) < 200)
    }
}
