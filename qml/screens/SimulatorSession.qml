import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Practice.js" as Practice

Item {
    id: session
    required property var controller
    readonly property var app: controller
    signal submitRequested
    signal notesRequested(var question)

    readonly property bool narrow: width < Mui.breakpoint.md
    readonly property color ink: Theme.dashboardInk
    readonly property color accent: Theme.dashboardAccent
    readonly property color pendingInk: Theme.dashboardPending

    function resetQuestionScroll() {
        readerScroll.contentY = 0
        if (questionGrid.count > app.current && mapPanel.visible)
            questionGrid.positionViewAtIndex(app.current, GridView.Contain)
    }

    function toggleMap() {
        if (narrow)
            mapPopup.open()
        else
            app.showQuestionMap = !app.showQuestionMap
    }

    onNarrowChanged: if (!narrow && mapPopup.visible) mapPopup.close()

    Popup {
        id: mapPopup
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Math.min(session.width - 28, 410)
        height: Math.min(session.height - 20, 575)
        modal: true
        focus: true
        padding: 0
        background: null
        contentItem: Item { id: compactMapHost }
        onClosed: if (mapButton.visible) mapButton.forceActiveFocus(Qt.PopupFocusReason)
    }

    component SessionButton: ExpressiveButton {
        motion: 0
        implicitHeight: 44
    }

    component ExamText: ExpressiveText { wrapMode: Text.Wrap }

    ColumnLayout {
        id: examLayout
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.topMargin: session.narrow ? 8 : 15
        anchors.bottomMargin: 12
        width: Math.min(1474, session.width - (session.narrow ? 20 : 48))
        spacing: session.narrow ? 8 : 12

            RowLayout {
                Layout.fillWidth: true
                spacing: 13
                ExpressiveIcon { symbol: 14 }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    ExpressiveText { text: "Simulator"; role: "headline"; font.pixelSize: session.narrow ? 24 : 33 }
                    ExpressiveText {
                        Layout.fillWidth: true
                        role: "caption"
                        text: app.finished ? "Review your submitted answers."
                            : app.untimed ? "Work through your questions at your own pace."
                            : "Take a timed practice test from your sets."
                        elide: Text.ElideRight
                    }
                }
            }

            ExpressiveSurface {
                Layout.fillWidth: true
                implicitHeight: sessionBar.implicitHeight + 22
                radius: AppShape.container
                bottomRightRadius: AppShape.large
                GridLayout {
                    id: sessionBar
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 11
                    columns: width < 650 && app.active ? 1 : 2
                    rowSpacing: 9
                    columnSpacing: 12

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        spacing: 9
                        ExpressiveIcon { symbol: 1; variant: "set" }
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            spacing: 4
                            ExpressiveText {
                                Layout.fillWidth: true
                                role: "title"
                                text: app.finished ? app.score + " / " + (app.displayedResult?.gradable ?? app.questions.length) + " correct" : app.examTitle
                                wrapMode: Text.Wrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                            }
                            ExpressiveText {
                                Layout.fillWidth: true
                                role: "caption"
                                text: app.finished && app.displayedResult
                                    ? app.displayedResult.wrong + " incorrect · " + app.displayedResult.blank + " unanswered"
                                      + (app.displayedResult.pending ? " · " + app.displayedResult.pending + " pending review" : "")
                                      + (app.displayedResult.points !== undefined ? " · " + Number(app.displayedResult.points.toFixed(2)) + " points" : "")
                                    : app.questions.length + " questions · " + app.sections + (app.sections === 1 ? " domain" : " domains")
                                      + (app.untimed ? " · Untimed" : " · Timed · " + Math.round(app.duration / 60) + " min")
                                elide: Text.ElideRight
                            }
                            ExpressiveText {
                                Layout.fillWidth: true
                                visible: app.active
                                role: "caption"
                                text: "Incorrect penalty: " + app.currentPenalty
                                    + (app.currentTimedSection?.limit ? " · Domain remaining: " + app.formatClock(app.sectionSeconds, false) : "")
                                wrapMode: Text.Wrap
                            }

                        }
                    }

                    RowLayout {
                        visible: app.active
                        Layout.alignment: Qt.AlignRight
                        spacing: 8
                        ExpressiveSurface {
                            role: "raised"
                            followOpacity: false
                            radius: AppShape.full(width, height)
                            implicitWidth: clockRow.implicitWidth + 23
                            implicitHeight: 45
                            color: !app.untimed && app.remaining <= 60 ? app.dangerSurface : tone
                            RowLayout {
                                id: clockRow
                                anchors.centerIn: parent
                                spacing: 7
                                Icon { destination: 10; variant: "status"; ink: Theme.dashboardAccent; alignmentTarget: clockLabel; alignmentContext: "timer label"; Layout.alignment: Qt.AlignVCenter }
                                ExpressiveText {
                                    id: clockLabel
                                    role: "title"
                                    color: !app.untimed && app.remaining <= 60 ? app.danger : session.ink
                                    text: app.untimed ? app.elapsedText : app.timeText
                                    Accessible.name: (app.untimed ? "Elapsed " : "Time remaining ") + text
                                }
                            }
                        }
                        SessionButton {
                            text: "Pause test"
                            implicitWidth: 47
                            label: ""
                            symbol: 50
                            filled: true
                            onClicked: app.pauseAttempt()
                        }
                        SessionButton {
                            text: "Submit"
                            filled: true
                            implicitWidth: 105
                            onClicked: session.submitRequested()
                        }
                    }
                }
            }

            GridLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                id: studyGrid
                columns: mapPanel.visible && !session.narrow ? 2 : 1
                columnSpacing: 10
                rowSpacing: 10

                ExpressiveSurface {
                    id: reader
                    Layout.row: 0
                    Layout.column: 0
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1
                    Layout.minimumHeight: 0
                    radius: AppShape.container

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: session.narrow ? 13 : 23
                        spacing: 11
                        RowLayout {
                            Layout.fillWidth: true
                            ExpressiveText {
                                Layout.fillWidth: true
                                role: "label"
                                text: [app.question.section || "Unassigned domain", app.question.topic].filter(Boolean).join(" › ")
                                color: session.accent
                                wrapMode: Text.Wrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                            }
                            ExpressiveText { role: "caption"; text: "Question " + (app.current + 1) + " / " + app.questions.length }
                        }

                        Flickable {
                            id: readerScroll
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.minimumHeight: 48
                            contentWidth: width
                            contentHeight: questionContent.implicitHeight
                            boundsBehavior: Flickable.StopAtBounds
                            clip: true
                            layer.enabled: GraphicsInfo.api === GraphicsInfo.Software
                            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                            Rectangle {
                                parent: readerScroll
                                anchors.fill: parent
                                visible: readerScroll.layer.enabled
                                z: -1
                                color: reader.tone
                            }

                            ColumnLayout {
                                id: questionContent
                                width: Math.max(0, readerScroll.width - 10)
                                spacing: 9
                                ExamText {
                                    visible: !!text
                                    Layout.fillWidth: true
                                    text: app.question.scenario || ""
                                    color: Theme.dashboardMuted
                                    lineHeightRatio: 1.20
                                }
                                ExamText {
                                    Layout.fillWidth: true
                                    text: app.question.prompt
                                    role: "title"
                                    font.pixelSize: session.narrow ? 18 : 21
                                    lineHeightRatio: 1.18
                                }
                                ExpressiveText {
                                    visible: app.active && !app.answerChecked && app.question.correct.length > 1 && app.question.choices.length > 0
                                    role: "caption"
                                    text: "Select all that apply · " + app.selection.length + " selected"
                                }

                                ExpressiveField {
                                    Layout.fillWidth: true
                                    visible: app.active && !app.question.choices.length && app.question.type !== "descriptive"
                                    text: visible ? app.selection[0] || "" : ""
                                    readOnly: app.answerChecked
                                    placeholderText: app.question.type === "numerical" ? "Enter a number" : "Enter your answer"
                                    color: session.ink
                                    font.family: Theme.dashboardFont
                                    font.pixelSize: 16
                                    padding: 12
                                    background: Rectangle {
                                        color: Theme.dashboardContainerLow
                                        radius: Theme.dashboardInnerRadius
                                        border.width: parent.activeFocus ? 2 : 0
                                        border.color: session.accent
                                    }
                                    onTextEdited: app.writeResponse(text)
                                }
                                ScrollView {
                                    id: essayInput
                                    visible: app.active && app.question.type === "descriptive"
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 145
                                    contentWidth: availableWidth
                                    clip: true
                                    ExpressiveEditor {
                                        text: essayInput.visible ? app.selection[0] || "" : ""
                                        readOnly: app.answerChecked
                                        placeholderText: "Enter your response"
                                        Accessible.name: "Descriptive answer"
                                        color: session.ink
                                        font.family: Theme.dashboardFont
                                        font.pixelSize: 16
                                        padding: 12
                                        wrapMode: TextEdit.Wrap
                                        background: Rectangle {
                                            color: Theme.dashboardContainerLow
                                            radius: Theme.dashboardInnerRadius
                                            border.width: parent.activeFocus ? 2 : 0
                                            border.color: session.accent
                                        }
                                        onTextChanged: if (essayInput.visible && activeFocus && text !== (app.selection[0] || ""))
                                            app.writeResponse(text)
                                    }
                                }
                                Repeater {
                                    model: app.question.choices
                                    delegate: ItemDelegate {
                                        id: choice
                                        required property int index
                                        required property string modelData
                                        readonly property bool selected: app.selection.includes(index)
                                        readonly property bool multiple: app.question.correct.length > 1
                                        readonly property bool correct: app.revealCurrentAnswer && app.question.correct.includes(index)
                                        readonly property bool wrong: app.revealCurrentAnswer && selected && !correct && app.question.correct.length > 0
                                        readonly property color stateInk: correct ? Theme.dashboardCorrect : wrong ? Theme.dashboardIncorrect
                                            : selected ? session.accent : Theme.dashboardMuted
                                        Layout.fillWidth: true
                                        implicitHeight: Math.max(48, implicitContentHeight + 18)
                                        leftPadding: 15; rightPadding: 15; topPadding: 9; bottomPadding: 9
                                        enabled: app.active && !app.answerChecked
                                        hoverEnabled: enabled
                                        text: (index < 26 ? String.fromCharCode(65 + index) : String(index + 1)) + ". " + modelData
                                        Accessible.name: text
                                        Accessible.description: correct ? "Correct answer" : wrong ? "Incorrect selection" : ""
                                        Accessible.role: multiple ? Accessible.CheckBox : Accessible.RadioButton
                                        Accessible.checkable: true
                                        Accessible.checked: selected
                                        onClicked: app.selectAnswer(index)

                                        background: Rectangle {
                                            radius: choice.down ? AppShape.medium : AppShape.extraLarge
                                            color: choice.correct || choice.wrong
                                                ? Theme.mix(Theme.dashboardContainerLow, choice.stateInk, 0.17)
                                                : choice.selected ? Theme.dashboardAccentContainer
                                                : choice.hovered ? Theme.dashboardContainerHigh : Theme.dashboardContainerLow
                                            Behavior on color { ColorAnimation { duration: Motion.quick } }
                                            Behavior on radius { enabled: Motion.spatial; MotionSpring {} }
                                            border.width: choice.visualFocus ? 2 : 0
                                            border.color: choice.stateInk
                                        }
                                        contentItem: RowLayout {
                                            spacing: 11
                                            ExpressiveChoiceIndicator {
                                                checked: choice.selected || choice.correct
                                                multiple: choice.multiple
                                                ink: choice.stateInk
                                            }
                                            ExpressiveText {
                                                text: (choice.index < 26 ? String.fromCharCode(65 + choice.index) : String(choice.index + 1)) + "."
                                                color: choice.stateInk
                                                role: "label"
                                            }
                                            ExamText { Layout.fillWidth: true; Layout.minimumWidth: 0; text: choice.modelData; font.pixelSize: session.narrow ? 15 : 16 }
                                            Icon {
                                                visible: choice.correct || choice.wrong
                                                variant: "status"
                                                Layout.alignment: Qt.AlignVCenter
                                                destination: choice.correct ? 16 : 58
                                                ink: choice.stateInk
                                            }
                                        }
                                    }
                                }

                                ExamText {
                                    Layout.fillWidth: true
                                    visible: app.showHint && app.active && !app.answerChecked && !!app.question.hint
                                    text: app.question.hint || ""
                                    padding: 10
                                    background: Rectangle { radius: AppShape.medium; color: Theme.dashboardContainerHigh }
                                }

                                ExamText {
                                    visible: app.revealCurrentAnswer
                                    Layout.fillWidth: true
                                    text: (app.answerChecked ? (app.selection.length
                                        ? {correct: "Checked · Correct", wrong: "Checked · Incorrect", pending: "Checked · Pending review"}[
                                            Practice.result(app.question, app.selection, app.displayedReview?.grades?.[app.current], true)] + "\n"
                                        : "Checked before answering · Counted as incorrect\n") : "")
                                        + (app.selection.length ? "Your answer: " + Practice.answerText(app.question, app.selection) : "Unanswered")
                                        + (app.question.type === "descriptive" ? (app.selection.length
                                            ? "\n" + ({correct: "Marked correct", wrong: "Marked incorrect", pending: "Pending review"})[
                                                Practice.result(app.question, app.selection, app.displayedReview?.grades?.[app.current])]
                                            : "") + (app.question.rubric ? " · Reference: " + app.question.rubric : "")
                                            : "\nCorrect: " + Practice.answerText(app.question, app.question.correct))
                                        + (app.question.explanation ? "\n\n" + app.question.explanation : "")
                                }

                                Flow {
                                    Layout.fillWidth: true
                                    visible: app.finished && app.question.type === "descriptive" && app.selection.length > 0 && !!app.reviewSessionId
                                    spacing: 6
                                    SessionButton {
                                        text: "Mark correct"
                                        enabled: app.displayedReview?.grades?.[app.current] !== "correct"
                                        onClicked: app.gradeResponse("correct")
                                    }
                                    SessionButton {
                                        text: "Mark incorrect"
                                        enabled: app.displayedReview?.grades?.[app.current] !== "wrong"
                                        onClicked: app.gradeResponse("wrong")
                                    }
                                }
                            }
                        }

                        Flow {
                            Layout.fillWidth: true
                            spacing: 5
                            SessionButton { id: mapButton; text: !session.narrow && app.showQuestionMap ? "Hide map" : "Question map"; symbol: 4; onClicked: session.toggleMap() }
                            SessionButton { visible: app.canCheckAnswer; text: "Check answer"; symbol: 16; onClicked: app.checkCurrentAnswer() }
                            SessionButton {
                                visible: app.active
                                text: app.flags[app.current] ? "Unflag" : "Flag"
                                symbol: 20
                                filled: !!app.flags[app.current]
                                onClicked: app.toggleFlag()
                            }
                            SessionButton { visible: app.active && !app.answerChecked && !!app.question.hint; text: app.showHint ? "Hide hint" : "Hint"; onClicked: app.showHint = !app.showHint }
                            SessionButton { visible: app.active && !app.answerChecked && app.selection.length > 0; text: "Clear answer"; onClicked: app.selectAnswer(-1) }
                            SessionButton { visible: app.finished; text: "Score summary"; onClicked: app.showScoreSummary = true }
                            SessionButton { visible: app.finished; text: "Notes and flashcard"; symbol: 13; onClicked: session.notesRequested(app.question) }
                            SessionButton {
                                id: questionActions
                                visible: app.finished || (app.active && !!app.question.uid)
                                text: "More question actions"
                                label: ""
                                symbol: 29
                                onClicked: questionMenu.open()
                            }
                            SurfaceMenu {
                                id: questionMenu
                                anchorItem: questionActions
                                SurfaceMenuItem {
                                    visible: app.active && !!app.question.uid
                                    symbol: 49
                                    text: app.annotations[app.question.uid]?.suspectedDuplicate
                                        ? "Remove duplicate mark" : "Mark suspected duplicate"
                                    onTriggered: app.toggleBankAnnotation(app.question.uid, "suspectedDuplicate")
                                }
                                SurfaceMenuItem { visible: app.finished; text: "View analytics"; symbol: 3; onTriggered: app.mode = 3 }
                                SurfaceMenuItem { visible: app.finished; text: "Back to sets"; symbol: 1; onTriggered: app.mode = 1 }
                                SurfaceMenuItem { visible: app.finished; text: "Exit review"; onTriggered: app.returnToSimulatorStart() }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            SessionButton {
                                symbol: 21
                                text: "Previous"
                                enabled: app.canVisitQuestion(app.current - 1)
                                onClicked: app.visitQuestion(app.current - 1)
                            }
                            Item { Layout.fillWidth: true }
                            SessionButton {
                                filled: true
                                symbol: app.current === app.questions.length - 1 && !app.finished ? 16 : 22
                                text: app.current === app.questions.length - 1 && !app.finished ? "Finish"
                                    : app.currentTimedSection && !app.canVisitQuestion(app.current + 1) ? "Next domain" : "Next"
                                enabled: !app.finished || app.current < app.questions.length - 1
                                onClicked: {
                                    if (app.canVisitQuestion(app.current + 1))
                                        app.visitQuestion(app.current + 1)
                                    else if (app.current < app.questions.length - 1) {
                                        if (app.acceptsExamInput())
                                            app.advanceSection()
                                    } else
                                        session.submitRequested()
                                }
                            }
                        }
                    }
                }

                ExpressiveSurface {
                    id: mapPanel
                    parent: session.narrow ? compactMapHost : studyGrid
                    visible: session.narrow ? mapPopup.visible : app.showQuestionMap
                    states: State {
                        when: session.narrow
                        AnchorChanges { target: mapPanel; anchors.left: compactMapHost.left; anchors.right: compactMapHost.right
                                        anchors.top: compactMapHost.top; anchors.bottom: compactMapHost.bottom }
                    }
                    Layout.row: 0
                    Layout.column: 1
                    Layout.fillHeight: true
                    Layout.preferredWidth: Math.min(325, session.width * 0.27)
                    Layout.minimumWidth: 235
                    radius: AppShape.container
                    bottomLeftRadius: AppShape.large
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 17
                        spacing: 11
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 7
                            ExpressiveIcon { symbol: 3 }
                            ExpressiveText { Layout.fillWidth: true; text: app.finished ? "Answer review" : "Test progress"; role: "title"; wrapMode: Text.Wrap }
                            SessionButton { visible: session.narrow; text: "Close"; onClicked: mapPopup.close() }
                        }
                        ExpressiveText { text: app.answered + " of " + app.questions.length + " answered"; role: "body" }
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 8
                            radius: AppShape.extraSmall
                            color: Theme.dashboardContainerHighest
                            Rectangle {
                                width: parent.width * app.answered / Math.max(1, app.questions.length)
                                Behavior on width { enabled: Motion.spatial; MotionSpring {} }
                                height: parent.height
                                radius: parent.radius
                                color: session.accent
                            }
                        }
                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.minimumHeight: 45
                            GridView {
                            id: questionGrid
                            width: parent.width
                            height: Math.min(Math.max(cellHeight, Math.floor(parent.height / cellHeight) * cellHeight),
                                             Math.max(cellHeight, Math.ceil(count / columns) * cellHeight))
                            readonly property int columns: width >= 245 ? 5 : 4
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds
                            cellWidth: Math.floor((width - 8) / columns)
                            cellHeight: 45
                            model: app.questions.length
                            ScrollBar.vertical: ScrollBar { policy: questionGrid.contentHeight > questionGrid.height ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff }
                            onVisibleChanged: if (visible) Qt.callLater(() => positionViewAtIndex(app.current, GridView.Contain))
                            delegate: SessionButton {
                                id: jump
                                required property int index
                                readonly property bool currentQuestion: app.current === index
                                readonly property bool answeredQuestion: !!(app.answerChecks[index] || (app.answers[index] || []).length)
                                width: questionGrid.cellWidth - 5
                                height: questionGrid.cellHeight - 5
                                topPadding: 2; bottomPadding: 2; leftPadding: 3; rightPadding: 3
                                text: String(index + 1)
                                filled: currentQuestion
                                Accessible.name: "Question " + text + (answeredQuestion ? ", answered" : ", unanswered")
                                    + (app.answerChecks[index] ? ", answer checked" : "")
                                    + (app.flags[index] ? ", flagged" : "")
                                Accessible.selected: currentQuestion
                                enabled: app.canVisitQuestion(index)
                                onClicked: {
                                    app.visitQuestion(index)
                                    if (session.narrow)
                                        mapPopup.close()
                                }
                                background: Rectangle {
                                    radius: jump.down ? AppShape.small : AppShape.medium
                                    color: jump.currentQuestion ? session.accent
                                        : jump.answeredQuestion ? Theme.dashboardAccentContainer
                                        : jump.hovered ? Theme.dashboardContainerHighest : Theme.dashboardContainerLow
                                    border.width: jump.visualFocus ? 2 : 0
                                    border.color: jump.currentQuestion ? Theme.dashboardOnAccent : session.accent
                                    Rectangle {
                                        anchors.right: parent.right
                                        anchors.top: parent.top
                                        anchors.margins: 4
                                        width: 7; height: 7; radius: AppShape.extraSmall
                                        visible: !!app.flags[jump.index]
                                        color: session.pendingInk
                                        border.width: jump.currentQuestion ? 1 : 0
                                        border.color: Theme.dashboardOnAccent
                                    }
                                }
                            }
                        }
                        }
                        Flow {
                            Layout.fillWidth: true
                            spacing: 7
                            Repeater {
                                model: [
                                    {label: "Answered", tone: Theme.dashboardAccentContainer},
                                    {label: "Unanswered", tone: Theme.dashboardContainerHighest},
                                    {label: "Flagged", tone: session.pendingInk}
                                ]
                                Row {
                                    required property var modelData
                                    spacing: 4
                                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 9; height: 9; radius: AppShape.extraSmall; color: modelData.tone }
                                    ExpressiveText { text: modelData.label; role: "caption"; font.pixelSize: 11 }
                                }
                            }
                        }
                        ExpressiveText {
                            visible: app.active
                            role: "caption"
                            text: app.flags.filter(flag => flag).length + " flagged for review"
                        }
                    }
                }
            }
        }
}
