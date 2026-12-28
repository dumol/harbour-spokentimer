import QtQuick 2.6
import Sailfish.Silica 1.0

Page {
    id: page

    allowedOrientations: Orientation.All

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: content.height + Theme.paddingLarge

        VerticalScrollDecorator {}

        Column {
            id: content

            width: parent.width
            spacing: Theme.paddingMedium

            PageHeader { title: qsTr("About") }

            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                source: "/usr/share/icons/hicolor/172x172/apps/harbour-spokentimer.png"
            }

            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "SpokenTimer"
                font.pixelSize: Theme.fontSizeExtraLarge
                color: Theme.highlightColor
            }

            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                // The version is filled in when the package is built.
                text: qsTr("Version %1").arg("@VERSION@")
                color: Theme.secondaryHighlightColor
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter
                color: Theme.highlightColor
                text: qsTr("A configurable timer for Sailfish OS that says out loud at regular times how much time is left, or how much has passed.")
            }

            SectionHeader { text: qsTr("Source code") }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.highlightColor
                linkColor: Theme.primaryColor
                textFormat: Text.StyledText
                text: "<a href=\"https://github.com/dumol/harbour-spokentimer\">https://github.com/dumol/harbour-spokentimer</a>"
                onLinkActivated: Qt.openUrlExternally(link)
            }

            SectionHeader { text: qsTr("License") }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.highlightColor
                text: qsTr("© 2026 dumol. Released under the MIT license.")
            }

            SectionHeader { text: qsTr("Voices") }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.highlightColor
                linkColor: Theme.primaryColor
                textFormat: Text.StyledText
                text: qsTr("Emma was generated with %1. John was generated with %2, using a voice trained on public domain %3 recordings.")
                      .arg("<a href=\"https://huggingface.co/hexgrad/Kokoro-82M\">Kokoro</a>")
                      .arg("<a href=\"https://github.com/OHF-Voice/piper1-gpl\">Piper</a>")
                      .arg("<a href=\"https://librivox.org\">LibriVox</a>")
                onLinkActivated: Qt.openUrlExternally(link)
            }
        }
    }
}
