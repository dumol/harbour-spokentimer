import QtQuick 2.6
import Sailfish.Silica 1.0

// Wheels for the hours, minutes and seconds of a time, to set it or to show it.
Row {
    id: root

    // Never changed from in here, only by whoever receives chosen().
    property int seconds: 0
    property int minimum: 1
    property int pixelSize: Theme.fontSizeHuge
    property bool animated: true

    signal chosen(int seconds)

    spacing: Theme.paddingMedium

    Repeater {
        model: [
            { unit: 3600, count: 24, label: qsTr("h") },
            { unit: 60, count: 60, label: qsTr("min") },
            { unit: 1, count: 60, label: qsTr("s") }
        ]

        Column {
            Wheel {
                pixelSize: root.pixelSize
                animated: root.animated
                count: modelData.count
                value: Math.floor(root.seconds / modelData.unit) % modelData.count
                onChosen: root.chosen(Math.max(root.minimum,
                                               root.seconds + (number - value) * modelData.unit))
            }

            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: modelData.label
                font.pixelSize: Theme.fontSizeExtraSmall
                color: Theme.secondaryHighlightColor
            }
        }
    }
}
