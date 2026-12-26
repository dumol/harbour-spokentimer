import QtQuick 2.6

// Only remembers whether it is shown.
QtObject {
    enum Urgency { Low, Normal, Critical }

    property string appName
    property string appIcon
    property string summary
    property string body
    property int urgency: Notification.Normal
    property var remoteActions: []

    // For the tests.
    property bool shown: false
    property int published: 0

    signal clicked()

    function publish() {
        shown = true
        published++
    }

    function close() {
        shown = false
    }
}
