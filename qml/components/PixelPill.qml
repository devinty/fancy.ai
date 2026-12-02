import QtQuick

ExpressiveButton {
    property bool dark: true
    property bool expressive: true
    property alias bare: pill.quiet
    id: pill
    implicitHeight: Theme.fieldHeight
    labelSize: Theme.typeSize.caption
    leftPadding: label ? Mui.spacing(1.5) : Mui.spacing(1)
    rightPadding: leftPadding
}
