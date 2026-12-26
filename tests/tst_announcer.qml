import QtQuick 2.6
import QtTest 1.1
import "../qml/components"
import "../qml/components/WordLengths.js" as WordLengths

TestCase {
    name: "Announcer"

    Announcer { id: announcer }

    function words(time) {
        return announcer.wordsFor(time).join(" ")
    }

    function test_words() {
        compare(words(1), "1 second")
        compare(words(45), "40 5 seconds")
        compare(words(60), "1 minute")
        compare(words(120), "2 minutes")
        compare(words(19 * 60 + 20), "19 minutes 20 seconds")
        compare(words(3600), "1 hour")
        compare(words(3661), "1 hour 1 minute 1 second")
        compare(words(23 * 3600 + 59 * 60 + 59), "20 3 hours 50 9 minutes 50 9 seconds")
    }

    function test_everyWordHasARecording() {
        for (var number = 1; number < 60; number++) {
            [number, number * 60, (number % 24) * 3600].forEach(function(time) {
                announcer.wordsFor(time).forEach(function(word) {
                    verify(WordLengths.lengths[word] > 0, word)
                })
            })
        }
    }
}
