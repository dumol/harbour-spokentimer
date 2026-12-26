import QtQuick 2.6

// The tests send triggered() themselves.
QtObject {
    enum Frequency { Range = 0, OneHour = 3600 }

    property bool enabled
    property int frequency: BackgroundJob.OneHour
    property int minimumWait
    property int maximumWait

    signal triggered()
}
