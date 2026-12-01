import QtQuick

ExpressiveButton {
    property bool dark: true
    property bool expressive: true
    property alias bare: pill.quiet
    id: pill
    implicitHeight: Theme.fieldHeight
    labelSize: Theme.typeSize.caption
    leftPadding: label ? (symbol >= 0 && showSymbol ? 12 : 11) : 9
    rightPadding: label ? 11 : 9
}
