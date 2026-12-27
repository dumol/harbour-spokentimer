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

        function hint() {
            return find(page, function(child) {
                return child.text !== undefined && String(child.text).indexOf("Pull down") === 0
            })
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
            compare(hint().visible, true)
            countdown.clock = function() { return root.now }
        }

        function init() {
            app.watched = true
            page.settings.duration = 120
            page.settings.announceEnabled = true
            page.settings.announceEvery = 60
            page.settings.sayLeft = false
            page.settings.voice = "emma"
            page.settings.saved = false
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

        function test_settings() {
            withText(page, "Settings").clicked()
            var dialog = app.pageStack.currentPage
            compare(dialog.duration, 120)
            var minutes = find(dialog, function(child) { return child.label === "Minutes" })
            minutes.value = 0
            compare(dialog.canAccept, false)
            minutes.value = 5
            compare(dialog.canAccept, true)
            dialog.accept()
            compare(app.pageStack.currentPage, page)
            compare(page.settings.duration, 300)
            compare(countdown.format(countdown.remaining), "5:00")
        }

        function test_settingsWaitWhileRunning() {
            var item = withText(page, "Settings")
            compare(item.enabled, true)
            countdown.start()
            compare(item.enabled, false)
        }

        function test_speaksEvery() {
            var line = find(page, function(child) {
                return child.text !== undefined && String(child.text).indexOf("Speaks") >= 0
            })
            compare(line.text, "Runs for 2 minutes\nSpeaks every minute")
            page.settings.announceEvery = 7
            compare(line.text, "Runs for 2 minutes\nSpeaks every 7 seconds")
        }

        function test_hint() {
            compare(hint().visible, false)
            page.settings.duration = 60
            page.settings.announceEvery = 5
            compare(hint().visible, true)
            countdown.start()
            compare(hint().visible, false)
            countdown.reset()
            compare(hint().visible, true)
            // Saving the defaults keeps them on purpose.
            withText(page, "Settings").clicked()
            app.pageStack.currentPage.accept()
            compare(page.settings.duration, 60)
            compare(hint().visible, false)
        }

        function test_about() {
            withText(page, "About").clicked()
            verify(app.pageStack.currentPage !== page)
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
            verify(find(page, function(child) { return child.text === "3:00" }))
            verify(find(app.coverItem, function(child) { return child.text === "3:00" }))
            verify(find(page, function(child) { return child.text === "Speaks every minute" }))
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
            compare(label.text, "0:00")
            actions[1].triggered()
            compare(countdown.running, true)
            root.now += 30000
            tryCompare(label, "text", "0:30")
            root.now += 90000
            tryCompare(countdown, "done", true)
            compare(label.text, "Time is up")
            actions[0].triggered()
            compare(label.text, "0:00")
            compare(countdown.running, false)
        }
    }
}
