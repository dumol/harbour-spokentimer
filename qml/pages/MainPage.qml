import QtQuick 2.6
import Sailfish.Silica 1.0
import "../components"
import "../components/Intervals.js" as Intervals

Page {
    id: page

    property var countdown
    property var settings
    property var announcer

    // Leaves enough time to finish speaking.
    readonly property int minimumInterval: 5

    allowedOrientations: Orientation.All

    // The wheels only show the time that was set until they start to count.
    function titled(title, seconds) {
        return countdown.ready ? title : title + " · " + Intervals.describe(seconds)
    }

    function openSettings() {
        var dialog = pageStack.push(Qt.resolvedUrl("SettingsDialog.qml"), {
            announceEnabled: settings.announceEnabled,
            sayLeft: settings.sayLeft,
            voice: settings.voice,
            announcer: announcer
        })
        dialog.accepted.connect(function() {
            settings.announceEnabled = dialog.announceEnabled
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
                text: qsTr("Settings")
                enabled: !countdown.running
                onClicked: page.openSettings()
            }
        }

        Column {
            id: content

            width: parent.width
            spacing: Theme.paddingLarge

            // As high as a page header, but centered above the wheels.
            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                height: Theme.itemSizeLarge
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignBottom
                fontSizeMode: Text.HorizontalFit
                color: Theme.secondaryHighlightColor
                text: countdown.done && !countdown.ready
                      ? qsTr("Time is up")
                      : page.titled(qsTr("Timer"), settings.duration)
            }

            TimeWheels {
                anchors.horizontalCenter: parent.horizontalCenter
                pixelSize: Math.min(page.width, page.height) * 0.145
                enabled: countdown.ready
                animated: countdown.watched
                seconds: countdown.shownSeconds
                onChosen: {
                    // The timer may have been started during the turn.
                    if (countdown.ready) {
                        settings.duration = seconds
                    }
                }
            }

            // Always as high as with the wheels, so that the buttons stay in place.
            Item {
                width: parent.width
                height: interval.height

                Column {
                    id: interval

                    width: parent.width
                    spacing: Theme.paddingLarge
                    opacity: settings.announceEnabled ? 1 : 0
                    enabled: settings.announceEnabled

                    Label {
                        x: Theme.horizontalPageMargin
                        width: parent.width - 2 * x
                        horizontalAlignment: Text.AlignHCenter
                        fontSizeMode: Text.HorizontalFit
                        color: Theme.secondaryHighlightColor
                        text: page.titled(qsTr("Interval"), settings.announceEvery)
                    }

                    TimeWheels {
                        anchors.horizontalCenter: parent.horizontalCenter
                        pixelSize: Theme.fontSizeLarge
                        labels: [qsTr("h"), qsTr("m"), qsTr("s")]
                        minimum: page.minimumInterval
                        enabled: countdown.ready
                        animated: countdown.watched
                        seconds: countdown.shownInterval
                        onChosen: {
                            if (countdown.ready) {
                                settings.announceEvery = seconds
                            }
                        }
                    }
                }

                Label {
                    anchors.centerIn: parent
                    visible: !settings.announceEnabled
                    color: Theme.secondaryHighlightColor
                    text: qsTr("Speaks at the end")
                }
            }

            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: countdown.running ? qsTr("Pause")
                                        : countdown.ready || countdown.done ? qsTr("Start")
                                                                            : qsTr("Resume")
                onClicked: countdown.running ? countdown.pause() : countdown.start()
            }

            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("Reset")
                enabled: !countdown.ready
                onClicked: countdown.reset()
            }
        }
    }
}
