import QtQuick 2.6
import Sailfish.Silica 1.0
import "../components"
import "../components/Intervals.js" as Intervals

Page {
    id: page

    property var countdown
    property var settings
    property var announcer

    allowedOrientations: Orientation.All

    function openSettings() {
        var dialog = pageStack.push(Qt.resolvedUrl("SettingsDialog.qml"), {
            duration: settings.duration,
            announceEnabled: settings.announceEnabled,
            announceEvery: settings.announceEvery,
            sayLeft: settings.sayLeft,
            voice: settings.voice,
            announcer: announcer
        })
        dialog.accepted.connect(function() {
            settings.duration = dialog.duration
            settings.announceEnabled = dialog.announceEnabled
            settings.announceEvery = dialog.announceEvery
            settings.sayLeft = dialog.sayLeft
            settings.voice = dialog.voice
            countdown.reset()
        })
    }

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: content.height + Theme.paddingLarge

        PullDownMenu {
            MenuItem {
                text: qsTr("About")
                onClicked: pageStack.push(Qt.resolvedUrl("AboutPage.qml"))
            }

            MenuItem {
                text: qsTr("Timer settings")
                enabled: !countdown.running
                onClicked: page.openSettings()
            }
        }

        Column {
            id: content

            width: parent.width
            spacing: Theme.paddingLarge

            PageHeader { title: qsTr("SpokenTimer") }

            ProgressRing {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(page.width, page.height) * 0.6
                height: width
                value: countdown.duration > 0 ? countdown.remaining / countdown.duration : 0

                Label {
                    anchors.centerIn: parent
                    text: countdown.format(countdown.remaining)
                    font.pixelSize: countdown.duration < 3600000 ? Theme.fontSizeHuge
                                                              : Theme.fontSizeExtraLarge
                    color: Theme.highlightColor
                }
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                color: Theme.secondaryHighlightColor
                text: {
                    if (countdown.done) {
                        return qsTr("Time is up")
                    }
                    if (countdown.announceEnabled && countdown.announceEvery < countdown.duration) {
                        return qsTr("Speaks every %1")
                                .arg(Intervals.describe(countdown.announceEvery / 1000))
                    }
                    return qsTr("Speaks at the end")
                }
            }

            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: countdown.running ? qsTr("Pause")
                                        : countdown.untouched || countdown.done ? qsTr("Start")
                                                                                : qsTr("Resume")
                onClicked: countdown.running ? countdown.pause() : countdown.start()
            }

            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("Reset")
                enabled: !countdown.untouched
                onClicked: countdown.reset()
            }
        }
    }
}
