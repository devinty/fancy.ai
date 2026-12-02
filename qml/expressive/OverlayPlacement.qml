import QtQuick

QtObject {
    id: placement
    required property Item host
    property Item anchor: null
    required property real panelWidth
    required property real panelHeight
    property bool tracking: false
    property bool trailing: false

    readonly property rect anchorBounds: tracking && anchor && host
        ? mappedBounds(anchor, host) : Qt.rect(0, 0, 0, 0)
    readonly property real anchorBottom: anchorBounds.y + anchorBounds.height
    readonly property real spaceBelow: Math.max(0, (host?.height ?? 0) - anchorBottom - 2 * Theme.overlayGap)
    readonly property real spaceAbove: Math.max(0, anchorBounds.y - 2 * Theme.overlayGap)
    readonly property bool above: !!anchor && spaceBelow < panelHeight && spaceAbove > spaceBelow
    readonly property real x: !host ? 0 : anchor
        ? Theme.overlayPosition(anchorBounds.x + (trailing ? anchorBounds.width - panelWidth : 0), panelWidth, host.width)
        : Math.max(0, (host.width - panelWidth) / 2)
    readonly property real y: !host ? 0 : anchor
        ? Theme.overlayPosition(above ? anchorBounds.y - panelHeight - Theme.overlayGap
                                       : anchorBottom + Theme.overlayGap, panelHeight, host.height)
        : Math.max(0, (host.height - panelHeight) / 2)
    readonly property int origin: !anchor ? Item.Center
        : trailing ? (above ? Item.BottomRight : Item.TopRight)
        : (above ? Item.BottomLeft : Item.TopLeft)

    function mappedBounds(item, overlay) {
        // mapToItem does not create bindings for ancestor moves, including Flickable content.
        for (let ancestor = item; ancestor && ancestor !== overlay; ancestor = ancestor.parent) {
            const geometry = [ancestor.x, ancestor.y, ancestor.width, ancestor.height,
                              ancestor.rotation, ancestor.scale, ancestor.transformOrigin]
            if (!geometry.every(Number.isFinite))
                return Qt.rect(0, 0, 0, 0)
        }
        return item.mapToItem(overlay, Qt.rect(0, 0, item.width, item.height))
    }
}
