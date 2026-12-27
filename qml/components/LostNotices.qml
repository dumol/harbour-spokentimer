import QtQuick 2.6
import Nemo.Notifications 1.0

// Shows notifications for times that could not be said, such as during a call:
// one for the first of them, and one when the time is up.
Item {
    id: root

    property Countdown countdown
    property bool sayLeft: false

    property alias firstNotice: firstNotice
    property alias endNotice: endNotice

    // Whether an earlier time has been lost since one was last said.
    property bool _losing: false

    signal clicked()

    // Time is what had passed, in seconds, or 0 if it was only a test.
    function lost(time) {
        var elapsed = time * 1000
        if (elapsed <= 0 || elapsed > countdown.duration - countdown.remaining) {
            // A test, or the countdown has been reset since then.
            return
        }
        if (elapsed === countdown.duration) {
            _show(endNotice, qsTr("%1 passed").arg(countdown.format(elapsed)))
        } else if (!_losing) {
            _losing = true
            _show(firstNotice, sayLeft
                  ? qsTr("%1 left").arg(countdown.format(countdown.duration - elapsed))
                  : qsTr("%1 passed").arg(countdown.format(elapsed)))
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

    function _show(notice, message) {
        // Publishing it again without closing it would not alert anyone.
        notice.close()
        notice.message = message
        notice.publish()
    }

    Notification {
        id: firstNotice

        property string message

        appName: "SpokenTimer"
        appIcon: "/usr/share/icons/hicolor/172x172/apps/harbour-spokentimer.png"
        summary: message
        body: qsTr("This could not be said out loud")
        remoteActions: [{ name: "default" }]
        onClicked: root.clicked()
    }

    Notification {
        id: endNotice

        property string message

        appName: "SpokenTimer"
        appIcon: "/usr/share/icons/hicolor/172x172/apps/harbour-spokentimer.png"
        summary: qsTr("Time is up")
        body: message
        // Shown on the lock screen too.
        urgency: Notification.Critical
        remoteActions: [{ name: "default" }]
        onClicked: root.clicked()
    }
}
