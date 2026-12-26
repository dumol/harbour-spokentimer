import QtQuick 2.6
import Sailfish.Silica 1.0
import Nemo.Configuration 1.0
import Nemo.KeepAlive 1.2
import "components"
import "cover"
import "pages"

ApplicationWindow {
    id: app

    // Saved between launches. All times are in whole seconds.
    ConfigurationGroup {
        id: appSettings

        path: "/apps/harbour-spokentimer"

        property int duration: 120
        property bool announceEnabled: true
        property int announceEvery: 60
    }

    Countdown {
        id: mainCountdown

        duration: appSettings.duration * 1000
        announceEnabled: appSettings.announceEnabled
        announceEvery: appSettings.announceEvery * 1000

        onAnnounce: mainAnnouncer.say(elapsed / 1000)
    }

    Announcer {
        id: mainAnnouncer
        upcoming: mainCountdown.nextAnnouncement / 1000
    }

    // Stops the device from suspending, so it speaks on time even when
    // the app is in the background or the screen has been switched off.
    KeepAlive {
        enabled: mainCountdown.running || mainAnnouncer.speaking
    }

    // Keeps the screen on while the countdown is being watched.
    DisplayBlanking {
        preventBlanking: mainCountdown.running && Qt.application.active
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
