import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

PanelWindow {
    id: root
    required property var theme
    property bool menuOpen: false
    property int selectedIndex: -1
    readonly property var actions: ["Lock", "Suspend", "Log Out", "Restart", "Shut Down", "Cancel"]
    function choose(action) {
        if (!menuOpen || powerProcess.running) return
        if (action === "Cancel") closeMenu()
        else execute(action)
    }
    function navigate(key) {
        if (selectedIndex < 0) { selectedIndex = 0; return }
        const row = Math.floor(selectedIndex / 3)
        const col = selectedIndex % 3
        if (key === Qt.Key_Left) selectedIndex = row * 3 + Math.max(0, col - 1)
        else if (key === Qt.Key_Right) selectedIndex = row * 3 + Math.min(2, col + 1)
        else if (key === Qt.Key_Up) selectedIndex = col
        else if (key === Qt.Key_Down) selectedIndex = 3 + col
    }
    function execute(action) {
        if (powerProcess.running) return
        if (action === "Lock") {
            hideImmediately()
            Quickshell.execDetached(["swaylock"])
            return
        }
        const commands = {
            "Suspend": ["loginctl", "suspend"],
            "Log Out": ["niri", "msg", "action", "quit", "--skip-confirmation"],
            "Restart": ["loginctl", "reboot"],
            "Shut Down": ["loginctl", "poweroff"]
        }
        if (!commands[action]) return
        hideImmediately()
        powerProcess.command = commands[action]
        powerProcess.running = true
    }
    Process {
        id: powerProcess
        stderr: StdioCollector { id: powerError }
        onExited: (code, status) => {
            if (code !== 0) console.warn("Power action failed:", code, powerError.text)
        }
    }
    function openMenu(targetScreen) {
        if (!targetScreen || visible || powerProcess.running) return
        screen = targetScreen
        selectedIndex = -1
        visible = true
        menuOpen = true
        body.forceActiveFocus()
    }
    function closeMenu() {
        if (!menuOpen) return
        menuOpen = false
        closeTimer.restart()
    }
    function hideImmediately() {
        closeTimer.stop()
        visible = false
        menuOpen = false
        selectedIndex = -1
    }
    Timer {
        id: closeTimer
        interval: root.theme.animationDuration + 30
        onTriggered: root.hideImmediately()
    }
    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: -1
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"
    visible: false
    Rectangle {
        anchors.fill: parent
        color: "#66000000"
        opacity: root.menuOpen ? 1 : 0
        Behavior on opacity { enabled: root.visible; NumberAnimation { duration: root.theme.animationDuration; easing.type: Easing.InOutCubic } }
        MouseArea { anchors.fill: parent; onClicked: root.closeMenu() }
    }
    Rectangle {
        id: body
        anchors.centerIn: parent
        width: 460; height: 224
        radius: root.theme.radius
        color: root.theme.background
        border.color: root.theme.border
        focus: true
        opacity: root.menuOpen ? 1 : 0
        scale: root.menuOpen ? 1 : 0.96
        Behavior on opacity { enabled: root.visible; NumberAnimation { duration: root.theme.animationDuration; easing.type: Easing.InOutCubic } }
        Behavior on scale { enabled: root.visible; NumberAnimation { duration: root.theme.animationDuration; easing.type: Easing.InOutCubic } }
        Keys.onPressed: event => {
            event.accepted = true
            if (!root.menuOpen) return
            if (event.key === Qt.Key_Escape) root.closeMenu()
            else if ([Qt.Key_Left, Qt.Key_Right, Qt.Key_Up, Qt.Key_Down].includes(event.key)) root.navigate(event.key)
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                if (!event.isAutoRepeat && root.selectedIndex >= 0) root.choose(root.actions[root.selectedIndex])
            } else event.accepted = false
        }
        MouseArea { anchors.fill: parent }
        Column {
            anchors.fill: parent; anchors.margins: 16
            Grid {
                width: parent.width; columns: 3; spacing: 8
                Repeater {
                    model: [{label:"Lock",glyph:"󰌾"},{label:"Suspend",glyph:"󰒲"},{label:"Log Out",glyph:"󰍃"},{label:"Restart",glyph:"󰜉"},{label:"Shut Down",glyph:"󰐥"},{label:"Cancel",glyph:"󰅖"}]
                    Rectangle {
                        required property var modelData
                        required property int index
                        width: (parent.width - 16) / 3; height: 92; radius: 8
                        color: (tileMouse.containsMouse || root.selectedIndex === index) ? root.theme.elevated : root.theme.surface
                        border.color: root.selectedIndex === index ? root.theme.muted : root.theme.border
                        Behavior on border.color { ColorAnimation { duration: root.theme.animationDuration } }
                        Behavior on color { ColorAnimation { duration: root.theme.animationDuration } }
                        Column {
                            anchors.centerIn: parent; spacing: 7
                            Item {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 30; height: 30
                                Text { anchors.centerIn: parent; visible: modelData.label !== "Log Out" && modelData.label !== "Restart" && modelData.label !== "Shut Down"; text: modelData.glyph; font.family: root.theme.monoFamily; font.pixelSize: 25; color: root.theme.foreground }
                                Canvas {
                                    anchors.fill: parent
                                    visible: modelData.label === "Log Out" || modelData.label === "Restart" || modelData.label === "Shut Down"
                                    onPaint: {
                                        const c = getContext("2d")
                                        c.clearRect(0, 0, width, height)
                                        c.strokeStyle = root.theme.foreground
                                        c.lineWidth = 2.2
                                        c.lineCap = "round"
                                        c.lineJoin = "round"
                                        c.beginPath()
                                        if (modelData.label === "Log Out") {
                                            c.moveTo(17, 5); c.lineTo(6, 5); c.lineTo(6, 25); c.lineTo(17, 25)
                                            c.moveTo(13, 15); c.lineTo(25, 15)
                                            c.moveTo(20, 10); c.lineTo(25, 15); c.lineTo(20, 20)
                                        } else if (modelData.label === "Restart") {
                                            c.save()
                                            c.scale(width / 24, height / 24)
                                            c.lineWidth = 1.8
                                            c.moveTo(3, 11)
                                            c.bezierCurveTo(3, 3, 14, 0, 19, 6)
                                            c.lineTo(21, 8)
                                            c.moveTo(21, 3); c.lineTo(21, 8); c.lineTo(16, 8)
                                            c.moveTo(21, 13)
                                            c.bezierCurveTo(21, 21, 10, 24, 5, 18)
                                            c.lineTo(3, 16)
                                            c.moveTo(3, 21); c.lineTo(3, 16); c.lineTo(8, 16)
                                            c.stroke()
                                            c.restore()
                                            c.beginPath()
                                        } else {
                                            c.arc(15, 15, 8, -Math.PI / 4, 5 * Math.PI / 4, false)
                                            c.moveTo(15, 3); c.lineTo(15, 12)
                                        }
                                        c.stroke()
                                    }
                                }
                            }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.label; font.family: root.theme.monoFamily; font.pixelSize: 12; color: root.theme.foreground }
                        }
                        MouseArea { id: tileMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onPositionChanged: root.selectedIndex = -1; onClicked: root.choose(modelData.label) }
                    }
                }
            }
        }
    }
}
