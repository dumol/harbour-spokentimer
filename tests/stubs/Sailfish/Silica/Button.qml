import QtQuick 2.6

Rectangle {
    property alias text: label.text

    signal clicked()

    width: 300
    height: 80
    color: "gray"

    Label {
        id: label
        anchors.centerIn: parent
    }

    MouseArea {
        anchors.fill: parent
        onClicked: parent.clicked()
    }
}
