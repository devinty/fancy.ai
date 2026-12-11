import QtQuick
import QtQuick.Controls
import QtQuick.Effects

Item {
    id: shell
    required property bool dark
    required property int motion
    required property int mode
    required property bool focusTest
    required property bool preview
    required property string timerText
    required property string metadataStatus
    required property string notice
    property alias workspace: pages
    signal navigate(int mode)
    signal action(string name, Item trigger)

    Binding { target: Theme; property: "dark"; value: shell.dark }
    Binding { target: Theme; property: "reducedMotion"; value: !shell.motion }
    Binding { target: Theme; property: "backdrop"; value: scene }

    Item {
        id: scene
        anchors.fill: parent

        Rectangle {
            anchors.fill: parent
            color: Theme.dashboardBackground
        }
        ExpressiveBackdrop {
            anchors.fill: parent
            visible: !wallpaper.hasImage && !shell.focusTest
        }
        Item {
            id: wallpaper
            anchors.fill: parent
            readonly property bool hasImage: !!themeSettings.image.toString()
            readonly property bool blurSupported: GraphicsInfo.api !== GraphicsInfo.Software && Theme.settings.blur > 0
            visible: hasImage
            Image {
                id: picture
                anchors.fill: parent
                cache: false
                asynchronous: true
                // Decode to display resolution for scaled modes. Tile and center use native pixels.
                sourceSize: (fillMode === Image.PreserveAspectCrop || fillMode === Image.PreserveAspectFit)
                    && Screen.width > 0 && Screen.height > 0
                    ? Qt.size(Math.ceil(Screen.width * Screen.devicePixelRatio),
                              Math.ceil(Screen.height * Screen.devicePixelRatio))
                    : undefined
                fillMode: ({cover: Image.PreserveAspectCrop, contain: Image.PreserveAspectFit,
                            tile: Image.Tile, center: Image.Pad})[Theme.settings.fit]
                visible: !wallpaper.blurSupported
                Component.onCompleted: source = themeSettings.image
                Connections {
                    target: themeSettings
                    function onWallpaperChanged() {
                        picture.source = ""
                        picture.source = themeSettings.image
                    }
                }
            }
            Loader {
                anchors.fill: parent
                active: wallpaper.hasImage && wallpaper.blurSupported
                sourceComponent: MultiEffect {
                    source: picture
                    autoPaddingEnabled: false
                    blurEnabled: true
                    blurMax: 40
                    blur: Theme.settings.blur / 40
                }
            }
            Rectangle {
                anchors.fill: parent
                color: "black"
                opacity: Theme.settings.dim
            }
            PixelScene {
                anchors.fill: parent
                dark: shell.dark
                foliageOnly: true
                visible: Theme.settings.foliage
            }
        }

        Item {
            id: pages
            anchors.top: toolbar.bottom
            anchors.bottom: island.top
            anchors.bottomMargin: shell.focusTest ? -island.height - 24 : 0
            width: parent.width
        }

        PixelHeader {
            id: toolbar
            z: Mui.stacking.appBar
            x: 18
            y: 10
            width: parent.width - 36
            height: 47
            dark: shell.dark
            motion: shell.motion
            whiteWordmark: true
            expressive: true
            dashboardMenu: true
            settingsLabel: "Workspace settings"
            preview: shell.preview
            timerText: shell.timerText
            activeTest: !!shell.timerText
            metadataStatus: shell.metadataStatus
            onAction: (name, trigger) => shell.action(name, trigger)
        }

        FloatingPixelNav {
            id: island
            z: Mui.stacking.navigation
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 16
            width: Math.min(parent.width - 28, compact ? 400 : Math.max(550, Math.min(785, parent.width * 0.52)))
            height: implicitHeight
            motion: shell.motion
            selection: shell.mode
            compact: parent.width < Mui.breakpoint.sm
            opacity: shell.focusTest ? 0 : 1
            enabled: !shell.focusTest
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: shell.focusTest ? 0 : shell.motion } }
            onNavigate: mode => shell.navigate(mode)
        }

        Surface {
            id: notification
            z: Mui.stacking.snackbar
            property string message: ""
            readonly property bool presented: !!shell.notice
            opacity: presented ? 1 : 0
            visible: opacity > 0
            transform: Translate { y: notification.presented ? 0 : Motion.travel * 0.55
                Behavior on y { enabled: Motion.spatial; MotionSpring {} }
            }
            Behavior on opacity { NumberAnimation { duration: Motion.quick; easing.type: Motion.easing } }
            Connections {
                target: shell
                function onNoticeChanged() { if (shell.notice) notification.message = shell.notice }
            }
            Component.onCompleted: message = shell.notice
            fillColor: Theme.dashboardContainerHigh
            fillOpacity: Theme.dashboardOpacity(materialRole)
            border.width: 0
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: shell.focusTest ? parent.bottom : island.top
            anchors.bottomMargin: 8
            width: Math.min(parent.width - 22, status.implicitWidth + 24)
            height: Math.max(31, status.contentHeight + 12)
            radius: Theme.dashboardInnerRadius
            Label {
                id: status
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                color: Theme.dashboardInk
                text: notification.message
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
        }
    }
}
