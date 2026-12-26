import QtQuick 2.6

Item {
    property var _pages: []
    readonly property Item currentPage: _pages.length > 0 ? _pages[_pages.length - 1] : null

    function push(page, properties) {
        var component = typeof page === "object" && page.createObject ? page : Qt.createComponent(page)
        if (component.status !== Component.Ready) {
            throw new Error(component.errorString())
        }
        var item = component.createObject(this, properties || {})
        item.anchors.fill = this
        item.pageStack = this
        _pages = _pages.concat([item])
        return item
    }

    function pop() {
        var item = currentPage
        _pages = _pages.slice(0, -1)
        item.visible = false
        item.destroy()
    }
}
