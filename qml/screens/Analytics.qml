import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: screen
    required property var controller
    required property var core
    required property bool dark
    required property int motion
    required property bool preview
    signal studyAction(string name)
    signal reviewRequested(string id)

    readonly property var overview: core.analytics(controller.history, preview)
    readonly property int trendLimit: [6, 12, 24][rangePicker.currentIndex] ?? 12
    readonly property var trendPoints: overview.rows.slice(0, trendLimit).reverse().map(row => ({
        title: row.title,
        percent: (row.attempt.gradable ?? row.attempt.total) > 0 ? row.percent : null,
        score: row.score
    }))
    readonly property var visibleAttempts: showAllAttempts ? overview.rows : overview.rows.slice(0, 3)
    readonly property int previewAccuracy: preview ? core.bankSample().stats[3] : 0
    readonly property bool compact: width < Mui.breakpoint.md
    readonly property bool stackedRows: width < Mui.breakpoint.sm
    property bool showAllAttempts: false
    property var selected: null

    onPreviewChanged: {
        selected = null
        showAllAttempts = false
    }
    onVisibleChanged: {
        if (!visible) {
            selected = null
            reviewMenu.close()
            overflowMenu.close()
        }
    }

    function openAttempt(record) {
        selected = record
        viewport.contentY = 0
    }

    component Panel: ExpressiveSurface {
        Layout.fillWidth: true
        radius: Theme.dashboardRadius
    }

    component StatTile: ExpressiveStat {
        property alias icon: tile.symbol
        id: tile

        valueSize: screen.compact ? 21 : 29
    }

    component SectionHeading: RowLayout {
        id: section
        required property int symbol
        required property string label
        Layout.fillWidth: true
        spacing: 9
        ExpressiveIcon { symbol: section.symbol; alignmentTarget: sectionTitleText; alignmentContext: "heading"; ink: Theme.dashboardAccent; Layout.alignment: Qt.AlignVCenter }
        ExpressiveText { id: sectionTitleText; Layout.fillWidth: true; text: section.label; role: "title"; font.weight: Font.DemiBold; elide: Text.ElideRight }
    }

    component ReviewMenu: SurfaceMenu {}

    component ReviewItem: SurfaceMenuItem { expressive: true }

    component ScoreBar: ExpressiveProgress {
        required property real fraction
        value: fraction
    }

    component AttemptRow: ItemDelegate {
        id: row
        required property var record
        required property int index
        width: ListView.view.width
        height: screen.stackedRows ? 94 : 62
        leftPadding: 10; rightPadding: 12; topPadding: 7; bottomPadding: 7
        hoverEnabled: true
        text: record.title
        Accessible.name: record.title + ", " + record.detail + ", " + record.score
        onClicked: screen.openAttempt(record)
        background: Rectangle {
            radius: row.down ? AppShape.small : AppShape.medium
            topLeftRadius: row.index === 0 ? AppShape.large : radius
            topRightRadius: topLeftRadius
            bottomLeftRadius: row.index === screen.visibleAttempts.length - 1 ? AppShape.large : radius
            bottomRightRadius: bottomLeftRadius
            color: row.down ? Theme.dashboardAccentContainer
                : row.hovered ? Theme.dashboardContainerHigh : Theme.dashboardContainerLow
            border.width: row.visualFocus ? 2 : 0
            border.color: Theme.dashboardAccent
            Behavior on color { ColorAnimation { duration: screen.motion } }
            Behavior on radius { NumberAnimation { duration: screen.motion; easing.type: Easing.OutCubic } }
        }
        contentItem: GridLayout {
            columns: screen.stackedRows ? 2 : 3
            columnSpacing: 10
            rowSpacing: 4
            ExpressiveIcon { symbol: 1; variant: "set"; Layout.rowSpan: screen.stackedRows ? 2 : 1 }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: 3
                ExpressiveText { Layout.fillWidth: true; text: row.record.title; role: "label"; elide: Text.ElideRight }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 7
                    ExpressiveText { Layout.fillWidth: true; text: row.record.detail; role: "caption"; elide: Text.ElideRight }
                    ExpressiveText {
                        visible: !!row.record.tag && !screen.stackedRows
                        text: row.record.tag
                        role: "caption"
                        font.pixelSize: 11
                        padding: 4
                        background: Rectangle { color: Theme.dashboardContainerHigh; radius: AppShape.small }
                    }
                }
            }
            ColumnLayout {
                Layout.fillWidth: screen.stackedRows
                Layout.preferredWidth: screen.stackedRows ? 1 : Math.min(260, row.width * 0.28)
                spacing: 5
                ExpressiveText {
                    Layout.fillWidth: true
                    text: row.record.score
                    role: "caption"
                    horizontalAlignment: screen.stackedRows ? Text.AlignLeft : Text.AlignRight
                    elide: Text.ElideRight
                }
                ScoreBar { Layout.fillWidth: true; fraction: row.record.fraction }
            }
        }
    }

    Flickable {
        id: viewport
        anchors.fill: parent
        anchors.topMargin: screen.compact ? 13 : 22
        anchors.bottomMargin: 11
        contentWidth: width
        contentHeight: content.height
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

        ColumnLayout {
            id: content
            width: Math.min(1474, viewport.width - (screen.compact ? 26 : Math.max(48, viewport.width * 0.11)))
            height: implicitHeight
            x: (viewport.width - width) / 2
            spacing: screen.compact ? 11 : 15

            ExpressiveHeading {
                symbol: 3

                title: "Analytics"
                titleSize: screen.compact ? 30 : 37
                description: "Track your performance and see where to improve."
            }

            GridLayout {
                visible: !screen.selected
                Layout.fillWidth: true
                columns: IconContext.metricColumns(width, 4, columnSpacing)
                columnSpacing: 11
                rowSpacing: 8
                StatTile { value: String(screen.overview.total); caption: "Completed attempts"; icon: 1 }
                StatTile { value: screen.overview.score; caption: "Latest score"; icon: 36 }
                StatTile { value: screen.overview.time; caption: "Latest time"; icon: 10 }
                StatTile {
                    value: screen.preview ? screen.previewAccuracy + "%"
                        : screen.controller.bankScore.percent === null ? "—" : screen.controller.bankScore.percent + "%"
                    caption: screen.preview ? "Bank accuracy"
                        : "Bank accuracy · " + screen.controller.bankScore.correct + " / " + screen.controller.bankScore.answered
                    icon: 3
                }
            }

            RowLayout {
                visible: !screen.selected
                Layout.fillWidth: true
                spacing: 8
                ExpressiveButton {
                    id: reviewTrigger
                    text: "Review"
                    symbol: 0
                    onClicked: reviewMenu.open()
                }
                ReviewMenu {
                    id: reviewMenu
                    anchorItem: reviewTrigger
                    ReviewItem {
                        text: "All wrong answers"
                        opensOverlay: true
                        enabled: screen.controller.allWrong.length > 0 || screen.controller.unavailableWrongCount > 0
                        onTriggered: screen.studyAction("mistakes")
                    }
                    ReviewItem {
                        text: "Review answers"
                        enabled: screen.controller.canReview(screen.controller.lastResult?.sessionId || "") && !screen.controller.active
                        onTriggered: screen.studyAction("review")
                    }
                    ReviewItem {
                        text: "Retry missed"
                        enabled: screen.controller.lastMissed.length > 0 && !screen.controller.active && !screen.controller.pendingAttempt
                        onTriggered: screen.studyAction("retry")
                    }
                    ReviewItem { text: "Flashcards"; opensOverlay: true; onTriggered: screen.studyAction("flashcards") }
                }
                ExpressiveButton {
                    text: "Answer History"
                    symbol: 5
                    filled: true
                    enabled: !screen.controller.analyticsWriting
                    onClicked: screen.studyAction("answer-history")
                }
                Item { Layout.fillWidth: true }
                ExpressiveButton {
                    id: overflowTrigger
                    text: "More analytics actions"
                    label: ""
                    symbol: 29
                    quiet: true
                    onClicked: overflowMenu.open()
                }
                ReviewMenu {
                    id: overflowMenu
                    anchorItem: overflowTrigger
                    ReviewItem { text: "Backup"; opensOverlay: true; enabled: !screen.controller.analyticsWriting; onTriggered: screen.studyAction("backup") }
                }
            }

            Panel {
                visible: !screen.selected
                implicitHeight: screen.compact ? 195 : 208
                bottomRightRadius: AppShape.large
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: screen.compact ? 12 : 17
                    spacing: 8
                    RowLayout {
                        Layout.fillWidth: true
                        SectionHeading { label: "Score trend"; symbol: 3 }
                        SurfaceSelect {
                            id: rangePicker
                            expressive: true
                            implicitHeight: 38
                            Layout.preferredWidth: screen.stackedRows ? 151 : 165
                            model: ["Last 6 attempts", "Last 12 attempts", "Last 24 attempts"]
                            currentIndex: 1
                            Accessible.name: "Score trend range"
                            background: ExpressiveSurface { role: "raised"; followOpacity: false; radius: AppShape.full(width, height) }
                            contentItem: ExpressiveText { text: rangePicker.displayText; role: "caption"; secondary: false; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight }
                        }
                    }
                    ScoreTrend {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        points: screen.trendPoints
                    }
                }
            }

            Panel {
                visible: !screen.selected
                implicitHeight: historyContent.implicitHeight + 26
                ColumnLayout {
                    id: historyContent
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 13
                    spacing: 9
                    RowLayout {
                        Layout.fillWidth: true
                        SectionHeading { label: "Attempt history"; symbol: 35 }
                        ExpressiveButton {
                            visible: screen.overview.rows.length > 3
                            text: screen.showAllAttempts ? "Show recent" : "View all"
                            symbol: screen.showAllAttempts ? 21 : 22
                            quiet: true
                            implicitHeight: 37
                            onClicked: {
                                screen.showAllAttempts = !screen.showAllAttempts
                                historyList.positionViewAtBeginning()
                            }
                        }
                    }
                    ExpressiveText {
                        visible: !screen.visibleAttempts.length
                        Layout.fillWidth: true
                        text: "Complete a simulation to see its results here."
                        role: "caption"
                        wrapMode: Text.WordWrap
                    }
                    ListView {
                        reuseItems: true
                        id: historyList
                        displaced: MotionReflow {}
                        visible: count > 0
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.min(screen.showAllAttempts ? 370 : 290,
                            count * (screen.stackedRows ? 94 : 62) + Math.max(0, count - 1) * spacing)
                        clip: true
                        spacing: 5
                        model: screen.visibleAttempts
                        Accessible.name: "Attempt history"
                        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                        delegate: AttemptRow { required property var modelData; record: modelData }
                    }
                }
            }

            Panel {
                visible: !!screen.selected
                implicitHeight: Math.max(360, detailContent.implicitHeight + 28)
                ColumnLayout {
                    id: detailContent
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 14
                    spacing: 11
                    RowLayout {
                        Layout.fillWidth: true
                        ExpressiveButton { text: "Back to analytics"; label: screen.stackedRows ? "Back" : text; symbol: 21; onClicked: screen.selected = null }
                        Item { Layout.fillWidth: true }
                        ExpressiveButton {
                            text: "Review answers"
                            visible: !screen.preview && screen.controller.canReview(screen.selected?.attempt?.sessionId || "")
                            enabled: visible && !screen.controller.active
                            symbol: 0
                            filled: true
                            onClicked: screen.reviewRequested(screen.selected.attempt.sessionId || "")
                        }
                    }
                    SectionHeading { label: "Attempt result"; symbol: 35 }
                    ExpressiveText { Layout.fillWidth: true; text: screen.selected?.title || ""; wrapMode: Text.Wrap }
                    ExpressiveText { text: screen.selected?.score || ""; role: "metric" }
                    ExpressiveText { Layout.fillWidth: true; text: screen.selected?.detail || ""; role: "caption"; wrapMode: Text.Wrap }
                    ExpressiveText { visible: text.length > 0; text: screen.selected?.tag || ""; role: "caption" }
                    ScoreBar { Layout.fillWidth: true; fraction: screen.selected?.fraction || 0 }
                    SectionHeading { label: "Domain performance"; symbol: 3 }
                    ExpressiveEmpty { visible: !sectionList.count; text: "No domain breakdown available for this attempt."; role: "caption" }
                    ListView {
                        reuseItems: true
                        id: sectionList
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.min(240, count * 32)
                        clip: true
                        model: screen.selected?.attempt.sections || []
                        ScrollBar.vertical: ScrollBar {}
                        delegate: RowLayout {
                            required property var modelData
                            width: sectionList.width
                            height: 32
                            ExpressiveText { Layout.fillWidth: true; text: modelData.name; elide: Text.ElideRight }
                            ScoreBar { Layout.preferredWidth: 100; fraction: modelData.total ? modelData.correct / modelData.total : 0 }
                            ExpressiveText { text: modelData.correct + " / " + modelData.total; role: "caption" }
                        }
                    }
                }
            }

            ExpressiveText {
                visible: !!screen.controller.analyticsStatus
                Layout.fillWidth: true
                text: screen.controller.analyticsStatus
                role: "caption"
                elide: Text.ElideRight
            }
        }
    }
}
