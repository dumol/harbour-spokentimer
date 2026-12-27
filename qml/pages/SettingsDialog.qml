import QtQuick 2.6
import Sailfish.Silica 1.0
import "../components"
import "../components/Phrases.js" as Phrases
import "../components/Voices.js" as Voices

Dialog {
    id: dialog

    // Set when the dialog opens, and read back on accept. The times are set on the
    // main page.
    property bool announceEnabled
    property bool sayLeft
    property string voice
    property var announcer

    allowedOrientations: Orientation.All

    onDone: {
        if (result === DialogResult.Accepted) {
            announceEnabled = announceSwitch.checked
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

            TextSwitch {
                id: announceSwitch
                text: qsTr("Speak along the way")
                description: qsTr("Otherwise it speaks only when the time is up")
                Component.onCompleted: checked = dialog.announceEnabled
            }

            TextSwitch {
                id: leftSwitch
                text: qsTr("Count down")
                description: qsTr("Shows and says the time left, instead of the time passed")
                Component.onCompleted: checked = dialog.sayLeft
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
                    dialog.announcer.say(Voices.list[voiceBox.currentIndex].id + " " + Phrases.time(60)
                                         + (leftSwitch.checked ? " left" : ""), 0)
                }
            }
        }
    }
}
