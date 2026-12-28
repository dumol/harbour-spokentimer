import QtQuick 2.6
import Sailfish.Silica 1.0

// A wheel of numbers from 0 up, like on a combination lock. It can be dragged,
// flicked, or tapped beside its middle.
Item {
    id: root

    // Shown instead of the numbers, if set.
    property var names: null
    property int count: names ? names.length : 60
    // Whether it lies on its side and turns to the left and right.
    property bool horizontal: false
    // Never changed from in here. If a chosen number is not taken over, the wheel
    // turns back.
    property int value: 0
    property int pixelSize: Theme.fontSizeHuge
    // Whether it turns to a new value, or shows it at once to save power.
    property bool animated: true

    // Sent once for every turn, right when the finger is lifted. The wheel may
    // still be spinning towards the number then.
    signal chosen(int number)

    readonly property real _step: horizontal ? width * 0.35 : pixelSize * 1.2
    // The number in the middle, which counts on after a full turn and lies
    // between two numbers while the wheel turns.
    property real _position: 0
    // Where the wheel stands, or will stop.
    property int _target: 0

    // Wide enough for a finger.
    implicitWidth: horizontal ? pixelSize * 11 : Math.max(pixelSize * 1.5, Theme.itemSizeSmall)
    implicitHeight: horizontal ? Math.max(pixelSize * 2, Theme.itemSizeSmall) : _step * 2.6

    function _shade(opacity) {
        var color = Theme.highlightColor
        return Qt.rgba(color.r, color.g, color.b, opacity)
    }

    function _number(position) {
        return ((position % count) + count) % count
    }

    function _spinTo(target, duration) {
        spin.stop()
        _target = target
        spin.to = target
        spin.duration = duration
        spin.start()
    }

    // Takes the shorter way.
    function _spinToValue() {
        var way = _number(value - _target)
        _spinTo(_target + (way > count / 2 ? way - count : way), animated ? 250 : 0)
    }

    function _choose(target, duration) {
        _spinTo(target, duration)
        chosen(_number(target))
        _follow()
    }

    function _follow() {
        if (_number(_target) !== value) {
            _spinToValue()
        }
    }

    onValueChanged: _follow()
    onCountChanged: _follow()

    Component.onCompleted: {
        spin.stop()
        _target = value
        _position = value
    }

    NumberAnimation {
        id: spin
        target: root
        property: "_position"
        easing.type: Easing.OutCubic
    }

    // Lit in the middle, so that it looks round.
    Rectangle {
        anchors.centerIn: parent
        width: root.horizontal ? parent.height : parent.width
        height: root.horizontal ? parent.width : parent.height
        // Gradients only go from top to bottom in this version of Qt.
        rotation: root.horizontal ? -90 : 0
        radius: Theme.paddingMedium
        // Fainter when it can't be turned by hand.
        opacity: !root.enabled ? 0.45 : mouseArea.pressed ? 1.0 : 0.8
        border.width: Math.max(1, Math.round(Theme.paddingMedium / 6))
        border.color: root._shade(0.6)
        gradient: Gradient {
            GradientStop { position: 0.0; color: root._shade(0.02) }
            GradientStop { position: 0.35; color: root._shade(0.3) }
            GradientStop { position: 0.65; color: root._shade(0.3) }
            GradientStop { position: 1.0; color: root._shade(0.02) }
        }
    }

    Item {
        anchors.fill: parent
        clip: true

        Repeater {
            // The number in the middle, and two on each side.
            model: 5

            Label {
                readonly property int position: Math.round(root._position) + index - 2
                readonly property real distance: position - root._position
                readonly property int number: root._number(position)

                width: root.horizontal ? root._step * 0.9 : root.width
                height: root.horizontal ? root.height : implicitHeight
                verticalAlignment: Text.AlignVCenter
                x: (root.width - width) / 2 + (root.horizontal ? distance * root._step : 0)
                y: (root.height - height) / 2 + (root.horizontal ? 0 : distance * root._step)
                horizontalAlignment: Text.AlignHCenter
                fontSizeMode: root.names ? Text.HorizontalFit : Text.FixedSize
                opacity: Math.max(0, 1 - 0.8 * Math.abs(distance))
                text: root.names ? root.names[number] : (number < 10 ? "0" : "") + number
                font.pixelSize: root.pixelSize
                color: Theme.highlightColor
            }
        }
    }

    // Not a PathView, because dragging down also opens the pulley menu. This
    // keeps the touch to itself from the start.
    MouseArea {
        id: mouseArea

        // Along the way the wheel turns.
        property real _pressAt
        property real _pressPosition
        property bool _dragged
        property bool _flicked: false
        // Numbers per millisecond.
        property real _speed
        property real _lastAt
        property double _lastTime

        anchors.fill: parent
        preventStealing: true

        function _at(mouse) {
            return root.horizontal ? mouse.x : mouse.y
        }

        onPressed: {
            // Stops the wheel after a flick. After a tap, this may be another tap.
            _dragged = _flicked && Math.abs(root._target - root._position) >= 1
            spin.stop()
            _pressAt = _lastAt = _at(mouse)
            _pressPosition = root._position
            _speed = 0
            _lastTime = Date.now()
        }

        onPositionChanged: {
            if (!_dragged && Math.abs(_at(mouse) - _pressAt) < Theme.paddingMedium) {
                return
            }
            if (!_dragged) {
                // Starts from here, so that the wheel doesn't jump.
                _dragged = true
                _pressAt = _lastAt = _at(mouse)
            }
            var time = Date.now()
            if (time > _lastTime) {
                var speed = (_lastAt - _at(mouse)) / root._step / (time - _lastTime)
                _speed = 0.4 * _speed + 0.6 * speed
                _lastTime = time
                _lastAt = _at(mouse)
            }
            root._position = _pressPosition + (_pressAt - _at(mouse)) / root._step
        }

        onReleased: {
            _flicked = _dragged
            if (!_dragged) {
                var length = root.horizontal ? width : height
                // Not a tap if the finger went off the wheel sideways.
                var side = containsMouse ? Math.round((_at(mouse) - length / 2) / root._step) : 0
                if (side === 0) {
                    root._spinTo(root._target, 200)
                } else {
                    root._choose(root._target + (side > 0 ? 1 : -1), 200)
                }
                return
            }
            // A finger that rested before it was lifted doesn't flick.
            var speed = Date.now() - _lastTime < 80 ? _speed : 0
            var way = Math.max(-root.count / 2, Math.min(root.count / 2, speed * 250))
            var target = Math.round(root._position + way)
            root._choose(target, 200 + Math.min(1000, Math.abs(way) * 60))
        }

        onCanceled: root._choose(Math.round(root._position), 200)
    }
}
