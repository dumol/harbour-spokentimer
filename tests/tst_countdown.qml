import QtQuick 2.6
import QtTest 1.1
import "../qml/components"

TestCase {
    id: test

    property double now: 0
    property var said: []
    // What nextAnnouncement was at each announcement.
    property var named: []

    name: "Countdown"

    Countdown {
        id: countdown
        clock: function() { return test.now }
        onAnnounce: {
            test.said.push(elapsed / 1000)
            test.named.push(countdown.nextAnnouncement / 1000)
        }
    }

    function advance(seconds) {
        now += seconds * 1000
        countdown.tick()
    }

    function init() {
        now = 1000000
        countdown.duration = 120000
        countdown.announceEvery = 60000
        countdown.announceEnabled = true
        countdown.reset()
        said = []
        named = []
    }

    function test_defaultRun() {
        compare(countdown.format(countdown.remaining), "2:00")
        countdown.start()
        advance(59.999)
        compare(said, [])
        advance(0.001)
        compare(said, [60])
        compare(countdown.format(countdown.remaining), "1:00")
        for (var i = 0; i < 59; i++) {
            advance(1)
        }
        compare(said, [60])
        compare(countdown.nextAnnouncement, 120000)
        advance(1)
        compare(said, [60, 120])
        compare(countdown.running, false)
        compare(countdown.done, true)
    }

    function test_saysTimePassedNotTimeLeft() {
        countdown.duration = 210000
        countdown.start()
        for (var i = 0; i < 210; i++) {
            advance(1)
        }
        compare(said, [60, 120, 180, 210])
    }

    function test_otherInterval() {
        countdown.announceEvery = 45000
        countdown.start()
        for (var i = 0; i < 120; i++) {
            advance(1)
        }
        compare(said, [45, 90, 120])
        compare(named, said)
    }

    function test_nothingLateWhenTurnedOn() {
        countdown.announceEvery = 30000
        countdown.announceEnabled = false
        countdown.start()
        advance(70)
        countdown.announceEnabled = true
        compare(countdown.nextAnnouncement, 90000)
        advance(1)
        compare(said, [])
        advance(19)
        compare(said, [90])
    }

    function test_shownTime() {
        compare(countdown.shownTime, "2:00")
        countdown.start()
        compare(countdown.shownTime, "0:00")
        advance(29.5)
        compare(countdown.shownTime, "0:29")
        advance(0.5)
        compare(countdown.shownTime, "0:30")
        countdown.showLeft = true
        compare(countdown.shownTime, "1:30")
        countdown.showLeft = false
        advance(90)
        compare(countdown.shownTime, "2:00")
        compare(countdown.ready, true)
    }

    function test_shownInterval_data() {
        return [
            // Before the start, at each of the times below, and at the end.
            { tag: "passed", left: false, shown: [45, 0, 44, 0, 1, 0], atEnd: 30 },
            { tag: "left", left: true, shown: [45, 45, 1, 45, 44, 45], atEnd: 15 }
        ]
    }

    function test_shownInterval(data) {
        countdown.announceEvery = 45000
        countdown.showLeft = data.left
        countdown.speaking = true
        var shown = [countdown.shownInterval]
        countdown.start()
        var steps = [0, 44, 1, 1, 44]
        for (var i = 0; i < steps.length; i++) {
            advance(steps[i])
            shown.push(countdown.shownInterval)
        }
        compare(shown, data.shown)
        advance(30)
        compare(countdown.done, true)
        compare(countdown.shownInterval, data.atEnd)
        countdown.speaking = false
        compare(countdown.shownInterval, 45)
        countdown.showLeft = false
    }

    function test_lastIntervalStaysComplete() {
        countdown.speaking = true
        countdown.start()
        // In one go, as after a long sleep.
        advance(120)
        compare(countdown.shownInterval, 60)
        countdown.showLeft = true
        compare(countdown.shownInterval, 0)
        countdown.showLeft = false
        countdown.speaking = false
    }

    function test_newDurationKeepsItReady() {
        var changes = 0
        function count() { changes++ }
        countdown.readyChanged.connect(count)
        countdown.duration = 90000
        compare(countdown.shownSeconds, 90)
        countdown.readyChanged.disconnect(count)
        compare(changes, 0)
    }

    function test_format() {
        compare(countdown.format(5000), "0:05")
        compare(countdown.format(3599000), "59:59")
        compare(countdown.format(3600000), "1:00:00")
        compare(countdown.format(86399000), "23:59:59")
    }

    function test_pauseHoldsTime() {
        countdown.start()
        advance(30)
        countdown.pause()
        advance(500)
        compare(countdown.remaining, 90000)
        countdown.start()
        advance(30)
        countdown.pause()
        countdown.start()
        advance(1)
        compare(said, [60])
    }

    function test_restartSpeaksAgain() {
        countdown.start()
        advance(60)
        advance(60)
        countdown.start()
        compare(countdown.remaining, 120000)
        advance(60)
        compare(said, [60, 120, 60])
    }

    function test_resetWhileRunning() {
        countdown.start()
        advance(70)
        countdown.reset()
        compare(countdown.running, false)
        compare(countdown.ready, true)
    }

    function test_longGapSaysOnlyTheLatest() {
        countdown.duration = 600000
        countdown.start()
        advance(185)
        compare(said, [180])
        advance(1000)
        compare(said, [180, 600])
    }

    function test_announcementsOff() {
        countdown.announceEnabled = false
        countdown.start()
        advance(60)
        advance(60)
        compare(said, [120])
    }

    function test_oncePerSecond() {
        var original = countdown.clock
        var ticks = 0
        countdown.clock = function() {
            ticks++
            return Date.now()
        }
        countdown.duration = 3000
        countdown.announceEvery = 1000
        var begin = Date.now()
        countdown.start()
        tryCompare(countdown, "done", true, 4000)
        verify(Math.abs(Date.now() - begin - 3000) < 200)
        compare(said, [1, 2, 3])
        verify(ticks < 12, ticks)
        countdown.clock = original
    }

    function test_realClock() {
        var original = countdown.clock
        countdown.clock = function() { return Date.now() }
        countdown.duration = 2000
        countdown.announceEvery = 1000
        var begin = Date.now()
        countdown.start()
        tryCompare(countdown, "done", true, 2500)
        verify(Math.abs(Date.now() - begin - 2000) < 200)
        compare(said, [1, 2])
        countdown.clock = original
    }
}
