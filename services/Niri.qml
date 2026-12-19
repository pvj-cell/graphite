import QtQuick
import Quickshell.Io

Item {
    id: root
    visible: false
    property var workspaces: []
    property var windows: []
    property int layoutIndex: -1
    property bool connected: false
    readonly property var focusedWindow: windows.find(w => w.is_focused) || null
    readonly property string application: {
        if (!focusedWindow) return "Desktop"
        const id = focusedWindow.app_id || "Window"
        const names = {kitty: "Kitty", thunar: "Thunar", firefox: "Firefox", "com.obsproject.Studio": "OBS", spotify: "Spotify", vesktop: "Vesktop"}
        return names[id] || id.split('.').pop()
    }
    function focusWindow(id) {
        if (!windows.some(w => w.id === id)) return
        action.exec(["niri", "msg", "action", "focus-window", "--id", String(id)])
    }
    function focusWorkspace(idx) {
        action.exec(["niri", "msg", "action", "focus-workspace", String(idx)])
    }
    function switchLayout() {
        action.exec(["niri", "msg", "action", "switch-layout", "next"])
    }
    function receive(line) {
        try {
            const e = JSON.parse(line)
            if (e.WorkspacesChanged) workspaces = e.WorkspacesChanged.workspaces
            else if (e.WorkspaceActivated) {
                const a = e.WorkspaceActivated
                const target = workspaces.find(w => w.id === a.id)
                if (target) workspaces = workspaces.map(w => Object.assign({}, w, {
                    is_active: w.output === target.output ? w.id === a.id : w.is_active,
                    is_focused: a.focused ? w.id === a.id : w.is_focused}))
            } else if (e.WorkspaceActiveWindowChanged) {
                const a = e.WorkspaceActiveWindowChanged
                workspaces = workspaces.map(w => w.id === a.workspace_id ? Object.assign({}, w, {active_window_id: a.active_window_id}) : w)
            } else if (e.WindowsChanged) windows = e.WindowsChanged.windows
            else if (e.WindowOpenedOrChanged) {
                const w = e.WindowOpenedOrChanged.window
                windows = windows.filter(x => x.id !== w.id).map(x => w.is_focused ? Object.assign({}, x, {is_focused: false}) : x).concat([w])
            } else if (e.WindowClosed) windows = windows.filter(w => w.id !== e.WindowClosed.id)
            else if (e.WindowFocusChanged) windows = windows.map(w => Object.assign({}, w, {is_focused: w.id === e.WindowFocusChanged.id}))
            else if (e.KeyboardLayoutsChanged) layoutIndex = e.KeyboardLayoutsChanged.keyboard_layouts.current_idx
            else if (e.KeyboardLayoutSwitched) layoutIndex = e.KeyboardLayoutSwitched.idx
            connected = true
        } catch (err) { console.warn("Niri IPC:", err) }
    }
    Process { id: action }
    Process {
        id: stream
        command: ["niri", "msg", "--json", "event-stream"]
        running: true
        stdout: SplitParser { onRead: data => root.receive(data) }
        onExited: {
            root.connected = false
            root.workspaces = []
            root.windows = []
            root.layoutIndex = -1
            retry.restart()
        }
    }
    Timer { id: retry; interval: 2000; onTriggered: stream.running = true }
}
