import QtQuick 2.6
import Sailfish.Silica 1.0

// Picks a time of up to 23 hours, 59 minutes and 59 seconds.
Column {
    property int initialSeconds
    readonly property int seconds: Math.round(hourSlider.value) * 3600
                                   + Math.round(minuteSlider.value) * 60
                                   + Math.round(secondSlider.value)

    width: parent.width

    Slider {
        id: hourSlider

        width: parent.width
        minimumValue: 0
        maximumValue: 23
        stepSize: 1
        label: qsTr("Hours")
        valueText: Math.round(value)
        Component.onCompleted: value = Math.floor(initialSeconds / 3600)
    }

    Slider {
        id: minuteSlider

        width: parent.width
        minimumValue: 0
        maximumValue: 59
        stepSize: 1
        label: qsTr("Minutes")
        valueText: Math.round(value)
        Component.onCompleted: value = Math.floor(initialSeconds / 60) % 60
    }

    Slider {
        id: secondSlider

        width: parent.width
        minimumValue: 0
        maximumValue: 59
        stepSize: 1
        label: qsTr("Seconds")
        valueText: Math.round(value)
        Component.onCompleted: value = initialSeconds % 60
    }
}
