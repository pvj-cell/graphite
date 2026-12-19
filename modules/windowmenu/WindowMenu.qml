import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "../../components" as Components

PanelWindow {
    id: root
    required property var theme
    required property var niri
    property var targetWindow: null
    property string application: "Window"
    property bool closing: false
    readonly property string appIcon: {
        const app = targetWindow ? (targetWindow.app_id || "") : ""
        if (!app) return ""
        const entry = DesktopEntries.byId(app)
        return Quickshell.iconPath(entry && entry.icon ? entry.icon : app, false)
    }
    readonly property var entries: [
        "Maximize", "Fullscreen", "Toggle Floating", "Move",
        "Resize", "Move to Workspace", "Center Window", "Close Window"
    ]
    readonly property var actions: ["maximize-window-to-edges", "fullscreen-window", "toggle-window-floating", "", "", "", "center-window", "close-window"]
    property string mode: ""
    property int selection: -1
    onModeChanged: {
        selection = -1
        if (visible && !closing) pageAnimation.restart()
    }
    readonly property var liveWindow: targetWindow ? niri.windows.find(w => w.id === targetWindow.id) : null
    readonly property var currentWorkspace: liveWindow ? niri.workspaces.find(w => w.id === liveWindow.workspace_id) : null
    readonly property var destinations: currentWorkspace ? niri.workspaces.filter(w => w.output === currentWorkspace.output).sort((a,b) => a.idx-b.idx) : []
    function enabledEntry(index) {
        return !!liveWindow && niri.connected && !actionProcess.running && (index !== 3 || liveWindow.is_floating)
    }
    function runAction(args, finish) {
        if (!liveWindow || !niri.connected || actionProcess.running) return
        actionProcess.command = ["niri", "msg", "action"].concat(args)
        if (finish) closeMenu(true)
        actionProcess.running = true
    }
    function activate(index) {
        if (!enabledEntry(index)) return
        if (index >= 3 && index <= 5) {
            mode = ["move", "resize", "workspace"][index-3]
            focusTimer.restart()
            return
        }
        runAction([actions[index], "--id", String(liveWindow.id)], true)
    }
    function back() {
        if (mode !== "") { mode = ""; focusTimer.restart() }
        else closeMenu()
    }
    function chooseWorkspace(index) {
        const w = destinations[index]
        if (!liveWindow || !w || w.id === liveWindow.workspace_id) return
        runAction(["move-window-to-workspace", "--window-id", String(liveWindow.id), "--focus", "false", String(w.idx)], true)
    }
    function selectable(index) {
        if (mode === "") return index >= 0 && index < entries.length && enabledEntry(index)
        return index === destinations.length || (index >= 0 && index < destinations.length && liveWindow && destinations[index].id !== liveWindow.workspace_id)
    }
    function confirm() {
        if (mode === "move" || mode === "resize") { back(); return }
        if (selection < 0 || !selectable(selection)) return
        if (mode === "workspace") {
            if (selection === destinations.length) back()
            else chooseWorkspace(selection)
        } else activate(selection)
    }
    function keyDirection(key) {
        if (mode === "move" || mode === "resize") { direction(key); return }
        if (key === Qt.Key_Left) { if (mode !== "") back(); return }
        if (key === Qt.Key_Right) { if (mode === "" && selection >= 3 && selection <= 5) confirm(); return }
        const count = mode === "workspace" ? destinations.length + 1 : entries.length
        const step = key === Qt.Key_Up ? -1 : 1
        let i = selection < 0 ? (step < 0 ? count : -1) : selection
        for (let n = 0; n < count; ++n) {
            i += step
            if (i < 0 || i >= count) return
            if (selectable(i)) { selection = i; return }
        }
    }
    function direction(key) {
        if (!liveWindow || actionProcess.running) return
        const id = String(liveWindow.id)
        const horizontal = key === Qt.Key_Left || key === Qt.Key_Right
        const negative = key === Qt.Key_Left || key === Qt.Key_Up
        if (mode === "resize") {
            runAction([horizontal ? "set-window-width" : "set-window-height", "--id", id, "--", negative ? "-2%" : "+2%"], false)
        } else if (mode === "move") {
            if (liveWindow.is_floating) {
                runAction(["move-floating-window", "--id", id, horizontal ? "--x=" + (negative ? "-20" : "+20") : "--y=" + (negative ? "-20" : "+20")], false)
            }
        }
    }
    Process {
        id: actionProcess
        stderr: StdioCollector { id: actionError }
        onExited: (code, status) => {
            if (code !== 0) console.warn("Window Menu IPC:", code, actionError.text)
        }
    }
    function openMenu(window, targetScreen, name) {
        if (!window || !targetScreen) return
        closeTimer.stop()
        closing = false
        mode = ""
        selection = -1
        targetWindow = window
        application = name
        screen = targetScreen
        content.opacity = 1
        body.opacity = 0
        body.scale = 0.96
        visible = true
        openAnimation.restart()
        focusTimer.restart()
    }
    Timer { id: focusTimer; interval: 60; onTriggered: if (root.visible) body.forceActiveFocus() }
    function closeTarget() {
        if (!liveWindow || !niri.connected) { closeMenu(); return }
        const id = String(liveWindow.id)
        closeMenu(true)
        Quickshell.execDetached(["niri", "msg", "action", "close-window", "--id", id])
    }
    function closeMenu(immediate) {
        if (!visible) return
        if (immediate === true) { finishClose(); return }
        if (closing) return
        closing = true
        openAnimation.stop()
        pageAnimation.stop()
        closeAnimation.restart()
        closeTimer.restart()
    }
    function finishClose() {
        closeTimer.stop()
        closeAnimation.stop()
        openAnimation.stop()
        pageAnimation.stop()
        visible = false
        closing = false
        mode = ""
        targetWindow = null
    }
    Timer { id: closeTimer; interval: 180; onTriggered: root.finishClose() }
    ParallelAnimation {
        id: openAnimation
        NumberAnimation { target: body; property: "opacity"; to: 1; duration: 180; easing.type: Easing.OutCubic }
        NumberAnimation { target: body; property: "scale"; to: 1; duration: 180; easing.type: Easing.OutCubic }
    }
    ParallelAnimation {
        id: closeAnimation
        NumberAnimation { target: body; property: "opacity"; to: 0; duration: 180; easing.type: Easing.InCubic }
        NumberAnimation { target: body; property: "scale"; to: 0.96; duration: 180; easing.type: Easing.InCubic }
    }
    SequentialAnimation {
        id: pageAnimation
        PropertyAction { target: content; property: "opacity"; value: 0.65 }
        NumberAnimation { target: content; property: "opacity"; to: 1; duration: 180; easing.type: Easing.OutCubic }
    }
    Connections {
        target: root.niri
        function onWindowsChanged() {
            if (root.visible && root.targetWindow && !root.niri.windows.some(w => w.id === root.targetWindow.id)) root.closeMenu(true)
        }
    }
    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: -1
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible && !closing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"
    visible: false
    MouseArea { anchors.fill: parent; onClicked: root.closeMenu() }
    Rectangle {
        id: body
        x: 12
        y: root.theme.barHeight + root.theme.barMargin * 2 + 6
        width: 244
        height: content.implicitHeight + 12
        radius: root.theme.radius
        color: root.theme.background
        border.color: root.theme.border
        focus: true
        enabled: !root.closing
        clip: true
        transformOrigin: Item.TopLeft
        Behavior on height { enabled: root.visible && !root.closing; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Shortcut { sequence: "Escape"; context: Qt.ApplicationShortcut; enabled: root.visible && !root.closing; onActivated: root.back() }
        Shortcut { sequence: "Return"; context: Qt.ApplicationShortcut; enabled: root.visible && !root.closing; autoRepeat: false; onActivated: root.confirm() }
        Shortcut { sequence: "Enter"; context: Qt.ApplicationShortcut; enabled: root.visible && !root.closing; autoRepeat: false; onActivated: root.confirm() }
        Shortcut { sequence: "Left"; context: Qt.ApplicationShortcut; enabled: root.visible && !root.closing; onActivated: root.keyDirection(Qt.Key_Left) }
        Shortcut { sequence: "Right"; context: Qt.ApplicationShortcut; enabled: root.visible && !root.closing; onActivated: root.keyDirection(Qt.Key_Right) }
        Shortcut { sequence: "Up"; context: Qt.ApplicationShortcut; enabled: root.visible && !root.closing; onActivated: root.keyDirection(Qt.Key_Up) }
        Shortcut { sequence: "Down"; context: Qt.ApplicationShortcut; enabled: root.visible && !root.closing; onActivated: root.keyDirection(Qt.Key_Down) }
        MouseArea { anchors.fill: parent; onClicked: body.forceActiveFocus() }
        Column {
            id: content
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 6 }
            spacing: 2
            Item {
                width: parent.width; height: 36
                Item {
                    id: headerIcon
                    x: 8; width: 20; height: 20
                    anchors.verticalCenter: parent.verticalCenter
                    Image {
                        id: appImage
                        anchors.centerIn: parent
                        width: 18; height: 18
                        source: root.appIcon
                        fillMode: Image.PreserveAspectFit
                        visible: status === Image.Ready
                    }
                    Rectangle {
                        anchors.centerIn: parent
                        width: 16; height: 14; radius: 2
                        color: "transparent"; border.color: root.theme.secondary
                        visible: !appImage.visible
                        Rectangle { x: 1; y: 4; width: parent.width - 2; height: 1; color: root.theme.secondary }
                    }
                }
                Text {
                    anchors { left: headerIcon.right; leftMargin: 8; right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    text: root.application; elide: Text.ElideRight
                    color: root.theme.foreground; font.family: root.theme.monoFamily
                    font.pixelSize: 14; font.weight: Font.Medium
                }
            }
            Rectangle { width: parent.width; height: 1; color: root.theme.border }
            Repeater {
                model: root.mode === "" ? root.entries : []
                delegate: Column {
                    required property var modelData
                    required property int index
                    width: content.width
                    spacing: index === 7 ? 4 : 0
                    Rectangle { width: parent.width; height: index === 7 ? 1 : 0; visible: index === 7; color: root.theme.border }
                    Rectangle {
                        width: parent.width; height: 28; radius: 5
                        color: root.enabledEntry(index) && (hover.hovered || root.selection === index) ? root.theme.elevated : "transparent"
                        Behavior on color { ColorAnimation { duration: root.theme.animationDuration } }
                        HoverHandler { id: hover; onHoveredChanged: if (hovered) root.selection = -1 }
                        Item {
                            anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                            Components.Icon {
                                id: glyph
                                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                                width: 20; height: 20
                                iconSize: 16
                                name: ["window/maximize", "window/fullscreen", "window/floating", "window/move", "window/resize", "window/workspace", "window/center", "window/close"][index]
                                ink: root.enabledEntry(index) ? root.theme.secondary : root.theme.muted
                            }
                            Text {
                                id: trailing
                                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                text: index === 7 ? "Alt+Q" : (index === 4 || index === 5 ? "›" : "")
                                color: root.theme.muted; font.family: root.theme.monoFamily; font.pixelSize: index === 7 ? 11 : 17
                            }
                            Text {
                                anchors { left: glyph.right; leftMargin: 8; right: trailing.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
                                text: modelData; elide: Text.ElideRight
                                color: root.enabledEntry(index) ? root.theme.foreground : root.theme.muted
                                font.family: root.theme.monoFamily; font.pixelSize: 12
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            enabled: root.enabledEntry(index)
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.activate(index)
                        }
                    }
                }
            }
            Text {
                visible: root.mode === "move"
                width: content.width
                height: visible ? 48 : 0
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: "← ↑ ↓ →   Move\nEnter / Esc   Done"
                color: root.theme.foreground
                font.family: root.theme.monoFamily
                font.pixelSize: 12
            }
            Repeater {
                model: root.mode === "resize" ? [
                    ["←", "Width −", Qt.Key_Left],
                    ["→", "Width +", Qt.Key_Right],
                    ["↑", "Height −", Qt.Key_Up],
                    ["↓", "Height +", Qt.Key_Down]
                ] : []
                delegate: Rectangle {
                    required property var modelData
                    width: content.width; height: 28; radius: 5
                    color: mouse.containsMouse ? root.theme.elevated : "transparent"
                    Text { anchors.centerIn: parent; text: modelData[0] + "   " + modelData[1]; color: root.theme.foreground; font.family: root.theme.monoFamily; font.pixelSize: 12 }
                    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.direction(modelData[2]) }
                }
            }
            Repeater {
                model: root.mode === "workspace" ? root.destinations : []
                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    readonly property bool current: root.mode === "workspace" && root.liveWindow && modelData.id === root.liveWindow.workspace_id
                    width: content.width; height: 28; radius: 5
                    color: (destMouse.containsMouse || root.selection === index) && !current ? root.theme.elevated : "transparent"
                    Text { anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
                    text: "Workspace " + modelData.idx + (modelData.name ? " · " + modelData.name : ""); width: parent.width-32; elide: Text.ElideRight; color: current ? root.theme.muted : root.theme.foreground; font.family: root.theme.monoFamily; font.pixelSize: 12 }
                    Text { anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    text: current ? "✓" : ""; color: root.theme.secondary }
                    MouseArea { id: destMouse; anchors.fill: parent; hoverEnabled: true; enabled: !current; onEntered: root.selection = -1; onClicked: root.chooseWorkspace(index) }
                }
            }
            Rectangle {
                visible: root.mode !== ""
                width: content.width; height: visible ? 28 : 0; radius: 5
                color: (backMouse.containsMouse || (root.mode === "workspace" && root.selection === root.destinations.length)) ? root.theme.elevated : "transparent"
                Text { anchors.centerIn: parent; text: "‹  Back"; color: root.theme.foreground; font.family: root.theme.monoFamily; font.pixelSize: 12 }
                MouseArea { id: backMouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.back() }
            }
        }
    }
}
