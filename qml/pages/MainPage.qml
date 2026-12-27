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

            // As high as a page header, but centered above the ring.
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                height: Theme.itemSizeLarge
                verticalAlignment: Text.AlignBottom
                color: Theme.secondaryHighlightColor
                text: qsTr("Counter")
            }

            ProgressRing {
                id: ring

                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(page.width, page.height) * 0.6
                height: width
                value: countdown.shownPart
                filling: !countdown.showLeft

                TimeWheels {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: offset
                    visible: countdown.ready
                    // Leaves the ring free.
                    pixelSize: ring.width * 0.15
                    seconds: settings.duration
                    onChosen: settings.duration = seconds
                }

                Label {
                    anchors.centerIn: parent
                    visible: !countdown.ready
                    text: countdown.shownTime
                    font.pixelSize: countdown.duration < 3600000 ? Theme.fontSizeHuge
                                                              : Theme.fontSizeExtraLarge
                    color: Theme.highlightColor
                }
            }

            // Always as high as with the wheels, so that the buttons stay in place.
            Item {
                width: parent.width
                height: interval.height

                Column {
                    id: interval

                    readonly property bool shown: countdown.ready && settings.announceEnabled

                    width: parent.width
                    spacing: Theme.paddingMedium
                    opacity: shown ? 1 : 0
                    enabled: shown

                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        color: Theme.secondaryHighlightColor
                        text: qsTr("Interval")
                    }

                    TimeWheels {
                        anchors.horizontalCenter: parent.horizontalCenter
                        pixelSize: Theme.fontSizeLarge
                        minimum: page.minimumInterval
                        seconds: settings.announceEvery
                        onChosen: settings.announceEvery = seconds
                    }
                }

                Label {
                    x: Theme.horizontalPageMargin
                    width: parent.width - 2 * x
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !interval.shown
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    color: Theme.secondaryHighlightColor
                    text: {
                        if (countdown.done && !countdown.ready) {
                            return qsTr("Time is up")
                        }
                        var speaks = countdown.announceEnabled && countdown.announceEvery < countdown.duration
                                ? qsTr("Speaks every %1").arg(Intervals.describe(countdown.announceEvery / 1000))
                                : qsTr("Speaks at the end")
                        // The time passed doesn't tell how long the timer is.
                        return countdown.showLeft || countdown.ready
                                ? speaks
                                : qsTr("Runs for %1").arg(Intervals.full(countdown.duration / 1000)) + "\n" + speaks
                    }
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
