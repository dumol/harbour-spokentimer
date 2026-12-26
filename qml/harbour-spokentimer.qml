import QtQuick 2.6
import Sailfish.Silica 1.0
import Nemo.Configuration 1.0
import Nemo.KeepAlive 1.2
import "components"
import "cover"
import "pages"

ApplicationWindow {
    id: app

    // False in the background, and when the screen is off.
    property bool watched: Qt.application.active

    // Saved between launches. All times are in whole seconds.
    ConfigurationGroup {
        id: appSettings

        path: "/apps/harbour-spokentimer"

        property int duration: 120
        property bool announceEnabled: true
        property int announceEvery: 60
    }

    SteadyClock { id: steadyClock }

    Countdown {
        id: mainCountdown

        clock: steadyClock.now

        duration: appSettings.duration * 1000
        announceEnabled: appSettings.announceEnabled
        announceEvery: appSettings.announceEvery * 1000
        watched: app.watched

        onAnnounce: mainAnnouncer.say(elapsed / 1000)
        onRewound: lostNotices.clear()
    }

    Announcer {
        id: mainAnnouncer
        clock: steadyClock.now
        upcoming: mainCountdown.nextAnnouncement / 1000
        onSaid: lostNotices.said()
        onLost: lostNotices.lost(time)
    }

    LostNotices {
        id: lostNotices
        countdown: mainCountdown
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
