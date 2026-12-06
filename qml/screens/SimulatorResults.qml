import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Practice.js" as Practice

ScrollView {
    id: screen
    required property var controller
    signal reviewRequested(int index)
    signal retakeRequested()
    signal retryRequested(var items)
    signal newTestRequested()
    signal analyticsRequested()
    signal exportRequested()

    property string filter: "wrong"
    property bool sectionsExpanded: false
    readonly property var result: controller.displayedResult
    readonly property int scoreTotal: result?.gradable ?? result?.total ?? 0
    readonly property var sections: result?.sections ?? []
    readonly property bool compact: availableWidth < Mui.breakpoint.md
    readonly property var groups: [
        { key: "correct", name: "Correct", count: result?.correct ?? 0, color: Theme.dashboardCorrect },
        { key: "wrong", name: "Incorrect", count: result?.wrong ?? 0, color: Theme.dashboardIncorrect },
        { key: "blank", name: "Skipped", count: result?.blank ?? 0, color: Theme.mix(Theme.dashboardSkipped, Theme.dashboardContainerHighest, 0.45) }
    ].concat(result?.pending ? [
        { key: "pending", name: "Pending", count: result.pending, color: Theme.dashboardPending }
    ] : [])
    readonly property var evaluated: controller.questions.map((question, index) => ({
        question, index,
        state: Practice.result(question, controller.answers[index] || [],
                               controller.displayedReview?.grades?.[index], controller.answerChecks[index])
    }))
    readonly property var shown: evaluated.filter(row => row.state === filter)
    readonly property var missed: evaluated.filter(row => row.state === "wrong"
        || (row.state === "blank" && row.question.type !== "descriptive")).map(row => row.question)

    contentWidth: availableWidth
    contentHeight: page.implicitHeight + 2 * Theme.expressiveGap
    clip: true
    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
    onVisibleChanged: {
        if (visible)
            contentItem.contentY = 0
        else
            overflow.close()
    }
    onFilterChanged: questionList.positionViewAtBeginning()

    component Panel: ExpressiveSurface {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
    }

    ColumnLayout {
        id: page
        width: Math.max(0, Math.min(screen.availableWidth - 2 * Theme.expressiveGap, 1284))
        x: (screen.availableWidth - width) / 2
        y: Theme.expressiveGap
        spacing: Theme.spaceMedium

        ExpressiveHeading {
            title: "Test Completed"
            symbol: 36

            titleSize: screen.compact ? Theme.typeSize.headline : Theme.typeSize.display
            description: [
                screen.result?.title || screen.controller.examTitle,
                (screen.result?.total ?? screen.controller.questions.length) + " questions",
                screen.sections.length ? screen.sections.length + (screen.sections.length === 1 ? " section" : " sections") : "",
                screen.result?.seconds !== undefined ? screen.controller.formatClock(screen.result.seconds, false) + " elapsed" : ""
            ].filter(value => !!value).join("  ·  ")
        }

        GridLayout {
            Layout.fillWidth: true
            columns: screen.compact || !screen.sections.length ? 1 : 2
            columnSpacing: Theme.expressiveGap
            rowSpacing: Theme.spaceMedium

            Panel {
                Layout.preferredWidth: 1.16
                Layout.fillHeight: true
                implicitHeight: scoreBody.implicitHeight + 2 * Theme.expressiveGap
                bottomRightRadius: Theme.dashboardInnerRadius
                RowLayout {
                    id: scoreBody
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins: Theme.expressiveGap
                    spacing: screen.compact ? Theme.spaceSmall : Theme.expressiveGap
                    ExpressiveRing {
                        Layout.preferredWidth: Math.min(screen.compact ? 148 : 220, scoreBody.width * 0.43)
                        Layout.preferredHeight: Layout.preferredWidth
                        value: screen.scoreTotal ? Math.round(100 * screen.result.correct / screen.scoreTotal) + "%" : "—"
                        caption: screen.scoreTotal ? "Score" : screen.result?.pending ? "Pending" : "Ungraded"
                        segments: screen.groups
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        spacing: Theme.spaceSmall
                        ExpressiveText {
                            Layout.fillWidth: true
                            role: "metric"
                            font.pixelSize: screen.compact ? Theme.typeSize.title : Theme.typeSize.metric
                            text: screen.scoreTotal ? screen.result.correct + " / " + screen.scoreTotal : screen.result?.pending ? "Awaiting review" : "No answers to grade"
                            wrapMode: Text.Wrap
                        }
                        ExpressiveText {
                            Layout.fillWidth: true
                            role: "caption"
                            visible: screen.result?.points !== undefined
                            text: visible ? Number(screen.result.points).toLocaleString(Qt.locale(), 'f', 2)
                                + " / " + Number(screen.result.maxPoints ?? 0).toLocaleString(Qt.locale(), 'f', 2) + " points"
                                + (screen.result.penalty > 0 ? " · " + screen.result.penalty + " deducted" : "") : ""
                            wrapMode: Text.Wrap
                        }
                        Repeater {
                            model: screen.groups
                            RowLayout {
                                required property var modelData
                                Layout.fillWidth: true
                                Rectangle {
                                    Layout.preferredWidth: Theme.spaceMedium
                                    Layout.preferredHeight: width
                                    radius: AppShape.extraSmall
                                    color: parent.modelData.color
                                }
                                ExpressiveText { Layout.fillWidth: true; text: parent.modelData.name }
                                ExpressiveText { text: parent.modelData.count; role: "label" }
                            }
                        }
                    }
                }
            }

            Panel {
                visible: !!screen.sections.length
                Layout.preferredWidth: 1
                Layout.fillHeight: true
                implicitHeight: sectionBody.implicitHeight + 2 * Theme.expressiveGap
                topLeftRadius: Theme.dashboardInnerRadius
                ColumnLayout {
                    id: sectionBody
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Theme.expressiveGap
                    spacing: Theme.spaceSmall
                    ExpressiveHeading {
                        visible: !screen.compact
                        title: "Performance by section"
                        titleRole: "title"
                        titleSize: Theme.typeSize.title
                        symbol: 3

                    }
                    ExpressiveButton {
                        visible: screen.compact
                        Layout.fillWidth: true
                        text: "Performance by section"
                        symbol: 3
                        leftAligned: true
                        quiet: true
                        checkable: true
                        checked: screen.sectionsExpanded
                        onToggled: screen.sectionsExpanded = checked
                    }
                    ListView {
                    reuseItems: true
                        visible: !screen.compact || screen.sectionsExpanded
                        id: sectionList
                        displaced: MotionReflow {}
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.min(screen.compact ? 104 : 188, count * 34)
                        clip: true
                        model: screen.sections
                        ScrollBar.vertical: ScrollBar {}
                        delegate: RowLayout {
                            required property var modelData
                            readonly property real fraction: modelData.total ? modelData.correct / modelData.total : 0
                            width: sectionList.width - Theme.spaceSmall
                            height: 34
                            ExpressiveText {
                                Layout.preferredWidth: parent.width * 0.40
                                text: parent.modelData.name
                                elide: Text.ElideRight
                            }
                            ExpressiveProgress { Layout.fillWidth: true; value: parent.fraction }
                            ExpressiveText {
                                Layout.preferredWidth: 41
                                horizontalAlignment: Text.AlignRight
                                text: Math.round(parent.fraction * 100) + "%"
                                role: "caption"
                            }
                        }
                    }
                }
            }
        }

        Panel {
            implicitHeight: reviewBar.implicitHeight + 2 * Theme.spaceMedium
            radius: Theme.dashboardInnerRadius
            GridLayout {
                id: reviewBar
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: Theme.spaceMedium
                columns: width < 350 ? 1 : 2
                ExpressiveHeading {
                    title: "Review questions"
                    titleRole: "title"
                    titleSize: screen.compact ? Theme.typeSize.label : Theme.typeSize.title
                    description: screen.compact ? "" : "Revisit your answers and read the explanations."
                    symbol: 0

                }
                ExpressiveButton {
                    Layout.alignment: Qt.AlignRight
                    text: "Review Answers"
                    symbol: 0
                    filled: true
                    enabled: screen.evaluated.length > 0
                    onClicked: screen.reviewRequested(-1)
                }
            }
        }

        Panel {
            implicitHeight: breakdown.implicitHeight + 2 * Theme.spaceMedium
            radius: Theme.dashboardInnerRadius
            ColumnLayout {
                id: breakdown
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theme.spaceMedium
                spacing: Theme.spaceSmall
                ExpressiveText { text: "Answer breakdown"; role: "title" }
                ExpressiveSegments {
                    Layout.fillWidth: true
                    options: screen.groups.map(group => ({label: group.name + " (" + group.count + ")"}))
                    currentIndex: screen.groups.findIndex(group => group.key === screen.filter)
                    onActivated: index => screen.filter = screen.groups[index].key
                }
                ExpressiveEmpty {
                    visible: !screen.shown.length
                    Layout.fillWidth: true
                    text: "No questions in this group."
                }
                ListView {
                    reuseItems: true
                    id: questionList
                    displaced: MotionReflow {}
                    visible: count > 0
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(174, contentHeight)
                    clip: true
                    spacing: Theme.spaceExtraSmall
                    model: screen.shown
                    ScrollBar.vertical: ScrollBar {}
                    delegate: ItemDelegate {
                        id: questionRow
                        required property var modelData
                        width: questionList.width - Theme.spaceSmall
                        text: (modelData.index + 1) + ". " + modelData.question.prompt
                        hoverEnabled: true
                        leftPadding: Theme.spaceMedium
                        rightPadding: Theme.spaceMedium
                        verticalPadding: Theme.spaceSmall
                        contentItem: RowLayout {
                            ExpressiveText {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                id: questionLabel
                                text: questionRow.text
                                wrapMode: Text.Wrap
                                maximumLineCount: 3
                                elide: Text.ElideRight
                            }
                            Icon { destination: 22; ink: Theme.dashboardAccent; variant: "action"; alignmentTarget: questionLabel; alignmentContext: "list label" }
                        }
                        background: ExpressiveSurface {
                            radius: Theme.fieldRadius
                            role: questionRow.down ? "highest" : questionRow.hovered ? "raised" : "nested"
                            border.width: questionRow.visualFocus ? 2 : 0
                            border.color: Theme.dashboardAccent
                        }
                        onClicked: screen.reviewRequested(modelData.index)
                    }
                }
            }
        }

        Flow {
            Layout.fillWidth: true
            spacing: Theme.spaceSmall
            ExpressiveButton {
                text: "Retake Test"; symbol: 6
                enabled: screen.evaluated.length > 0
                onClicked: screen.retakeRequested()
            }
            ExpressiveButton {
                text: "Retry Missed"; symbol: 6
                enabled: screen.missed.length > 0
                onClicked: screen.retryRequested(screen.missed)
            }
            ExpressiveButton { text: "New Test"; symbol: 14; onClicked: screen.newTestRequested() }
            ExpressiveButton { text: "View Analytics"; symbol: 3; onClicked: screen.analyticsRequested() }
            ExpressiveButton {
                id: more
                text: "More result actions"; label: ""; symbol: 29
                onClicked: overflow.open()
            }
        }
    }

    SurfaceMenu {
        id: overflow
        anchorItem: more
        SurfaceMenuItem {
            text: "Export Incorrect Answers as JSON"
            opensOverlay: true
            enabled: screen.controller.displayedWrong.length > 0
            onTriggered: screen.exportRequested()
        }
    }
}
