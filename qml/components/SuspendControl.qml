import QtQuick 2.6
import Nemo.KeepAlive 1.2

// Lets the device suspend during a countdown nobody is watching, and wakes it
// shortly before each announcement, so that it still speaks on time.
Item {
    id: root

    property var countdown
    property bool speaking: false

    readonly property bool maySuspend: countdown.running && !countdown.watched && !speaking
    readonly property int untilAnnouncement: countdown.untilAnnouncement

    // Waiting for the wake-up. Suspending is allowed a moment later, when the
    // system has surely received the request for it.
    property bool _waiting: false
    property bool _suspendAllowed: false

    // How long before an announcement to be awake, and the shortest time
    // worth suspending for, in milliseconds.
    readonly property int _margin: 10000
    readonly property int _shortest: 30000

    function _update() {
        if (!maySuspend) {
            _stopWaiting()
        } else if (!_waiting && untilAnnouncement > _shortest) {
            wakeUp.maximumWait = Math.floor((untilAnnouncement - _margin) / 1000)
            // With equal times the system would round them to a slot of its own.
            wakeUp.minimumWait = wakeUp.maximumWait - 5
            _waiting = true
        }
    }

    function _stopWaiting() {
        // In this order, so that the device is always kept awake by one of them.
        _suspendAllowed = false
        _waiting = false
    }

    onMaySuspendChanged: _update()
    onUntilAnnouncementChanged: _update()

    KeepAlive {
        enabled: (root.countdown.running || root.speaking) && !root._suspendAllowed
    }

    BackgroundJob {
        id: wakeUp

        frequency: BackgroundJob.Range
        enabled: root._waiting
        onTriggered: {
            // The timers stood still in the meantime.
            root.countdown.tick()
            root._stopWaiting()
        }
    }

    Timer {
        interval: 1000
        running: root._waiting
        onTriggered: root._suspendAllowed = true
    }
}
