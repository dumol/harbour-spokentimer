import QtQuick 2.6
import Nemo.Notifications 1.0

// Shows notifications for times that could not be said, such as during a call:
// one for the first of them, and one when the time is up.
Item {
    id: root

    property Countdown countdown

    property alias firstNotice: firstNotice
    property alias endNotice: endNotice

    // Whether an earlier time has been lost since one was last said.
    property bool _losing: false

    signal clicked()

    // Time is in seconds.
    function lost(time) {
        var elapsed = time * 1000
        if (elapsed > countdown.duration - countdown.remaining) {
            // The countdown has been reset since then.
            return
        }
        if (elapsed === countdown.duration) {
            _show(endNotice, elapsed)
        } else if (!_losing) {
            _losing = true
            _show(firstNotice, elapsed)
        }
    }

    // To be called when a time has been said.
    function said() {
        _losing = false
    }

    function clear() {
        _losing = false
        firstNotice.close()
        endNotice.close()
    }

    function _show(notice, elapsed) {
        // Publishing it again without closing it would not alert anyone.
        notice.close()
        notice.passed = qsTr("%1 passed").arg(countdown.format(elapsed))
        notice.publish()
    }

    Notification {
        id: firstNotice

        property string passed

        appName: "SpokenTimer"
        appIcon: "/usr/share/icons/hicolor/172x172/apps/harbour-spokentimer.png"
        summary: passed
        body: qsTr("This could not be said out loud")
        remoteActions: [{ name: "default" }]
        onClicked: root.clicked()
    }

    Notification {
        id: endNotice

        property string passed

        appName: "SpokenTimer"
        appIcon: "/usr/share/icons/hicolor/172x172/apps/harbour-spokentimer.png"
        summary: qsTr("Time is up")
        body: passed
        // Shown on the lock screen too.
        urgency: Notification.Critical
        remoteActions: [{ name: "default" }]
        onClicked: root.clicked()
    }
}
