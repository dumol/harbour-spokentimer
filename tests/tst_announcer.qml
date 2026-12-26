import QtQuick 2.6
import QtTest 1.1
import QtMultimedia 5.6
import "../qml/components"
import "../qml/components/WordLengths.js" as WordLengths

Item {
    Announcer {
        id: announcer
        upcoming: 60
    }

    SignalSpy {
        id: speakingSpy
        target: announcer
        signalName: "speakingChanged"
    }

    SignalSpy {
        id: saidSpy
        target: announcer
        signalName: "said"
    }

    SignalSpy {
        id: lostSpy
        target: announcer
        signalName: "lost"
    }

    TestCase {
        name: "Announcer"
        when: windowShown

        function words(time) {
            return announcer.wordsFor(time).join(" ")
        }

        function loadedWords() {
            return announcer._words.join(" ")
        }

        // Whether any player was interrupted, or started before it had loaded.
        function interruptions() {
            return announcer._players.reduce(function(sum, player) {
                return sum + player.interruptions
            }, 0)
        }

        function block(blocked) {
            announcer._players.forEach(function(player) { player.blocked = blocked })
        }

        function init() {
            saidSpy.clear()
            lostSpy.clear()
        }

        function cleanup() {
            announcer._players.forEach(function(player) { player.stuck = false })
            block(false)
            tryCompare(announcer, "speaking", false, 10000)
            announcer.upcoming = 60
            tryCompare(announcer, "_loadedTime", 60, 5000)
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

        function test_reportsWhatIsSaid() {
            announcer.say(60)
            tryCompare(announcer, "speaking", false, 10000)
            compare(saidSpy.count, 1)
            compare(lostSpy.count, 0)
        }

        function test_reportsWhatIsLost() {
            var before = interruptions()
            block(true)
            announcer.say(60)
            tryCompare(announcer, "speaking", false, 10000)
            compare(saidSpy.count, 0)
            compare(lostSpy.count, 1)
            compare(lostSpy.signalArguments[0][0], 60)
            // The next one is said, once the system allows it.
            block(false)
            announcer.say(60)
            tryCompare(announcer, "speaking", false, 10000)
            compare(saidSpy.count, 1)
            compare(lostSpy.count, 1)
            compare(interruptions(), before)
        }

        function test_everyWordHasALength() {
            for (var number = 1; number < 60; number++) {
                [number, number * 60, (number % 24) * 3600].forEach(function(time) {
                    announcer.wordsFor(time).forEach(function(word) {
                        verify(WordLengths.lengths[word] > 0, word)
                    })
                })
            }
        }

        function test_longestPhraseHasEnoughPlayers() {
            compare(announcer.wordsFor(23 * 3600 + 59 * 60 + 59).length + 1, announcer._players.length)
        }

        function test_loadsTheNextTimeEarly() {
            tryCompare(announcer, "_loadedTime", 60)
            compare(loadedWords(), "silence 1 minute")
            announcer.say(60)
            announcer.upcoming = 120
            compare(loadedWords(), "silence 1 minute")
            tryCompare(announcer, "speaking", false)
            tryCompare(announcer, "_loadedTime", 120)
            compare(loadedWords(), "silence 2 minutes")
            compare(interruptions(), 0)
        }

        function test_waitsForItsTurn() {
            announcer.say(45)
            announcer.say(60)
            announcer.say(120)
            tryCompare(announcer, "_speakTime", 120)
            tryCompare(announcer, "_loadedTime", 120)
            compare(loadedWords(), "silence 2 minutes")
            tryCompare(announcer, "speaking", false)
            compare(interruptions(), 0)
        }

        function test_givesUpWhenItCannotPlay() {
            announcer._players[0].stuck = true
            announcer.say(150)
            verify(announcer.speaking)
            tryCompare(announcer, "speaking", false, 6000)
        }
    }
}
