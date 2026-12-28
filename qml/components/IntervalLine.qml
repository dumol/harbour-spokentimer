import QtQuick 2.6
import Sailfish.Silica 1.0

// A thin line that fills up until the next announcement.
Item {
    id: root

    // The seconds passed, and how many there are in all.
    property var progress: ({ passed: 0, length: 1 })
    property bool running: false
    // Whether it moves smoothly, or only once a second to save power.
    property bool animated: true

    // How much is filled, from 0 to 1.
    property real _filled: 0

    implicitHeight: Math.max(2, Math.round(Theme.paddingMedium / 2))

    // Moves on to where it has to be a second later, so that it never lags.
    function _update() {
        var now = progress.passed / progress.length
        var next = Math.min(1, (progress.passed + 1) / progress.length)
        slide.stop()
        // Stays where it is within a second, as after a pause.
        if (!enabled || !animated || now === 1 || _filled < now || _filled > next) {
            _filled = now
        }
        if (enabled && animated && running && _filled < next) {
            slide.to = next
            slide.duration = 1000 * (next - _filled) * progress.length
            slide.start()
        }
    }

    onProgressChanged: _update()
    onRunningChanged: _update()
    onAnimatedChanged: _update()
    onEnabledChanged: _update()

    NumberAnimation {
        id: slide
        target: root
        property: "_filled"
    }

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Theme.highlightColor
        opacity: 0.2
    }

    Rectangle {
        width: parent.width * root._filled
        height: parent.height
        radius: height / 2
        color: Theme.highlightColor
    }
}
