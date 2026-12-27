import QtQuick 2.6
import Sailfish.Silica 1.0

// A ring that fills or empties once over the whole countdown. It is drawn here because
// the Silica ProgressCircle runs an animation of its own.
Item {
    id: root

    // From 1.0, full, to 0.0, empty.
    property real value: 1.0
    // Whether it fills clockwise, or empties clockwise.
    property bool filling: false
    property real lineWidth: Theme.paddingMedium

    readonly property real _radius: (Math.min(width, height) - lineWidth) / 2
    property real _drawnValue: -1

    // Redraws once the end of the ring has moved by about half a pixel. That
    // looks continuous, and saves power on long countdowns.
    function _refresh() {
        var moved = Math.abs(value - _drawnValue) * 2 * Math.PI * _radius
        if (moved >= 0.5 || (value !== _drawnValue && (value === 0 || value === 1))) {
            _drawnValue = value
            canvas.requestPaint()
        }
    }

    onValueChanged: _refresh()
    onFillingChanged: canvas.requestPaint()

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
        border.width: root.lineWidth
        border.color: Theme.highlightColor
        opacity: 0.2
    }

    Canvas {
        id: canvas

        property color color: Theme.highlightColor

        anchors.fill: parent

        onColorChanged: requestPaint()

        onPaint: {
            var context = getContext("2d")
            context.reset()
            if (root.value <= 0) {
                return
            }
            // The ring, or the gap in it, starts at twelve o'clock and grows clockwise.
            var top = -Math.PI / 2
            var turn = 2 * Math.PI
            context.beginPath()
            context.arc(width / 2, height / 2, root._radius,
                        root.filling ? top : top + (1 - root.value) * turn,
                        root.filling ? top + root.value * turn : top + turn, false)
            context.lineWidth = root.lineWidth
            context.strokeStyle = color
            context.stroke()
        }
    }
}
