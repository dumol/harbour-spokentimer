import QtQuick 2.6

Item {
    property Component initialPage
    property Component cover
    property int allowedOrientations
    readonly property int defaultAllowedOrientations: Orientation.All
    readonly property alias pageStack: stack
    readonly property alias coverItem: coverLoader.item

    // For the tests.
    property int activated: 0

    width: 540
    height: 1300

    function activate() {
        activated++
    }

    PageStack {
        id: stack
        anchors.fill: parent
    }

    Loader {
        id: coverLoader
        width: 200
        height: 300
        visible: false
        sourceComponent: cover
    }

    Component.onCompleted: stack.push(initialPage)
}
