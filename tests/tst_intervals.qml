import QtQuick 2.6
import QtTest 1.1
import "../qml/components/Intervals.js" as Intervals

TestCase {
    name: "Intervals"

    function test_describe_data() {
        return [
            { tag: "1 second", time: 1 },
            { tag: "7 seconds", time: 7 },
            { tag: "1 minute", time: 60 },
            { tag: "1 minute and 1 second", time: 61 },
            { tag: "2 minutes", time: 120 },
            { tag: "2 minutes and 3 seconds", time: 123 },
            { tag: "21 minutes", time: 1260 },
            { tag: "1 hour", time: 3600 },
            { tag: "1 hour and 1 second", time: 3601 },
            { tag: "1 hour and 30 minutes", time: 5400 },
            { tag: "2 hours, 3 minutes and 4 seconds", time: 7384 }
        ]
    }

    function test_describe(data) {
        compare(Intervals.describe(data.time), data.tag)
    }

    function test_shorten_data() {
        return [
            { tag: "5 s", time: 5 },
            { tag: "1 min", time: 60 },
            { tag: "1 min 30 s", time: 90 },
            { tag: "1 h", time: 3600 },
            { tag: "2 h 3 min 4 s", time: 7384 }
        ]
    }

    function test_shorten(data) {
        compare(Intervals.shorten(data.time), data.tag)
    }

    function test_choices() {
        var common = Intervals.choices(0)
        compare(common[0], 5)
        compare(Intervals.choices(60), common)
        var more = Intervals.choices(45)
        compare(more.length, common.length + 1)
        compare(more.slice(4, 7), [30, 45, 60])
    }
}
