import QtQuick 2.6
import Sailfish.Silica 1.0
import "../components"

Dialog {
    id: dialog

    // Whole seconds. Set when the dialog opens, and read back on accept.
    property int duration
    property bool announceEnabled
    property int announceEvery
    property var announcer

    // Leaves enough time to finish speaking.
    readonly property int minimumInterval: 5

    allowedOrientations: Orientation.All
    canAccept: durationSliders.seconds > 0
               && (!announceSwitch.checked || announceSliders.seconds >= minimumInterval)

    onDone: {
        if (result === DialogResult.Accepted) {
            duration = durationSliders.seconds
            announceEnabled = announceSwitch.checked
            announceEvery = announceSliders.seconds
        }
    }

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: content.height + Theme.paddingLarge

        VerticalScrollDecorator {}

        Column {
            id: content

            width: parent.width

            DialogHeader { acceptText: qsTr("Save") }

            SectionHeader { text: qsTr("Count down from") }

            DurationSliders {
                id: durationSliders
                initialSeconds: dialog.duration
            }

            SectionHeader { text: qsTr("Say the time every") }

            TextSwitch {
                id: announceSwitch
                text: qsTr("Speak along the way")
                Component.onCompleted: checked = dialog.announceEnabled
            }

            DurationSliders {
                id: announceSliders
                initialSeconds: dialog.announceEvery
                enabled: announceSwitch.checked
                opacity: enabled ? 1.0 : 0.4
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.secondaryHighlightColor
                text: durationSliders.seconds === 0
                      ? qsTr("The countdown needs to be longer than zero.")
                      : !dialog.canAccept
                        ? qsTr("It can speak every %1 seconds at most.").arg(dialog.minimumInterval)
                        : announceSwitch.checked
                          ? qsTr("Says how much time has passed, this often and at the end.")
                          : qsTr("Says how much time has passed, only at the end.")
            }

            Item { width: 1; height: Theme.paddingLarge }

            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("Test voice")
                onClicked: dialog.announcer.say(announceSwitch.checked && dialog.canAccept
                                                ? announceSliders.seconds : 60)
            }
        }
    }
}
