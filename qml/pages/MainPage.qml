import QtQuick 2.6
import Sailfish.Silica 1.0
import "../components"
import "../components/Intervals.js" as Intervals

Page {
    id: page

    property var countdown
    property var settings
    property var announcer

    // Whether the timer still has the defaults, and nobody has chosen to keep them.
    readonly property bool neverSet: !settings.saved && settings.duration === 60
                                     && settings.announceEvery === 5 && settings.announceEnabled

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
            settings.saved = true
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

            PageHeader { title: qsTr("SpokenTimer") }

            ProgressRing {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(page.width, page.height) * 0.6
                height: width
                value: countdown.shownPart
                filling: !countdown.showLeft

                Label {
                    anchors.centerIn: parent
                    text: countdown.shownTime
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
                    var speaks = countdown.announceEnabled && countdown.announceEvery < countdown.duration
                            ? qsTr("Speaks every %1").arg(Intervals.describe(countdown.announceEvery / 1000))
                            : qsTr("Speaks at the end")
                    // The time passed doesn't tell how long the timer is.
                    return countdown.showLeft
                            ? speaks
                            : qsTr("Runs for %1").arg(Intervals.full(countdown.duration / 1000)) + "\n" + speaks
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

            // The settings can't be opened while it runs.
            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.secondaryColor
                visible: page.neverSet && !countdown.running
                text: qsTr("Pull down and open Settings to change how long it runs and how often it speaks.")
            }
        }
    }
}
