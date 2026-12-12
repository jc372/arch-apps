import QtQuick
import QtQuick.Controls

// A small rounded label: where something comes from, or its state.
Rectangle {
    property alias text: label.text
    property color tint: palette.mid
    implicitHeight: label.implicitHeight + 6
    property real maxWidth: 330
    implicitWidth: Math.min(label.implicitWidth + 14, maxWidth)
    radius: height / 2
    color: Qt.alpha(tint, 0.16)
    border.color: Qt.alpha(tint, 0.45)
    Label {
        id: label
        anchors.centerIn: parent
        width: Math.min(implicitWidth, parent.maxWidth - 14)
        elide: Text.ElideRight
        font.pointSize: Qt.application.font.pointSize * 0.85
    }
}
