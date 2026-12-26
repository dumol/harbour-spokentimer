import QtQuick 2.6
import QtTest 1.1
import "../qml/components"

Item {
    id: root

    property double now: 0
    property var said: []

    Countdown {
        id: countdown
        duration: 600000
        announceEvery: 300000
        clock: function() { return root.now }
        onAnnounce: root.said.push(elapsed / 1000)
    }

    SuspendControl {
        id: control
        countdown: countdown
    }

    TestCase {
        name: "SuspendControl"

        property var keepAlive
        property var wakeUp

        function initTestCase() {
            for (var i = 0; i < control.data.length; i++) {
                var item = control.data[i]
                if (item.maximumWait !== undefined) {
                    wakeUp = item
                } else if (item.enabled !== undefined && item.interval === undefined) {
                    keepAlive = item
                }
            }
            compare(wakeUp.frequency, 0)
        }

        function init() {
            countdown.watched = true
            countdown.announceEvery = 300000
            countdown.reset()
            control.speaking = false
            root.said = []
        }

        function test_staysAwakeWhileWatched() {
            compare(keepAlive.enabled, false)
            countdown.start()
            wait(1200)
            compare(keepAlive.enabled, true)
            compare(wakeUp.enabled, false)
        }

        function test_suspendsUntilShortlyBeforeAnAnnouncement() {
            countdown.start()
            countdown.watched = false
            compare(wakeUp.enabled, true)
            compare(wakeUp.minimumWait, 285)
            compare(wakeUp.maximumWait, 290)
            // Not before the system knows when to wake up.
            compare(keepAlive.enabled, true)
            tryCompare(keepAlive, "enabled", false)

            root.now += 290000
            wakeUp.triggered()
            compare(keepAlive.enabled, true)
            compare(wakeUp.enabled, false)
            compare(countdown.untilAnnouncement, 10000)

            root.now += 10000
            tryCompare(root, "said", [300], 11000)
            compare(wakeUp.enabled, true)
            compare(wakeUp.maximumWait, 290)

            root.now += 290000
            wakeUp.triggered()
            root.now += 10000
            countdown.tick()
            compare(root.said, [300, 600])
            compare(keepAlive.enabled, false)
            compare(wakeUp.enabled, false)
        }

        function test_staysAwakeWhileSpeaking() {
            countdown.start()
            control.speaking = true
            countdown.watched = false
            compare(wakeUp.enabled, false)
            compare(keepAlive.enabled, true)
            control.speaking = false
            compare(wakeUp.enabled, true)
        }

        function test_staysAwakeForShortIntervals() {
            countdown.announceEvery = 30000
            countdown.start()
            countdown.watched = false
            compare(wakeUp.enabled, false)
            compare(keepAlive.enabled, true)
        }

        function test_opensWithTheRightTime() {
            countdown.start()
            countdown.watched = false
            tryCompare(keepAlive, "enabled", false)
            root.now += 100000
            countdown.watched = true
            compare(countdown.remaining, 500000)
            compare(keepAlive.enabled, true)
            compare(wakeUp.enabled, false)
        }

        function test_pauseEndsTheWait() {
            countdown.start()
            countdown.watched = false
            tryCompare(keepAlive, "enabled", false)
            countdown.pause()
            compare(keepAlive.enabled, false)
            compare(wakeUp.enabled, false)
        }
    }
}
