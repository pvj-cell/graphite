import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.SystemTray
Item {
    id: root
    visible: false
    required property var niri
    property string activationTarget: ""
    function requestActivation(item) {
        const id = String(item.id || "").toLowerCase()
        const title = String(item.title || "").toLowerCase()
        activationTarget = (id === "steam" || title === "steam") ? "steam"
            : (id === "spotify_client" || id === "spotify-client" || id === "spotify" || title === "spotify") ? "spotify"
            : (id === "vesktop_status_icon_1") ? "vesktop" : ""
        activationDelay.stop()
        if (activationTarget) activationDelay.start()
    }
    Timer {
        id: activationDelay
        interval: 350
        onTriggered: {
            const target = root.activationTarget
            root.activationTarget = ""
            if (!root.niri.connected) return
            const windows = root.niri.windows.filter(w => {
                const id = String(w.app_id || "").toLowerCase()
                return target === "steam" ? (id === "steam" || id === "com.valvesoftware.steam")
                    : target === "vesktop" ? id === "vesktop"
                    : (id === "spotify" || id === "com.spotify.client")
            })
            if (windows.some(w => w.is_focused)) return
            if (windows.length) {
                const main = target === "steam" ? windows.find(w => String(w.title || "").toLowerCase() === "steam") : null
                root.niri.focusWindow((main || windows[0]).id)
            } else if (target !== "vesktop" && !restore.running) {
                restore.command = target === "steam" ? ["xdg-open", "steam://open/main"] : ["gtk-launch", "spotify"]
                restore.running = true
            }
        }
    }
    Process {
        id: restore
        onExited: (code, status) => { if (code !== 0) console.warn("Tray application restore failed", code) }
    }
    property var pins: []
    property var pendingPins: []
    readonly property bool ready: reader.dataValid && reader.exitOk
    readonly property var items: SystemTray.items.values
    readonly property var pinned: items.filter(i => pins.includes(i.id)).sort((a,b) => pins.indexOf(a.id)-pins.indexOf(b.id))
    readonly property var hidden: items.filter(i => !pins.includes(i.id))
    function toggle(item) {
        if (!ready || writer.running || !item.id) return
        pendingPins = pins.includes(item.id) ? pins.filter(p => p !== item.id) : pins.concat([item.id])
        writer.command = ["sh", "-c", 'umask 077; d="${XDG_STATE_HOME:-$HOME/.local/state}/quickshell"; mkdir -p "$d" && t=$(mktemp "$d/.tray.XXXXXX") && { printf "%s\\n" "$1" > "$t" && mv -f "$t" "$d/tray.json" || { rm -f "$t"; exit 1; }; }', "sh", JSON.stringify(pendingPins)]
        writer.running = true
    }
    Process {
        id: reader
        property bool dataValid: false
        property bool exitOk: false
        command: ["sh", "-c", 'f="${XDG_STATE_HOME:-$HOME/.local/state}/quickshell/tray.json"; if [ -f "$f" ]; then cat "$f"; else printf "[]"; fi']
        stdout: StdioCollector {
            onStreamFinished: {
                reader.dataValid = false
                try {
                    const p = JSON.parse(text)

                    if (!Array.isArray(p) ||
                        !p.every(x => typeof x === "string")) {
                        console.warn("Tray preferences invalid: unexpected structure")
                        return
                    }

                    root.pins = p
                    reader.dataValid = true

                } catch (e) {
                    console.warn("Tray preferences invalid:", e)
                }
            }
        }
        onExited: (code, status) => { reader.exitOk = code === 0 }
    }
    Process { id: writer; onExited: (code, status) => { if (code === 0) root.pins = root.pendingPins; else console.warn("Tray preferences save failed") } }
    Component.onCompleted: reader.running = true
}
