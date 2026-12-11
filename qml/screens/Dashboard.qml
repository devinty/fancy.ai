import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: dashboard

    required property var controller
    required property var core
    required property bool dark
    required property bool preview
    required property bool reducedMotion
    required property double nextTestTime
    required property string nextTestName
    required property bool nextTestDue

    signal navigate(int destination)
    signal scheduleTest
    signal startReview
    signal startTest
    signal practiceMode

    readonly property var stats: preview ? core.dashboardSample()
        : controller.dashboardSnapshot ? controller.dashboardSnapshot.stats
        : core.dashboardStats(controller.history, controller.bankMetadata,
            controller.masteredUids)
    readonly property color ink: Theme.dashboardInk
    readonly property color muted: Theme.dashboardMuted
    readonly property color lavender: Theme.dashboardAccent
    readonly property color track: Theme.dashboardContainerHighest
    readonly property int motion: reducedMotion ? 0 : Theme.duration
    readonly property int sideInset: width >= 1100 ? Math.max(32, width * 0.072) : 18
    readonly property bool shortWindow: height < 760
    readonly property bool stackedPanels: width < Mui.breakpoint.md

    component Body: ExpressiveText {}
    component Caption: ExpressiveText { role: "caption" }
    component Heading: ExpressiveText { role: "title" }
    component TonalCard: ExpressiveSurface {}
    component NestedTile: ExpressiveSurface {
        role: "nested"
        followOpacity: false
        radius: Theme.dashboardInnerRadius
    }

    component WelcomePlanet: Canvas {
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        Connections {
            target: Theme
            function onDashboardAccentChanged() { requestPaint() }
            function onDashboardAccentContainerChanged() { requestPaint() }
        }
        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            const unit = Math.min(width, height) / 72
            ctx.translate(width / 2, height / 2)
            ctx.scale(unit, unit)
            ctx.rotate(-0.46)
            ctx.strokeStyle = dashboard.lavender
            ctx.lineWidth = 3
            ctx.beginPath()
            ctx.ellipse(-30, -10, 60, 20)
            ctx.stroke()
            ctx.fillStyle = Theme.dashboardAccentContainer
            ctx.beginPath()
            ctx.arc(0, 0, 20, 0, 2 * Math.PI)
            ctx.fill()
            ctx.fillStyle = dashboard.lavender
            ctx.beginPath()
            ctx.arc(-6, -7, 3, 0, 2 * Math.PI)
            ctx.fill()
            ctx.scale(1, 1 / 3)
            ctx.lineWidth = 5
            ctx.beginPath()
            ctx.arc(0, 0, 30, 0, Math.PI)
            ctx.stroke()
        }
    }

    component IconTile: ExpressiveIcon {
        property color iconColor: dashboard.lavender
        property bool shaded: true
        ink: iconColor
        color: shaded ? Theme.dashboardAccentContainer : "transparent"
    }

    component PillButton: ExpressiveButton { motion: dashboard.motion }
    component OutlinedPillButton: PillButton {}

    component CardTitle: RowLayout {
        id: titleRow
        required property int symbol
        required property string title
        property string link: ""
        signal activated
        Layout.fillWidth: true
        spacing: 10
        ExpressiveIcon { symbol: titleRow.symbol; alignmentTarget: sectionTitleText; alignmentContext: "heading"; ink: dashboard.lavender; Layout.alignment: Qt.AlignVCenter }
        Heading { id: sectionTitleText; Layout.fillWidth: true; text: titleRow.title; font.pixelSize: 24; font.weight: Font.Bold; elide: Text.ElideRight }
        OutlinedPillButton {
            visible: !!titleRow.link
            text: titleRow.link
            label: titleRow.link + "  →"
            implicitHeight: 40
            onClicked: titleRow.activated()
        }
    }

    component Meter: ExpressiveProgress {
        required property real percent
        property alias fill: bar.ink
        id: bar
        to: 100
        value: percent
        track: dashboard.track
    }

    component StatCard: ExpressiveStat {
        property alias label: stat.caption
        id: stat

        valueSize: dashboard.shortWindow ? 28 : Theme.typeSize.metric
        iconColor: dashboard.lavender
    }

    component DonutGauge: ExpressiveRing {
        required property real percent
        value: percent + "%"
        track: dashboard.track
        segments: [
            {count: dashboard.stats.correct, color: dashboard.lavender},
            {count: dashboard.stats.wrong, color: Theme.dashboardIncorrect},
            {count: dashboard.stats.skipped, color: Theme.dashboardSkipped},
            {count: dashboard.stats.pending || 0, color: Theme.dashboardPending}
        ]
    }

    component LegendRow: RowLayout {
        id: legend
        required property string label
        required property int amount
        required property color swatch
        Layout.fillWidth: true
        spacing: 10
        Rectangle { implicitWidth: 15; implicitHeight: 15; radius: AppShape.extraSmall; color: legend.swatch }
        Body { Layout.fillWidth: true; text: legend.label; elide: Text.ElideRight }
        Body {
            text: legend.amount + " (" + Math.round(100 * legend.amount / Math.max(1, dashboard.stats.total)) + "%)"
            font.pixelSize: 13
        }
    }

    component RecentActivityRow: NestedTile {
        id: activity
        required property var entry
        property int symbol: 0
        readonly property int total: entry.gradable ?? entry.total
        readonly property int rate: Math.round(100 * entry.correct / Math.max(1, total))
        Layout.fillWidth: true
        implicitHeight: dashboard.shortWindow || dashboard.stackedPanels ? 51 : 64
        radius: AppShape.large

        RowLayout {
            anchors.fill: parent
            anchors.margins: 9
            spacing: 12
            IconTile { symbol: activity.symbol; variant: "set" }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: 3
                Body {
                    Layout.fillWidth: true
                    text: activity.entry.title + " – " + Qt.formatDate(new Date(activity.entry.date), "dddd, MMMM d, yyyy")
                    elide: Text.ElideRight
                    font.pixelSize: 15
                }
                Caption {
                    Layout.fillWidth: true
                    text: (activity.entry.wrong || 0) + " wrong · " + (activity.entry.blank || 0) + " unanswered"
                    elide: Text.ElideRight
                }
            }
            ColumnLayout {
                Layout.preferredWidth: Math.min(235, viewport.designWidth * 0.145)
                Layout.minimumWidth: 100
                spacing: 4
                Caption {
                    Layout.alignment: Qt.AlignRight
                    padding: 4
                    text: Number((activity.entry.points ?? activity.entry.correct).toFixed(2)) + " pts · "
                          + activity.entry.correct + " / " + activity.total
                    background: Rectangle { color: Theme.dashboardContainerHigh; radius: AppShape.medium }
                }
                Meter { Layout.fillWidth: true; percent: activity.rate }
            }
        }
    }

    component StudyProgressTile: NestedTile {
        id: tile
        required property var entry
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: dashboard.shortWindow || dashboard.stackedPanels ? 78 : 110
        radius: AppShape.medium
        HoverHandler { id: progressHover }
        ToolTip.visible: progressHover.hovered
        ToolTip.delay: 225
        ToolTip.text: entry.title + " · " + entry.percent + "% mastered"
        Accessible.name: ToolTip.text

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 7
            RowLayout {
                Layout.fillWidth: true
                spacing: 7
                Icon { destination: tile.entry.icon; variant: "status"; ink: dashboard.lavender }
                Caption { Layout.fillWidth: true; text: tile.entry.title.split(" › ").pop(); elide: Text.ElideRight }
            }
            Item { Layout.fillHeight: true }
            Heading { text: tile.entry.percent + "%"; role: "metric"; font.pixelSize: 24 }
            Meter { Layout.fillWidth: true; percent: tile.entry.percent; implicitHeight: 7 }
        }
    }

    component QuickActionTile: PillButton {
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: dashboard.shortWindow || dashboard.stackedPanels ? 43 : 53
    }

    component NextTestCard: TonalCard {
        implicitHeight: dashboard.shortWindow ? 68 : 90
        topRightRadius: AppShape.large

        RowLayout {
            anchors.fill: parent
            anchors.margins: 11
            spacing: 10
            IconTile { symbol: 34; shaded: false }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4
                RowLayout {
                    spacing: 5
                    Body { text: dashboard.nextTestDue ? "Test overdue" : "Next test"; font.bold: true }
                }
                Caption {
                    Layout.fillWidth: true
                    color: dashboard.muted
                    elide: Text.ElideRight
                    text: dashboard.nextTestTime > 0
                          ? dashboard.nextTestName + " · " + Qt.formatDateTime(new Date(dashboard.nextTestTime), "MMM d, HH:mm")
                          : "Not scheduled"
                }
            }
            OutlinedPillButton {
                text: dashboard.nextTestTime ? "Edit plan →" : "Plan now →"
                implicitHeight: 46
                filled: !dashboard.nextTestTime
                onClicked: dashboard.scheduleTest()
            }
        }
    }

    Flickable {
        id: viewport
        contentWidth: width
        contentHeight: content.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.topMargin: dashboard.shortWindow ? 8 : 39
        anchors.bottomMargin: 12
        clip: true
        readonly property real innerWidth: Math.max(0, width - 2 * dashboard.sideInset)
        readonly property real designWidth: Math.min(1474, innerWidth)

        ColumnLayout {
            id: content
            width: viewport.designWidth
            height: implicitHeight
            x: (viewport.width - width) / 2
            spacing: dashboard.shortWindow ? 12 : Theme.expressiveGap

            GridLayout {
                Layout.fillWidth: true
                columns: content.width < 690 ? 1 : 2
                rowSpacing: 10
                columnSpacing: 18
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12
                    WelcomePlanet { Layout.preferredWidth: dashboard.shortWindow ? 72 : 100; Layout.preferredHeight: dashboard.shortWindow ? 70 : 88 }
                    ExpressiveHeading {
                        title: "Welcome back!"
                        titleSize: content.width < 570 ? 29 : Theme.typeSize.display
                        description: "Ready to test your knowledge?"
                    }
                }
                NextTestCard {
                    Layout.fillWidth: content.width < 690
                    Layout.preferredWidth: Math.min(500, content.width * 0.43)
                }
            }

            TonalCard {
                Layout.fillWidth: true
                implicitHeight: dueRow.implicitHeight + 24

                RowLayout {
                    id: dueRow
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 16
                    ColumnLayout {
                        spacing: 4
                        Body { text: "Due today"; font.bold: true }
                        Body {
                            text: dashboard.controller.dueStudyCount === 1 ? qsTr("1 review item")
                                : qsTr("%1 review items").arg(dashboard.controller.dueStudyCount)
                        }
                    }
                    Item { Layout.fillWidth: true }
                    PillButton {
                        text: "Start review"
                        Layout.fillWidth: false
                        symbol: 26
                        filled: true
                        enabled: dashboard.controller.dueStudyCount > 0
                        onClicked: dashboard.startReview()
                    }
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: IconContext.metricColumns(width, 4, columnSpacing)
                rowSpacing: 9
                columnSpacing: 12
                StatCard { label: "Total Attempts"; value: String(dashboard.stats.totalAttempts); symbol: 35 }
                StatCard { label: "Latest Score"; value: dashboard.stats.latestScore; symbol: 36 }
                StatCard { label: "Latest Time"; value: dashboard.stats.latestTime; symbol: 10 }
                StatCard { label: "Best Score"; value: dashboard.stats.bestScore; symbol: 37 }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: dashboard.stackedPanels ? 1 : 2
                columnSpacing: 14
                rowSpacing: 12

                TonalCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: content.width * 0.41
                    implicitHeight: dashboard.stackedPanels ? 198 : dashboard.shortWindow ? 237 : 280
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 8
                        CardTitle { title: "Performance Overview"; symbol: 3 }
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: 16
                            DonutGauge { Layout.preferredWidth: content.width < 590 ? 128 : content.width < 1100 ? 164 : 225; Layout.fillHeight: true; percent: dashboard.stats.percent }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: dashboard.shortWindow ? 12 : 18
                                LegendRow { label: "Correct"; amount: dashboard.stats.correct; swatch: dashboard.lavender }
                                LegendRow { label: "Incorrect"; amount: dashboard.stats.wrong; swatch: Theme.dashboardIncorrect }
                                LegendRow { label: "Skipped"; amount: dashboard.stats.skipped; swatch: Theme.dashboardSkipped }
                                LegendRow { visible: amount > 0; label: "Pending"; amount: dashboard.stats.pending || 0; swatch: Theme.dashboardPending }
                            }
                        }
                    }
                }

                TonalCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: content.width * 0.59
                    implicitHeight: dashboard.stackedPanels ? 226 : dashboard.shortWindow ? 237 : 280
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 15
                        spacing: 6
                        CardTitle { title: "Recent Activity"; symbol: 1; link: "View all"; onActivated: dashboard.navigate(3) }
                        Caption { visible: !dashboard.stats.recent.length; text: "Your attempts will appear here." }
                        Repeater {
                            model: dashboard.stats.recent
                            RecentActivityRow {
                                required property var modelData
                                required property int index
                                entry: modelData
                                symbol: index === 0 ? 1 : 0
                            }
                        }
                        Item { Layout.fillHeight: true }
                    }
                }

                TonalCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: content.width * 0.41
                    implicitHeight: dashboard.stackedPanels ? 154 : dashboard.shortWindow ? 157 : 191
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 8
                        CardTitle { title: "Quick Actions"; symbol: 43 }
                        GridLayout {
                            Layout.fillWidth: true
                            columns: 2
                            rowSpacing: 7
                            columnSpacing: 8
                            QuickActionTile { text: "Start a Test"; symbol: 14; filled: true; onClicked: dashboard.startTest() }
                            QuickActionTile { text: viewport.designWidth < 1080 ? "Question Bank" : "View Question Bank"; symbol: 0; onClicked: dashboard.navigate(0) }
                            QuickActionTile { text: "Check Results"; symbol: 3; onClicked: dashboard.navigate(3) }
                            QuickActionTile { text: "Practice Mode"; symbol: 26; onClicked: dashboard.practiceMode() }
                        }
                    }
                }

                TonalCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: content.width * 0.59
                    implicitHeight: content.width < 650 ? 228 : dashboard.stackedPanels || dashboard.shortWindow ? 157 : 191
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 7
                        CardTitle { title: "Study Progress"; symbol: 38; link: "View detail"; onActivated: studyDetails.open() }
                        GridLayout {
                            columns: content.width < 650 ? 2 : 4
                            rowSpacing: 7
                            columnSpacing: 7
                            Layout.fillWidth: true
                            Repeater {
                                model: dashboard.stats.progress.slice(0, 4)
                                StudyProgressTile { required property var modelData; entry: modelData }
                            }
                        }
                        Caption { visible: !dashboard.stats.progress.length; text: "Add domains or modules to see progress here." }
                    }
                }
            }
        }
    }

    ExpressiveDialog {
        id: studyDetails
        title: "Study progress"
        anchors.centerIn: parent
        modal: true
        width: Math.min(dashboard.width - 36, 460)
        footer: ExpressiveActions {
            ExpressiveButton { text: "Close"; onClicked: studyDetails.close() }
        }
        body: ColumnLayout {
            spacing: 10
            Caption { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: "Percentage of questions mastered by domain and module." }
            ListView {
                id: topicsList
                visible: count > 0
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(280, count * 34)
                model: dashboard.stats.progress
                clip: true
                ScrollBar.vertical: ScrollBar {}
                delegate: RowLayout {
                    required property var modelData
                    width: topicsList.width - 8
                    height: 34
                    Body { Layout.fillWidth: true; text: modelData.title; elide: Text.ElideRight }
                    Meter { Layout.preferredWidth: 80; percent: modelData.percent }
                    Caption { text: modelData.percent + "%" }
                }
            }
            Caption { visible: !topicsList.count; text: "No module progress yet." }
            OutlinedPillButton { text: "Open Analytics"; symbol: 3; onClicked: { studyDetails.close(); dashboard.navigate(3) } }
        }
    }


}
