import QtQuick 2.6
import QtTest 1.1
import QtMultimedia 5.6
import "../qml/components"
import "../qml/components/Phrases.js" as Phrases
import "../qml/components/WordLengths.js" as WordLengths

Item {
    Announcer {
        id: announcer
        upcoming: "1 minute"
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
            announcer.upcoming = "1 minute"
            tryCompare(announcer, "_loadedPhrase", "1 minute", 5000)
        }

        function test_reportsWhatIsSaid() {
            announcer.say("1 minute", 60)
            tryCompare(announcer, "speaking", false, 10000)
            compare(saidSpy.count, 1)
            compare(lostSpy.count, 0)
        }

        function test_reportsWhatIsLost() {
            var before = interruptions()
            block(true)
            announcer.say("1 minute", 60)
            tryCompare(announcer, "speaking", false, 10000)
            compare(saidSpy.count, 0)
            compare(lostSpy.count, 1)
            compare(lostSpy.signalArguments[0][0], 60)
            // The next one is said, once the system allows it.
            block(false)
            announcer.say("1 minute", 60)
            tryCompare(announcer, "speaking", false, 10000)
            compare(saidSpy.count, 1)
            compare(lostSpy.count, 1)
            compare(interruptions(), before)
        }

        function test_everyWordHasALength() {
            for (var number = 1; number < 60; number++) {
                [number, number * 60, (number % 24) * 3600].forEach(checkLengths)
            }
            checkLengths(0)
        }

        function checkLengths(time) {
            [false, true].forEach(function(sayLeft) {
                Phrases.announcement(time, 86400, sayLeft).split(" ").concat("time-is-up").forEach(function(word) {
                    verify(word === "" || WordLengths.lengths[word] > 0, word)
                })
            })
        }

        function test_longestPhraseHasEnoughPlayers() {
            // With the silence.
            compare(Phrases.announcement(1, 86400, true).split(" ").length + 1, announcer._players.length)
        }

        function test_loadsTheNextTimeEarly() {
            tryCompare(announcer, "_loadedPhrase", "1 minute")
            compare(loadedWords(), "silence 1 minute")
            announcer.say("1 minute", 60)
            announcer.upcoming = "2 minutes"
            compare(loadedWords(), "silence 1 minute")
            tryCompare(announcer, "speaking", false)
            tryCompare(announcer, "_loadedPhrase", "2 minutes")
            compare(loadedWords(), "silence 2 minutes")
            compare(interruptions(), 0)
        }

        function test_waitsForItsTurn() {
            announcer.say("40 5 seconds", 45)
            announcer.say("1 minute", 60)
            announcer.say("2 minutes", 120)
            tryCompare(announcer, "_speakPhrase", "2 minutes")
            tryCompare(announcer, "_loadedPhrase", "2 minutes")
            compare(loadedWords(), "silence 2 minutes")
            tryCompare(announcer, "speaking", false)
            compare(interruptions(), 0)
        }

        function test_givesUpWhenItCannotPlay() {
            announcer._players[0].stuck = true
            announcer.say("2 minutes 30 seconds", 150)
            verify(announcer.speaking)
            tryCompare(announcer, "speaking", false, 6000)
        }
    }
}
