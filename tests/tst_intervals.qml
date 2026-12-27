import QtQuick 2.6
import QtTest 1.1
import "../qml/components/Intervals.js" as Intervals

TestCase {
    name: "Intervals"

    function test_describe_data() {
        return [
            { tag: "second", time: 1 },
            { tag: "7 seconds", time: 7 },
            { tag: "minute", time: 60 },
            { tag: "minute and one second", time: 61 },
            { tag: "minute and 30 seconds", time: 90 },
            { tag: "2 minutes", time: 120 },
            { tag: "2 minutes and one second", time: 121 },
            { tag: "2 minutes and 3 seconds", time: 123 },
            { tag: "21 minutes", time: 1260 },
            { tag: "hour", time: 3600 },
            { tag: "hour and one second", time: 3601 },
            { tag: "hour and 30 minutes", time: 5400 },
            { tag: "hour, one minute and one second", time: 3661 },
            { tag: "2 hours, 3 minutes and 4 seconds", time: 7384 }
        ]
    }

    function test_describe(data) {
        compare(Intervals.describe(data.time), data.tag)
    }

    function test_full() {
        compare(Intervals.full(60), "one minute")
        compare(Intervals.full(150), "2 minutes and 30 seconds")
        compare(Intervals.full(3661), "one hour, one minute and one second")
    }
}
