pragma Singleton
import QtQuick

QtObject {
    property bool enabled: typeof showAlignmentDebug !== "undefined" && showAlignmentDebug
}
