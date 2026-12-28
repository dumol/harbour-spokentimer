import QtQuick 2.6
import Sailfish.Silica 1.0
import "../components"
import "../components/Intervals.js" as Intervals

Page {
    id: page

    property var countdown
    property var settings
    property var announcer

    // Stays among the choices when another one is taken, so that the wheel
    // doesn't change while it turns.
    property int _uncommonInterval: 0
    readonly property int _interval: settings.announceEvery
    readonly property var intervals: Intervals.choices(_uncommonInterval)

    allowedOrientations: Orientation.All

    function _keepInterval() {
        if (intervals.indexOf(_interval) < 0) {
            _uncommonInterval = _interval
        }
    }

    on_IntervalChanged: _keepInterval()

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
                // The wheels only show the time that was set until they start to count.
                text: countdown.ready ? qsTr("Timer")
                                      : countdown.done ? qsTr("Time is up")
                                                       : qsTr("Timer") + " · " + Intervals.describe(settings.duration)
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

            // Always as high as with the wheel, so that the buttons stay in place.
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
                        anchors.horizontalCenter: parent.horizontalCenter
                        color: Theme.secondaryHighlightColor
                        text: qsTr("Interval")
                    }

                    // Stands still while the timer runs, only the line moves.
                    Wheel {
                        id: intervalWheel

                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Math.min(page.width, page.height) - 2 * Theme.horizontalPageMargin
                        horizontal: true
                        pixelSize: Theme.fontSizeLarge
                        enabled: countdown.ready
                        names: page.intervals.map(Intervals.shorten)
                        value: Math.max(0, page.intervals.indexOf(settings.announceEvery))
                        onChosen: {
                            if (countdown.ready) {
                                settings.announceEvery = page.intervals[number]
                            }
                        }
                    }

                    IntervalLine {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: intervalWheel.width
                        enabled: !countdown.ready
                        opacity: enabled ? 1 : 0
                        running: countdown.running
                        animated: countdown.watched
                        progress: countdown.currentInterval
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
