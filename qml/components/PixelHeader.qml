import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

RowLayout {
    id: header
    required property bool dark
    required property int motion
    property bool dashboardMenu: false
    property bool expressive: false
    property bool whiteWordmark: false
    property string settingsLabel: "Dashboard settings"
    property bool preview: false
    property string metadataStatus: ""
    property string timerText: ""
    property bool activeTest: false
    signal action(string actionName, Item trigger)
    spacing: Mui.spacing(1)

    component ToolbarAction: PixelPill {
        iconVariant: "toolbar"
        implicitHeight: IconContext.plate("toolbar")
    }

    Rectangle {
        implicitWidth: IconContext.plate("toolbar")
        Layout.alignment: Qt.AlignVCenter
        implicitHeight: implicitWidth
        radius: header.expressive ? AppShape.large : AppShape.small
        color: header.expressive ? Theme.dashboardAccentContainer : "#aa6af8"
        Icon {
            anchors.centerIn: parent
            variant: "toolbar"
            destination: 59
            ink: header.expressive ? Theme.dashboardAccent : "#21143d"
        }
    }
    Label {
        Layout.alignment: Qt.AlignVCenter
        verticalAlignment: Text.AlignVCenter
        text: "fancy.ai"
        color: header.expressive ? Theme.dashboardInk
               : header.dark ? (header.whiteWordmark ? Theme.text : Theme.accentLight) : "#6630b4"
        font.family: header.expressive ? Theme.dashboardFont : Theme.bodyFamily
        font.pixelSize: header.width < Mui.breakpoint.md ? 16 : 21
        font.bold: true
    }
    Item { Layout.fillWidth: true }
    ToolbarAction {
        id: metadataButton
        visible: !!header.metadataStatus
        dark: header.dark
        expressive: header.expressive
        motion: header.motion
        text: header.metadataStatus
        label: header.width < 1110 ? "" : text
        symbol: 8
        onClicked: header.action("import", metadataButton)
    }
    Repeater {
        model: [{label: "Import", icon: 5, key: "import"}, {label: "AI", icon: 8, key: "ai"},
                {label: "Appearance", icon: 15, key: "appearance"}, {label: "Clocks", icon: 10, key: "clocks"},
                {label: "Reset", icon: 6, key: "reset"}]
        ToolbarAction {
            id: headerButton
            required property var modelData
            dark: header.dark
            expressive: header.expressive
            motion: header.motion
            text: modelData.label
            label: header.width < Mui.breakpoint.md ? "" : text
            symbol: modelData.icon
            onClicked: header.action(modelData.key, headerButton)
        }
    }
    Surface {
        materialRole: "buttons"
        fillColor: header.expressive ? Theme.dashboardContainer : Theme.materialFill
        fillOpacity: header.expressive ? Theme.dashboardOpacity(materialRole) : Theme.opacityFor(materialRole)
        border.width: header.expressive ? 0 : 1
        visible: !!header.timerText
        implicitWidth: timerRow.implicitWidth + 2 * Mui.spacing(1)
        implicitHeight: 36
        radius: AppShape.full(width, height)

        RowLayout {
            id: timerRow
            anchors.centerIn: parent
            spacing: Mui.spacing(1)
            Icon { Layout.alignment: Qt.AlignVCenter; variant: "status"; destination: 14; ink: header.expressive ? Theme.dashboardAccent : "#dab8ff" }
            Label {
                Layout.alignment: Qt.AlignVCenter
                verticalAlignment: Text.AlignVCenter
                text: header.timerText
                color: header.expressive ? Theme.dashboardInk : "#fff1ff"
                font.family: header.expressive ? Theme.dashboardFont : Theme.bodyFamily
                font.pixelSize: 12
                Accessible.name: "Test time " + text
            }
            ToolbarAction {
                id: submitButton
                visible: header.activeTest || header.preview
                enabled: header.activeTest
                dark: header.dark
                expressive: header.expressive
                motion: header.motion
                text: "Submit"
                filled: true
                onClicked: header.action("submit", submitButton)
            }
        }
    }
    ToolbarAction {
        id: gear
        visible: header.dashboardMenu
        dark: header.dark
        expressive: header.expressive
        motion: header.motion
        text: header.settingsLabel
        label: ""
        symbol: 33
        bare: true
        onClicked: settingsMenu.open()
        SurfaceMenu {
            id: settingsMenu
            anchorItem: gear
            SurfaceMenuItem { text: "Search questions"; symbol: 17; onTriggered: header.action("search", gear) }
            SurfaceMenuItem { text: "AI Studio"; symbol: 8; opensOverlay: true; onTriggered: header.action("studio", gear) }
            SurfaceMenuItem { text: "Simulator notifications"; symbol: 56; opensOverlay: true; onTriggered: header.action("notifications", gear) }
            SurfaceMenuItem { text: "Appearance"; symbol: 15; opensOverlay: true; onTriggered: header.action("appearance", gear) }
            SurfaceMenuItem { text: "Storage & diagnostics"; symbol: 33; opensOverlay: true; onTriggered: header.action("diagnostics", gear) }
            SurfaceMenuItem { text: header.preview ? "Use my study data" : "Show reference preview"; onTriggered: header.action("preview", gear) }
        }
    }
}
