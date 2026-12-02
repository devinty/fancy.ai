pragma Singleton
import QtQuick

QtObject {
    readonly property int extraSmall: 4
    readonly property int small: 8
    readonly property int medium: 12
    readonly property int large: 16
    readonly property int extraLarge: 24
    readonly property int container: 28
    readonly property int expressive: 32

    function full(width, height) {
        return Math.max(0, Math.min(width, height) / 2)
    }

    function clamp(radius, width, height) {
        return Math.min(radius, full(width, height))
    }

    function morph(resting, active, progress, width, height) {
        const blend = Math.max(0, Math.min(1, progress))
        const cap = full(width, height)
        const start = Math.min(resting, cap)
        const end = Math.min(active, cap)
        return start + (end - start) * blend
    }
}
