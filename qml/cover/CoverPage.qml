import QtQuick 2.6
import Sailfish.Silica 1.0

CoverBackground {
    id: cover

    property var countdown

    Label {
        anchors.centerIn: parent
        width: parent.width - 2 * Theme.paddingMedium
        horizontalAlignment: Text.AlignHCenter
        fontSizeMode: Text.HorizontalFit
        text: cover.countdown.done ? qsTr("Time is up")
                                   : cover.countdown.format(cover.countdown.remaining)
        font.pixelSize: Theme.fontSizeExtraLarge
        color: Theme.highlightColor
    }

    CoverActionList {
        CoverAction {
            iconSource: "image://theme/icon-cover-refresh"
            onTriggered: cover.countdown.reset()
        }

        CoverAction {
            iconSource: cover.countdown.running ? "image://theme/icon-cover-pause"
                                                : "image://theme/icon-cover-play"
            onTriggered: cover.countdown.running ? cover.countdown.pause()
                                                 : cover.countdown.start()
        }
    }
}
