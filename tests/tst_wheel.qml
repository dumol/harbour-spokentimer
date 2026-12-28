import QtQuick 2.6
import QtTest 1.1
import "../qml/components"

Item {
    id: root

    width: 300
    height: 400

    Wheel {
        id: wheel
        pixelSize: 50
        anchors.centerIn: parent
        onChosen: {
            choices.push(number)
            if (root.accepts) {
                value = number
            }
        }

        property var choices: []
    }

    Wheel {
        id: lying
        width: 280
        y: 300
        horizontal: true
        pixelSize: 30
        names: ["a", "b", "c", "d", "e", "f"]
        onChosen: value = number
    }

    property bool accepts: true

    TestCase {
        name: "Wheel"
        when: windowShown

        function init() {
            root.accepts = true
            wheel.count = 60
            wheel.value = 10
            tryCompare(wheel, "_position", wheel._target)
            wheel.choices = []
        }

        function shown() {
            return wheel._number(wheel._position)
        }

        // Upwards for a positive way, which leads to higher numbers.
        function move(way, steps, pause) {
            var y = wheel.height / 2
            mousePress(wheel, 30, y)
            for (var i = 1; i <= steps; i++) {
                mouseMove(wheel, 30, y - way * i / steps, 5)
            }
            wait(pause)
            mouseRelease(wheel, 30, y - way)
        }

        function test_followsTheValue() {
            wheel.value = 58
            tryCompare(wheel, "_position", wheel._target)
            compare(shown(), 58)
            // Takes the shorter way, past zero.
            var before = wheel._target
            wheel.value = 3
            compare(wheel._target, before + 5)
            compare(wheel.choices.length, 0)
        }

        function test_slowDragDoesNotFlick() {
            move(2.2 * wheel._step + 12, 20, 120)
            compare(wheel.choices, [12])
            tryCompare(wheel, "_position", wheel._target)
            compare(shown(), 12)
        }

        function test_flickGoesFurther() {
            move(2 * wheel._step, 4, 0)
            compare(wheel.choices.length, 1)
            verify(wheel._number(wheel.choices[0] - 10) > 2, wheel.choices[0])
            // Known at once, while the wheel is still turning.
            verify(shown() !== wheel.value)
            tryCompare(wheel, "_position", wheel._target)
            compare(shown(), wheel.value)
        }

        function test_touchStopsTheWheel() {
            move(2 * wheel._step, 4, 0)
            wait(50)
            mousePress(wheel, 30, wheel.height / 2)
            var position = wheel._position
            wait(100)
            compare(wheel._position, position)
            mouseRelease(wheel, 30, wheel.height / 2)
            compare(wheel.choices.length, 2)
            compare(wheel.value, wheel._number(Math.round(position)))
        }

        function test_turnsPastZero() {
            wheel.value = 0
            tryCompare(wheel, "_position", wheel._target)
            mouseClick(wheel, 30, 5)
            compare(wheel.value, 59)
            tryCompare(wheel, "_position", wheel._target)
            mouseClick(wheel, 30, wheel.height - 5)
            compare(wheel.value, 0)
        }

        function test_quickTapsAllCount() {
            for (var i = 0; i < 5; i++) {
                mouseClick(wheel, 30, wheel.height - 5)
                wait(i * 20)
            }
            compare(wheel.value, 15)
            tryCompare(wheel, "_position", wheel._target)
            compare(shown(), 15)
        }

        function test_turnsBackIfRefused() {
            root.accepts = false
            mouseClick(wheel, 30, wheel.height - 5)
            compare(wheel.choices, [11])
            compare(wheel.value, 10)
            tryCompare(wheel, "_position", wheel._target)
            compare(shown(), 10)
        }

        function test_lyingOnItsSide() {
            compare(lying.count, 6)
            var y = lying.height / 2
            mouseClick(lying, 275, y)
            compare(lying.value, 1)
            tryCompare(lying, "_position", lying._target)
            mouseClick(lying, 5, y)
            compare(lying.value, 0)
            tryCompare(lying, "_position", lying._target)
            // To the left for the next ones.
            mousePress(lying, 250, y)
            for (var i = 1; i <= 10; i++) {
                mouseMove(lying, 250 - 21 * i, y, 5)
            }
            wait(120)
            mouseRelease(lying, 40, y)
            compare(lying.value, 2)
        }

        function test_leavingTheWheelIsNoTap() {
            var before = lying.value
            mousePress(lying, 275, 20)
            mouseMove(lying, 275, 60)
            mouseMove(lying, 275, 90)
            mouseRelease(lying, 275, 90)
            compare(lying.value, before)
        }
    }
}
