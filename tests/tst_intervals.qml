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
}
