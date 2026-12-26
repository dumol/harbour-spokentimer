import QtQuick 2.6

Page {
    property bool canAccept: true
    property int result: DialogResult.None

    signal done()
    signal accepted()

    function accept() {
        if (canAccept) {
            result = DialogResult.Accepted
            done()
            accepted()
            pageStack.pop()
        }
    }
}
