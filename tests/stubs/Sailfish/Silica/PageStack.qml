import QtQuick 2.6

Item {
    property var _pages: []
    readonly property Item currentPage: _pages.length > 0 ? _pages[_pages.length - 1] : null
    // To the right of the first page.
    property Item _attached: null

    function _create(page, properties) {
        var component = typeof page === "object" && page.createObject ? page : Qt.createComponent(page)
        if (component.status !== Component.Ready) {
            throw new Error(component.errorString())
        }
        var item = component.createObject(this, properties || {})
        item.anchors.fill = this
        item.pageStack = this
        return item
    }

    function _show(pages) {
        var old = currentPage
        _pages = pages
        if (old) {
            old.visible = false
            old.status = PageStatus.Inactive
        }
        currentPage.visible = true
        currentPage.status = PageStatus.Active
    }

    function push(page, properties) {
        var item = _create(page, properties)
        _show(_pages.concat([item]))
        return item
    }

    function pushAttached(page, properties) {
        _attached = _create(page, properties)
        _attached.visible = false
        return _attached
    }

    function nextPage(page) {
        return page === _pages[0] ? _attached : null
    }

    function navigateForward() {
        _show(_pages.concat([_attached]))
    }

    function navigateBack() {
        var item = currentPage
        _show(_pages.slice(0, -1))
        if (item !== _attached) {
            item.destroy()
        }
    }

    function pop() {
        navigateBack()
    }
}
