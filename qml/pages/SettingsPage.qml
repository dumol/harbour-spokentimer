import QtQuick 2.6
import Sailfish.Silica 1.0
import "../components/Phrases.js" as Phrases
import "../components/Voices.js" as Voices

// To the right of the main page. Every change counts at once, also while the timer
// runs. The times are set on the main page.
Page {
    id: page

    property var countdown
    property var settings
    property var announcer

    allowedOrientations: Orientation.All

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: content.height + Theme.paddingLarge

        VerticalScrollDecorator {}

        Column {
            id: content

            width: parent.width

            PageHeader { title: qsTr("Settings") }

            TextSwitch {
                text: qsTr("Speak along the way")
                description: qsTr("Otherwise it speaks only when the time is up")
                automaticCheck: false
                checked: settings.announceEnabled
                onClicked: settings.announceEnabled = !settings.announceEnabled
            }

            TextSwitch {
                text: qsTr("Count down")
                description: qsTr("Shows and says the time left, instead of the time passed")
                automaticCheck: false
                checked: settings.sayLeft
                onClicked: settings.sayLeft = !settings.sayLeft
            }

            ComboBox {
                label: qsTr("Voice")
                currentIndex: Voices.indexOf(settings.voice)
                // In the order of Voices.list.
                menu: ContextMenu {
                    MenuItem { text: Voices.list[0].name }
                    MenuItem { text: Voices.list[1].name }
                }
                onCurrentIndexChanged: {
                    if (currentIndex >= 0) {
                        settings.voice = Voices.list[currentIndex].id
                    }
                }
            }

            Item { width: 1; height: Theme.paddingLarge }

            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("Test voice")
                // It would get in the way of the announcements.
                enabled: !countdown.running
                onClicked: {
                    announcer.say(settings.voice + " " + Phrases.time(60)
                                  + (settings.sayLeft ? " left" : ""), 0)
                }
            }
        }
    }
}
