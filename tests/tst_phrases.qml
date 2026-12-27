import QtQuick 2.6
import QtTest 1.1
import "../qml/components/Phrases.js" as Phrases

TestCase {
    name: "Phrases"

    function test_time() {
        compare(Phrases.time(1), "1 second")
        compare(Phrases.time(45), "40 5 seconds")
        compare(Phrases.time(60), "1 minute")
        compare(Phrases.time(120), "2 minutes")
        compare(Phrases.time(19 * 60 + 20), "19 minutes 20 seconds")
        compare(Phrases.time(3600), "1 hour")
        compare(Phrases.time(3661), "1 hour 1 minute 1 second")
        compare(Phrases.time(23 * 3600 + 59 * 60 + 59), "20 3 hours 50 9 minutes 50 9 seconds")
    }

    function test_announcement() {
        compare(Phrases.announcement(60, 180, false), "1 minute")
        compare(Phrases.announcement(180, 180, false), "3 minutes time-is-up")
        compare(Phrases.announcement(60, 180, true), "2 minutes left")
        compare(Phrases.announcement(180, 180, true), "time-is-up")
    }
}
