pragma Singleton
import QtQuick

QtObject {
    // Off, Reduced, Balanced, Expressive. The system preference caps the effective level.
    property int preference: 2
    property bool systemReduced: false
    readonly property int level: systemReduced ? Math.min(1, preference) : preference
    readonly property bool enabled: level > 0
    readonly property bool spatial: level >= 2
    readonly property int quick: !enabled ? 0 : spatial ? 100 : 65
    readonly property int standard: !enabled ? 0 : level === 3 ? 165 : spatial ? 135 : 90
    readonly property int exit: !enabled ? 0 : spatial ? 75 : 50
    readonly property int enter: spatial ? 130 : quick
    readonly property int loadingCycle: 1250
    readonly property real spring: level === 3 ? 6.6 : 7.2
    readonly property real damping: level === 3 ? 0.76 : 0.85
    readonly property real travel: level === 3 ? 9 : spatial ? 5 : 0
    readonly property real pressedScale: level === 3 ? 0.95 : spatial ? 0.974 : 1
    readonly property real popupScale: level === 3 ? 0.965 : spatial ? 0.982 : 1
    readonly property int easing: Easing.OutCubic
    readonly property int recovery: Easing.OutCubic
}
