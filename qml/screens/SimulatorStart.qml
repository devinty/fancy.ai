import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: screen
    required property bool dark
    required property int motion
    required property var plan
    required property bool pending
    required property bool skipMastered
    required property bool skipPreviouslyWrong
    required property bool untimed
    required property var pausedAttempt
    required property string pausedClock

    signal start
    signal settings
    signal skipChanged(bool enabled)
    signal skipWrongChanged(bool enabled)

    readonly property bool stacked: width < 760
    readonly property bool shortWindow: height < 660

    component SessionChip: ExpressiveSurface {
        id: chip
        required property string caption
        required property int symbol
        readonly property real maximumWidth: Math.max(135, content.width * (screen.stacked ? 0.72 : 0.34))
        role: "raised"
        followOpacity: false
        width: Math.min(maximumWidth, chipRow.implicitWidth + 28)
        height: screen.shortWindow ? 36 : 47
        radius: height / 2
        Accessible.role: Accessible.StaticText
        Accessible.name: caption
        RowLayout {
            id: chipRow
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            spacing: 7
            DockIcon { destination: chip.symbol; ink: Theme.dashboardAccent; Layout.preferredWidth: 20; Layout.preferredHeight: 20 }
            ExpressiveText { text: chip.caption; role: "label"; Layout.fillWidth: true; elide: Text.ElideRight }
        }
    }

    component SkipToggle: ExpressiveSwitch {
        id: toggle
        required property int symbol
        Layout.fillWidth: true
        implicitHeight: screen.shortWindow ? 44 : 54
        padding: 0
        Accessible.name: text
        trailing: true
        trackWidth: 54
        trackHeight: 28
        contentItem: RowLayout {
            spacing: 10
            DockIcon {
                destination: toggle.symbol
                ink: Theme.dashboardAccent
                Layout.preferredWidth: 24
                Layout.preferredHeight: 24
            }
            ExpressiveText {
                Layout.fillWidth: true
                Layout.rightMargin: toggle.indicator.width + 10
                text: toggle.text
                font.pixelSize: screen.stacked ? 15 : 18
                elide: Text.ElideRight
            }
        }
    }

    Flickable {
        id: viewport
        anchors.fill: parent
        anchors.margins: 15
        contentWidth: width
        contentHeight: content.y + content.height + 15
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

        ColumnLayout {
            id: content
            width: Math.min(viewport.width - 4, screen.stacked ? 550 : 970)
            x: (viewport.width - width) / 2
            y: Math.max(8, Math.min(screen.stacked ? 18 : 83, (viewport.height - height) * 0.45))
            height: implicitHeight
            spacing: screen.shortWindow ? 12 : screen.stacked ? 17 : 28

            GridLayout {
                Layout.fillWidth: true
                columns: screen.stacked ? 1 : 2
                columnSpacing: 36
                rowSpacing: 9

                Item {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: screen.shortWindow && screen.stacked ? 150 : screen.stacked ? 220 : 340
                    Layout.preferredHeight: screen.shortWindow && screen.stacked ? 102 : screen.stacked ? 154 : 252
                    Rectangle {
                        width: parent.width * 0.89
                        height: parent.height * 0.87
                        anchors.centerIn: parent
                        rotation: -11
                        radius: height * 0.40
                        topLeftRadius: height * 0.54
                        bottomRightRadius: height * 0.29
                        color: Theme.dashboardAccentContainer
                    }
                    Canvas {
                        anchors.fill: parent
                        anchors.margins: screen.stacked ? 7 : 11
                        onWidthChanged: requestPaint()
                        onHeightChanged: requestPaint()
                        onPaint: {
                            const ctx = getContext("2d")
                            ctx.clearRect(0, 0, width, height)
                            ctx.save()
                            ctx.scale(width / 112, height / 80)
                            function block(color, x, y, w, h) {
                                ctx.fillStyle = color
                                ctx.fillRect(x, y, w, h)
                            }
                            block("#131229", 3, 72, 105, 4)
                            block("#29234b", 13, 22, 14, 42)
                            block("#464077", 17, 16, 19, 49)
                            block("#8071aa", 22, 12, 48, 51)
                            block("#b9a1d2", 27, 10, 43, 3)
                            block("#bfa8dd", 28, 13, 46, 45)
                            block("#9c82be", 27, 56, 48, 7)
                            block("#594876", 32, 17, 36, 39)
                            block("#201d3c", 34, 19, 33, 34)
                            block("#18182e", 36, 21, 29, 30)
                            for (let row = 22; row < 51; row += 4)
                                block("#20203f", 37, row, 27, 1)
                            for (let n = 0; n < 4; ++n) {
                                block("#c5a2eb", 40 + n, 28 + n, 2, 1)
                                block("#c5a2eb", 43 - n, 32 + n, 2, 1)
                            }
                            block("#ad87d7", 49, 36, 9, 2)
                            block("#5f4c88", 40, 62, 21, 6)
                            block("#826ca7", 35, 67, 34, 3)
                            block("#735d9b", 46, 68, 56, 7)
                            block("#ae94c3", 43, 69, 57, 4)
                            for (let x = 47; x < 96; x += 5)
                                block("#34294d", x, 69, 3, 2)
                            block("#d1b3de", 58, 73, 27, 1)
                            for (let n = 0; n < 3; ++n) {
                                const x = 4 - n, y = 59 + n * 5
                                block(n % 2 ? "#42356b" : "#77506d", x, y, 33, 5)
                                block("#b78169", x + 2, y + 1, 19, 3)
                                block("#d5a18a", x + 3, y + 1, 16, 1)
                                block("#4d3e69", x + 23, y + 1, 6, 3)
                            }
                            block("#52385a", 83, 56, 15, 11)
                            block("#a0717b", 81, 56, 18, 2)
                            block("#77506b", 86, 59, 3, 7)
                            block("#688354", 90, 20, 2, 36)
                            for (let i = 0; i < 9; ++i) {
                                const y = 12 + i * 4
                                const x = i % 2 ? 90 : 84
                                block(i % 3 ? "#6a9857" : "#a1ad58", x, y, 8, 2)
                                block("#47654c", x + 2, y + 2, 6, 2)
                            }
                            block("#a2a45d", 90, 6, 7, 4)
                            block("#6f8b54", 84, 9, 9, 3)
                            ctx.restore()
                        }
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 9
                    SessionChip { visible: !screen.shortWindow || !screen.stacked; caption: "Simulator"; symbol: 14; height: 35 }
                    ExpressiveText {
                        Layout.fillWidth: true
                        text: screen.pausedAttempt ? "Test Paused" : "Ready to Start"
                        role: "display"
                        font.pixelSize: screen.stacked ? 35 : 53
                        wrapMode: Text.Wrap
                    }
                    ExpressiveText {
                        Layout.fillWidth: true
                        text: screen.pausedAttempt ? "Resume from where you left off."
                            : screen.untimed ? "Work through your questions at your own pace."
                            : "Take a timed practice test from your sets."
                        color: Theme.dashboardMuted
                        font.pixelSize: screen.stacked ? 15 : 19
                        wrapMode: Text.Wrap
                    }
                    Flow {
                        Layout.fillWidth: true
                        Layout.topMargin: 6
                        spacing: 7
                        SessionChip {
                            caption: (screen.pausedAttempt ? screen.pausedAttempt.examTitle : screen.plan.title) || ""
                            symbol: 1
                            visible: !!caption
                        }
                        SessionChip {
                            readonly property int questionCount: screen.pausedAttempt ? screen.pausedAttempt.questions.length : screen.plan.count
                            caption: questionCount + (questionCount === 1 ? " question" : " questions")
                            symbol: 0
                        }
                        SessionChip {
                            caption: screen.pausedAttempt ? screen.pausedClock
                                : screen.untimed ? "Untimed" : screen.plan.minutes + " min"
                            symbol: 10
                        }
                    }
                }
            }

            ExpressiveSurface {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: Math.min(content.width, 755)
                implicitHeight: settingsColumn.implicitHeight + 18
                radius: 25
                bottomRightRadius: 19
                ColumnLayout {
                    id: settingsColumn
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 10
                    anchors.leftMargin: 18
                    anchors.rightMargin: 18
                    spacing: 0
                    SkipToggle {
                        symbol: 38
                        text: "Skip mastered questions"
                        checked: screen.skipMastered
                        onToggled: screen.skipChanged(checked)
                    }
                    Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.dashboardContainerHigh }
                    SkipToggle {
                        symbol: 6
                        text: "Skip previously wrong questions"
                        checked: screen.skipPreviouslyWrong
                        onToggled: screen.skipWrongChanged(checked)
                    }
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: Math.min(content.width, 755)
                Layout.maximumWidth: Layout.preferredWidth
                spacing: screen.stacked ? 8 : 16
                ExpressiveButton {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1.12
                    Layout.minimumWidth: 0
                    implicitHeight: screen.stacked ? 53 : 67
                    labelSize: screen.stacked ? 16 : 22
                    iconSize: screen.stacked ? 20 : 24
                    text: screen.pending ? "Resume Test" : "Start Test"
                    symbol: 14
                    filled: true
                    enabled: screen.pending || !!screen.plan.canStart
                    onClicked: screen.start()
                }
                ExpressiveButton {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.minimumWidth: 0
                    implicitHeight: screen.stacked ? 53 : 67
                    labelSize: screen.stacked ? 16 : 22
                    iconSize: screen.stacked ? 20 : 24
                    text: "Test Settings"
                    symbol: 15
                    onClicked: screen.settings()
                }
            }

            ExpressiveText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                visible: !screen.pending && !screen.plan.canStart
                role: "caption"
                text: screen.plan.count ? "This set needs both single-answer and multi-select questions."
                     : "No eligible questions in this source. Choose another source in Test Settings or import questions."
            }
        }
    }
}
