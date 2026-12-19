import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Effects
import Quickshell
import Quickshell.DBusMenu

Controls.Popup {
    id: root
    required property var theme
    property var menuHandle: null
    property var trail: []
    property bool escapeDismissed: false
    onAboutToShow: escapeDismissed = false
    popupType: Controls.Popup.Window
    padding: 6
    width: Math.min(360, Math.max(160, menuRepeater.count ? Math.max(...Array.from({length: menuRepeater.count}, (_, i) => menuRepeater.itemAt(i)?.implicitWidth || 0)) + 12 : 160))
    height: Math.min(420, rows.implicitHeight + 12)
    closePolicy: Controls.Popup.CloseOnPressOutside
    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        enabled: root.visible
        onActivated: { root.escapeDismissed = true; root.close() }
    }
    focus: true
    onClosed: { trail = []; menuHandle = null }
    QsMenuOpener { id: opener; menu: root.visible ? root.menuHandle : null }
    // Keep ancestor openers alive while navigating into a submenu.
    Instantiator {
        model: root.trail
        delegate: QsMenuOpener { required property var modelData; menu: modelData }
    }
    background: Rectangle { color: root.theme.background; radius: 10; border.color: root.theme.border; border.width: 1 }
    enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 180 } }
    exit: Transition { NumberAnimation { property: "opacity"; from: 1; to: 0; duration: 120 } }
    contentItem: Flickable {
        clip: true
        contentWidth: width
        contentHeight: rows.implicitHeight
        Column {
            id: rows
            width: parent.width
            spacing: 2
            Rectangle {
                visible: root.trail.length > 0
                width: rows.width; height: visible ? 28 : 0; radius: 6
                color: back.containsMouse ? root.theme.surface : "transparent"
                Text { anchors.centerIn: parent; text: "‹  Back"; color: root.theme.foreground; font.family: root.theme.monoFamily; font.pixelSize: 12 }
                MouseArea { id: back; anchors.fill: parent; hoverEnabled: true; onClicked: { const t = root.trail.slice(); root.menuHandle = t.pop(); root.trail = t } }
            }
            Repeater {
                id: menuRepeater
                model: opener.children
                delegate: Rectangle {
                    id: entryRow
                    required property var modelData
                    readonly property var entry: modelData
                    width: rows.width
                    implicitWidth: label.implicitWidth + 54
                    height: entry.isSeparator ? 7 : 28
                    radius: 6
                    color: hit.containsMouse && entry.enabled && !entry.isSeparator ? root.theme.surface : "transparent"
                    Behavior on color { ColorAnimation { duration: 180 } }
                    Rectangle { visible: entryRow.entry.isSeparator; anchors.verticalCenter: parent.verticalCenter; x: 4; width: parent.width - 8; height: 1; color: root.theme.border }
                    Image { anchors.verticalCenter: parent.verticalCenter; x: 6; width: 14; height: 14; source: entryRow.entry.icon || ""; visible: !entryRow.entry.isSeparator && entryRow.entry.buttonType === QsMenuButtonType.None && source.toString() !== ""; layer.enabled: visible; layer.effect: MultiEffect { saturation: -1; colorization: 1; colorizationColor: root.theme.secondary } }
                    Text { x: 6; anchors.verticalCenter: parent.verticalCenter; visible: !entryRow.entry.isSeparator && entryRow.entry.buttonType !== QsMenuButtonType.None; text: entryRow.entry.buttonType === QsMenuButtonType.RadioButton ? (entryRow.entry.checkState === Qt.Checked ? "●" : "○") : (entryRow.entry.checkState === Qt.Checked ? "☑" : entryRow.entry.checkState === Qt.PartiallyChecked ? "−" : "☐"); color: root.theme.secondary; font.pixelSize: 13 }
                    Text { id: label; x: 26; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 46; visible: !entryRow.entry.isSeparator; text: entryRow.entry.text || ""; textFormat: Text.PlainText; elide: Text.ElideRight; color: entryRow.entry.enabled ? root.theme.foreground : root.theme.muted; font.family: root.theme.monoFamily; font.pixelSize: 12 }
                    Text { anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter; visible: entryRow.entry.hasChildren; text: "›"; color: root.theme.secondary }
                    MouseArea { id: hit; anchors.fill: parent; hoverEnabled: true; enabled: entryRow.entry.enabled && !entryRow.entry.isSeparator; cursorShape: Qt.PointingHandCursor; onClicked: { if (entryRow.entry.hasChildren) { root.trail = root.trail.concat([root.menuHandle]); root.menuHandle = entryRow.entry } else { entryRow.entry.triggered(); root.close() } } }
                }
            }
        }
    }
}
