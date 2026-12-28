import QtQuick 2.6
import QtTest 1.1

// Runs the whole app with the stand-ins in tests/stubs.
Item {
    id: root

    property double now: 0

    width: 540
    height: 1300

    Loader {
        id: loader
        anchors.fill: parent
        source: "../qml/harbour-spokentimer.qml"
    }

    TestCase {
        name: "App"
        when: windowShown

        property var app
        property var page
        property var countdown

        function find(item, test) {
            if (test(item)) {
                return item
            }
            for (var i = 0; i < item.children.length; i++) {
                var found = find(item.children[i], test)
                if (found) {
                    return found
                }
            }
            return null
        }

        function timerWheels() {
            return find(page, function(child) { return child.seconds !== undefined })
        }

        // 0 for the hours, 1 for the minutes, 2 for the seconds.
        function wheel(index) {
            return timerWheels().children[index].children[0]
        }

        function intervalWheel() {
            return find(page, function(child) { return child.horizontal === true })
        }

        function intervalLine() {
            return find(page, function(child) { return child.progress !== undefined })
        }

        // Turns a wheel slowly, by whole numbers.
        function drag(wheel, steps) {
            tryCompare(wheel, "_position", wheel._target)
            var x = wheel.width / 2
            var y = wheel.height / 2
            var way = -steps * wheel._step
            mousePress(wheel, x, y)
            // The first bit only starts the turn.
            y += way < 0 ? -20 : 20
            mouseMove(wheel, x, y)
            for (var i = 1; i <= 10; i++) {
                mouseMove(wheel, x, y + way * i / 10)
            }
            wait(100)
            mouseRelease(wheel, x, y + way)
        }

        function withText(item, text) {
            var found = find(item, function(child) {
                return child.text === text && child.clicked !== undefined
            })
            verify(found, text)
            return found
        }

        function initTestCase() {
            compare(loader.status, Loader.Ready)
            app = loader.item
            page = app.pageStack.currentPage
            countdown = page.countdown
            compare(countdown.duration, 60000)
            compare(countdown.announceEvery, 5000)
            compare(timerWheels().seconds, 60)
            compare(intervalWheel().names[intervalWheel().value], "5 s")
            compare(page.settings.sayLeft, true)
            countdown.clock = function() { return root.now }
        }

        function init() {
            app.watched = true
            page.settings.duration = 120
            page.settings.announceEnabled = true
            page.settings.announceEvery = 60
            page.settings.sayLeft = false
            page.settings.voice = "emma"
            countdown.reset()
        }

        function cleanup() {
            block(false)
            tryCompare(page.announcer, "speaking", false, 10000)
        }

        function block(blocked) {
            page.announcer._players.forEach(function(player) { player.blocked = blocked })
        }

        function notices() {
            return find(app, function(child) { return child.endNotice !== undefined })
        }

        // Lets time pass until the next announcement has been said or lost.
        function passTime(milliseconds) {
            root.now += milliseconds
            tryCompare(page.announcer, "speaking", true)
            tryCompare(page.announcer, "speaking", false, 10000)
        }

        function test_startPauseReset() {
            mouseClick(withText(page, "Start"))
            compare(countdown.running, true)
            root.now += 30000
            mouseClick(withText(page, "Pause"))
            compare(countdown.running, false)
            compare(countdown.format(countdown.remaining), "1:30")
            withText(page, "Resume")
            mouseClick(withText(page, "Reset"))
            compare(countdown.format(countdown.remaining), "2:00")
        }

        function test_speaksAndFinishes() {
            countdown.start()
            root.now += 60000
            tryCompare(page.announcer, "speaking", true)
            compare(page.announcer._speakPhrase, "emma 1 minute")
            tryCompare(page.announcer, "speaking", false)
            root.now += 60000
            tryCompare(countdown, "done", true)
            compare(page.announcer._speakPhrase, "emma 2 minutes time-is-up")
            withText(page, "Start")
            tryCompare(page.announcer, "speaking", false)
        }

        function test_speaksInTheBackground() {
            countdown.start()
            app.watched = false
            compare(countdown.watched, false)
            root.now += 60000
            tryCompare(page.announcer, "speaking", true)
            compare(page.announcer._speakPhrase, "emma 1 minute")
            tryCompare(page.announcer, "speaking", false)
        }

        function test_noticesDuringACall() {
            var first = notices().firstNotice
            var end = notices().endNotice
            var published = first.published
            page.settings.duration = 180
            block(true)
            countdown.start()
            passTime(60000)
            compare(first.shown, true)
            compare(first.summary, "1:00 passed")
            compare(end.shown, false)
            // Only the first one and the end are worth a notification.
            passTime(60000)
            compare(first.published, published + 1)
            compare(first.summary, "1:00 passed")
            passTime(60000)
            compare(first.published, published + 1)
            compare(end.shown, true)
            compare(end.body, "3:00 passed")
            var activated = app.activated
            end.clicked()
            compare(app.activated, activated + 1)
            countdown.start()
            compare(first.shown, false)
            compare(end.shown, false)
        }

        function test_callEndsInTime() {
            var first = notices().firstNotice
            var end = notices().endNotice
            block(true)
            countdown.start()
            passTime(60000)
            compare(first.shown, true)
            block(false)
            passTime(60000)
            compare(countdown.done, true)
            compare(end.shown, false)
        }

        function test_eachCallHasAFirstNotice() {
            var first = notices().firstNotice
            page.settings.duration = 300
            countdown.start()
            block(true)
            passTime(60000)
            compare(first.summary, "1:00 passed")
            block(false)
            passTime(60000)
            block(true)
            passTime(60000)
            compare(first.summary, "3:00 passed")
        }

        function test_noNoticeAfterReset() {
            var first = notices().firstNotice
            block(true)
            countdown.start()
            root.now += 60000
            tryCompare(page.announcer, "speaking", true)
            countdown.reset()
            tryCompare(page.announcer, "speaking", false, 10000)
            compare(first.shown, false)
        }

        function test_wheels() {
            compare(countdown.shownTime, "2:00")
            drag(wheel(1), 1)
            compare(page.settings.duration, 180)
            drag(wheel(2), -1)
            compare(page.settings.duration, 239)
            // Zero is too short.
            page.settings.duration = 1
            drag(wheel(2), -1)
            compare(page.settings.duration, 1)
            tryCompare(wheel(2), "_position", wheel(2)._target)
            compare(wheel(2)._target % 60, 1)
        }

        function test_intervalWheel() {
            var turned = intervalWheel()
            compare(turned.names[turned.value], "1 min")
            tryCompare(turned, "_position", turned._target)
            mouseClick(turned, turned.width - 5, 20)
            compare(page.settings.announceEvery, 120)
            tryCompare(turned, "_position", turned._target)
            mouseClick(turned, turned.width / 2, 20)
            compare(page.settings.announceEvery, 120)
            mouseClick(turned, 5, 20)
            compare(page.settings.announceEvery, 60)
        }

        // Older versions could set any interval.
        function test_uncommonInterval() {
            var turned = intervalWheel()
            page.settings.announceEvery = 45
            compare(turned.names[turned.value], "45 s")
            compare(turned._number(turned._target), turned.value)
            tryCompare(turned, "_position", turned._target)
            mouseClick(turned, turned.width - 5, 20)
            compare(page.settings.announceEvery, 60)
            tryCompare(turned, "_position", turned._target)
            mouseClick(turned, 5, 20)
            compare(page.settings.announceEvery, 45)
        }

        function test_intervalLine() {
            var line = intervalLine()
            compare(line.opacity, 0)
            page.settings.announceEvery = 10
            countdown.start()
            compare(line.opacity, 1)
            compare(intervalWheel().enabled, false)
            // Moves on without waiting for the next second.
            tryVerify(function() { return line._filled > 0.02 && line._filled < 0.1 })
            root.now += 5000
            tryVerify(function() { return line._filled >= 0.5 })
            countdown.pause()
            var filled = line._filled
            wait(100)
            compare(line._filled, filled)
            app.watched = false
            compare(line._filled, 0.5)
            countdown.start()
            wait(100)
            compare(line._filled, 0.5)
            countdown.reset()
            compare(line._filled, 0)
            compare(line.opacity, 0)
        }

        function test_wheelsKeepTheTouch() {
            var flickable = find(page, function(child) { return child.contentY !== undefined })
            var moved = 0
            function count() { moved++ }
            flickable.contentYChanged.connect(count)
            drag(wheel(1), -1)
            compare(moved, 0)
            compare(page.settings.duration, 60)
            // The same drag elsewhere does move the page.
            mousePress(page, 20, 60)
            for (var i = 1; i <= 10; i++) {
                mouseMove(page, 20, 60 + 10 * i)
            }
            mouseRelease(page, 20, 160)
            verify(moved > 0)
            flickable.contentYChanged.disconnect(count)
            tryCompare(flickable, "contentY", 0)
        }

        // The numbers that the wheels show, or will show once they stop.
        function numbers() {
            return [0, 1, 2].map(function(index) { return wheel(index).value })
        }

        function test_wheelsCount_data() {
            return [
                { tag: "passed", left: false, first: 0, later: 9, end: 90 },
                { tag: "left", left: true, first: 90, later: 81, end: 0 }
            ]
        }

        function test_wheelsCount(data) {
            page.settings.duration = 90
            page.settings.sayLeft = data.left
            countdown.start()
            compare(timerWheels().seconds, data.first)
            compare(timerWheels().enabled, false)
            compare(intervalWheel().enabled, false)
            root.now += 9000
            tryCompare(timerWheels(), "seconds", data.later)
            compare(numbers(), [0, Math.floor(data.later / 60), data.later % 60])
            root.now += 81000
            tryCompare(countdown, "done", true)
            // Not ready before the end has been said.
            compare(page.announcer.speaking, true)
            compare(timerWheels().seconds, data.end)
            compare(timerWheels().enabled, false)
            verify(find(page, function(child) { return child.text === "Time is up" }).visible)
            withText(page, "Start")
            tryCompare(page.announcer, "speaking", false, 10000)
            compare(timerWheels().seconds, 90)
            compare(timerWheels().enabled, true)
            compare(intervalWheel().enabled, true)
            compare(withText(page, "Reset").enabled, false)
            // Turned without a reset, it starts with the new time.
            drag(wheel(1), 1)
            compare(page.settings.duration, 150)
            withText(page, "Start").clicked()
            compare(countdown.running, true)
            compare(countdown.remaining, 150000)
        }

        function test_turnDuringTheStartIsIgnored() {
            var turned = wheel(1)
            tryCompare(turned, "_position", turned._target)
            mousePress(turned, 20, turned.height / 2)
            mouseMove(turned, 20, turned.height / 2 - 40)
            countdown.start()
            mouseRelease(turned, 20, turned.height / 2 - 40)
            compare(countdown.running, true)
            compare(page.settings.duration, 120)
            compare(turned._number(turned._target), turned.value)
        }

        function test_flickIsNotCutShort() {
            var turned = wheel(1)
            tryCompare(turned, "_position", turned._target)
            turned._choose(turned._target + 10, 1000)
            compare(page.settings.duration, 720)
            wait(400)
            verify(turned._position !== turned._target)
            tryCompare(turned, "_position", turned._target)
        }

        function test_wheelsJumpWhenNotWatched() {
            page.settings.sayLeft = true
            countdown.start()
            app.watched = false
            root.now += 1000
            tryCompare(timerWheels(), "seconds", 119)
            compare(timerWheels().animated, false)
            tryCompare(wheel(2), "_position", wheel(2)._target, 100)
        }

        function test_wheelsComeBackDuringACall() {
            block(true)
            countdown.start()
            root.now += 120000
            tryCompare(countdown, "done", true)
            compare(timerWheels().enabled, false)
            tryCompare(page.announcer, "speaking", false, 10000)
            compare(timerWheels().enabled, true)
            compare(notices().endNotice.shown, true)
        }

        function test_resetWhileTheEndIsSaid() {
            countdown.start()
            root.now += 120000
            tryCompare(page.announcer, "speaking", true)
            withText(page, "Reset").clicked()
            compare(timerWheels().enabled, true)
        }

        function test_openingTheAppClearsTheCover() {
            var label = find(app.coverItem, function(child) { return child.fontSizeMode !== undefined })
            countdown.start()
            app.watched = false
            root.now += 120000
            tryCompare(countdown, "done", true)
            tryCompare(page.announcer, "speaking", true)
            // Too early, so that a lost end still gets its notification.
            app.watched = true
            compare(label.text, "Time is up")
            tryCompare(page.announcer, "speaking", false, 10000)
            app.watched = false
            compare(label.text, "Time is up")
            app.watched = true
            compare(label.text, "2:00")
        }

        function test_labels() {
            var timer = find(page, function(child) { return child.text === "Timer" })
            var middle = timer.mapToItem(page, timer.width / 2, 0).x
            compare(Math.round(middle), Math.round(page.width / 2))
            countdown.start()
            compare(timer.text, "Timer · 2 minutes")
            countdown.reset()
            compare(timer.text, "Timer")
        }

        function test_nothingMovesAtTheStart() {
            function places() {
                return [timerWheels(), intervalWheel(), withText(page, "Reset")].map(function(item) {
                    return item.mapToItem(page, 0, 0).y
                })
            }
            var before = places()
            countdown.start()
            compare(places(), before)
            countdown.reset()
            page.settings.announceEnabled = false
            compare(places(), before)
        }

        function test_withoutAnnouncements() {
            var text = find(page, function(child) { return child.text === "Speaks at the end" })
            compare(text.visible, false)
            page.settings.announceEnabled = false
            compare(text.visible, true)
            compare(intervalWheel().parent.opacity, 0)
            compare(intervalWheel().enabled, false)
        }

        function test_settingsWaitWhileRunning() {
            var item = withText(page, "Settings")
            compare(item.enabled, true)
            countdown.start()
            compare(item.enabled, false)
        }

        function test_about() {
            withText(page, "About").clicked()
            verify(app.pageStack.currentPage !== page)
            verify(find(app.pageStack.currentPage, function(child) {
                return String(child.text).indexOf(">https://github.com/dumol/harbour-spokentimer<") > 0
            }))
            app.pageStack.pop()
        }

        function test_saysTheTimeLeft() {
            page.settings.duration = 180
            withText(page, "Settings").clicked()
            var dialog = app.pageStack.currentPage
            var leftSwitch = find(dialog, function(child) { return child.text === "Count down" })
            compare(leftSwitch.checked, false)
            leftSwitch.checked = true
            dialog.accept()
            compare(page.settings.sayLeft, true)
            compare(countdown.shownTime, "3:00")
            verify(find(app.coverItem, function(child) { return child.text === "3:00" }))
            block(true)
            countdown.start()
            passTime(60000)
            compare(page.announcer._speakPhrase, "emma 2 minutes left")
            compare(notices().firstNotice.summary, "2:00 left")
            block(false)
            root.now += 120000
            tryCompare(countdown, "done", true)
            tryCompare(page.announcer, "_speakPhrase", "emma time-is-up")
        }

        function test_choosesTheVoice() {
            withText(page, "Settings").clicked()
            var dialog = app.pageStack.currentPage
            var box = find(dialog, function(child) { return child.label === "Voice" })
            compare(box.currentIndex, 0)
            box.currentIndex = 1
            // Tried out before it is saved.
            withText(dialog, "Test voice").clicked()
            compare(page.announcer._speakPhrase, "john 1 minute")
            compare(page.settings.voice, "emma")
            tryCompare(page.announcer, "speaking", false, 10000)
            dialog.accept()
            compare(page.settings.voice, "john")
            countdown.start()
            passTime(60000)
            compare(page.announcer._speakPhrase, "john 1 minute")
        }

        function test_testVoiceShowsNoNotice() {
            var published = notices().firstNotice.published
            countdown.start()
            root.now += 70000
            tryCompare(page.announcer, "speaking", false, 10000)
            countdown.pause()
            tryCompare(page.announcer, "speaking", false, 10000)
            withText(page, "Settings").clicked()
            block(true)
            withText(app.pageStack.currentPage, "Test voice").clicked()
            compare(page.announcer.speaking, true)
            compare(page.announcer._speakPhrase, "emma 1 minute")
            tryCompare(page.announcer, "speaking", false, 10000)
            compare(notices().firstNotice.published, published)
            app.pageStack.pop()
        }

        function test_cover() {
            var label = find(app.coverItem, function(child) { return child.fontSizeMode !== undefined })
            var actions = find(app.coverItem, function(child) { return child.actions !== undefined }).actions
            compare(label.text, "2:00")
            actions[1].triggered()
            compare(countdown.running, true)
            root.now += 30000
            tryCompare(label, "text", "0:30")
            root.now += 90000
            tryCompare(countdown, "done", true)
            compare(label.text, "Time is up")
            actions[0].triggered()
            compare(label.text, "2:00")
            compare(countdown.running, false)
        }
    }
}
