import QtQuick 2.6
import Sailfish.Silica 1.0
import Nemo.Configuration 1.0
import Nemo.KeepAlive 1.2
import "components"
import "components/Phrases.js" as Phrases
import "cover"
import "pages"

ApplicationWindow {
    id: app

    // False in the background, and when the screen is off.
    property bool watched: Qt.application.active

    // The cover says that the time is up until someone opens the app, but not
    // before the end has been said or a notification shown.
    onWatchedChanged: {
        if (watched && mainCountdown.done && mainCountdown.ready) {
            mainCountdown.reset()
        }
    }

    // Saved between launches. All times are in whole seconds.
    ConfigurationGroup {
        id: appSettings

        path: "/apps/harbour-spokentimer"

        property int duration: 60
        property bool announceEnabled: true
        property int announceEvery: 5
        // Whether to show and say the time left, instead of the time passed.
        property bool sayLeft: false
        property string voice: "emma"
    }

    // What to say when this many milliseconds have passed.
    function phraseAt(elapsed) {
        return appSettings.voice + " "
                + Phrases.announcement(elapsed / 1000, appSettings.duration, appSettings.sayLeft)
    }

    SteadyClock { id: steadyClock }

    Countdown {
        id: mainCountdown

        clock: steadyClock.now

        duration: appSettings.duration * 1000
        announceEnabled: appSettings.announceEnabled
        announceEvery: appSettings.announceEvery * 1000
        showLeft: appSettings.sayLeft
        watched: app.watched
        speaking: mainAnnouncer.speaking

        onAnnounce: mainAnnouncer.say(app.phraseAt(elapsed), elapsed / 1000)
        onRewound: lostNotices.clear()
    }

    Announcer {
        id: mainAnnouncer
        clock: steadyClock.now
        upcoming: app.phraseAt(mainCountdown.nextAnnouncement)
        onSaid: lostNotices.said()
        onLost: lostNotices.lost(time)
    }

    LostNotices {
        id: lostNotices
        countdown: mainCountdown
        sayLeft: appSettings.sayLeft
        onClicked: app.activate()
    }

    SuspendControl {
        countdown: mainCountdown
        speaking: mainAnnouncer.speaking
    }

    // Keeps the screen on while the countdown is being watched.
    DisplayBlanking {
        preventBlanking: mainCountdown.running && app.watched
    }

    initialPage: Component {
        MainPage {
            countdown: mainCountdown
            settings: appSettings
            announcer: mainAnnouncer
        }
    }

    cover: Component {
        CoverPage { countdown: mainCountdown }
    }

    allowedOrientations: defaultAllowedOrientations
}
