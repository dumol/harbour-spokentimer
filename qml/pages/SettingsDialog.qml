import QtQuick 2.6
import Sailfish.Silica 1.0
import "../components"
import "../components/Phrases.js" as Phrases
import "../components/Voices.js" as Voices

Dialog {
    id: dialog

    // Whole seconds. Set when the dialog opens, and read back on accept.
    property int duration
    property bool announceEnabled
    property int announceEvery
    property bool sayLeft
    property string voice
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
            sayLeft = leftSwitch.checked
            voice = Voices.list[voiceBox.currentIndex].id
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

            SectionHeader { text: qsTr("Run for") }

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

            TextSwitch {
                id: leftSwitch
                text: qsTr("Count down")
                description: qsTr("Shows and says the time left, instead of the time passed")
                Component.onCompleted: checked = dialog.sayLeft
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.secondaryHighlightColor
                text: durationSliders.seconds === 0
                      ? qsTr("The time needs to be longer than zero.")
                      : !dialog.canAccept
                        ? qsTr("It can speak every %1 seconds at most.").arg(dialog.minimumInterval)
                        : !announceSwitch.checked
                          ? qsTr("Speaks only when the time is up.")
                          : leftSwitch.checked
                            ? qsTr("Says how much time is left, this often, and when the time is up.")
                            : qsTr("Says how much time has passed, this often and when the time is up.")
            }

            ComboBox {
                id: voiceBox

                label: qsTr("Voice")
                currentIndex: Voices.indexOf(dialog.voice)
                // In the order of Voices.list.
                menu: ContextMenu {
                    MenuItem { text: Voices.list[0].name }
                    MenuItem { text: Voices.list[1].name }
                }
            }

            Item { width: 1; height: Theme.paddingLarge }

            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("Test voice")
                onClicked: {
                    var time = announceSwitch.checked && dialog.canAccept ? announceSliders.seconds : 60
                    dialog.announcer.say(Voices.list[voiceBox.currentIndex].id + " " + Phrases.time(time)
                                         + (leftSwitch.checked ? " left" : ""), 0)
                }
            }
        }
    }
}
