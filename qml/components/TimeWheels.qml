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
    // Below the wheels for the hours, minutes and seconds.
    property var labels: [qsTr("hours"), qsTr("minutes"), qsTr("seconds")]

    // Whether a finger is on one of the wheels.
    readonly property bool touched: _touches > 0
    property int _touches: 0

    signal chosen(int seconds)

    spacing: Theme.paddingMedium

    Repeater {
        model: [
            { unit: 3600, count: 24 },
            { unit: 60, count: 60 },
            { unit: 1, count: 60 }
        ]

        Column {
            Wheel {
                pixelSize: root.pixelSize
                animated: root.animated
                count: modelData.count
                value: Math.floor(root.seconds / modelData.unit) % modelData.count
                onTouchedChanged: root._touches += touched ? 1 : -1
                onChosen: root.chosen(Math.max(root.minimum,
                                               root.seconds + (number - value) * modelData.unit))
            }

            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.labels[index]
                font.pixelSize: Theme.fontSizeExtraSmall
                color: Theme.secondaryHighlightColor
            }
        }
    }
}
