import QtQuick

ExpressiveText {
    id: metric
    FontMetrics { id: digits; font: metric.font }
    readonly property rect digitInk: digits.tightBoundingRect("0123456789")
    readonly property real opticalCenterY: baselineOffset + digitInk.y + digitInk.height / 2
    required property string value
    readonly property var numeric: /^(\d+)(%)?$/.exec(value)
    property real displayed: numeric ? Number(numeric[1]) : 0
    text: numeric && Motion.spatial ? Math.round(displayed) + (numeric[2] || "") : value
    Accessible.name: value
    Behavior on displayed {
        enabled: metric.visible && Motion.spatial
        SmoothedAnimation { duration: Motion.standard; maximumEasingTime: Motion.quick }
    }
}
