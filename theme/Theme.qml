import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root
    readonly property var schemes: [
        {"key": "1", "name": "Paper", "background": "#C9C2AB", "surface": "#BFB89F", "elevated": "#B3AD94", "border": "#9D957E", "foreground": "#394632", "muted": "#526346", "secondary": "#4B6040", "subtle": "#858D72", "selected": "#4B6040", "mood": "Quiet happiness", "description": "Parchment / Green ink / Summer nostalgia"},
        {"key": "2", "name": "Threshold", "background": "#000000", "surface": "#0C0C0C", "elevated": "#1C1C1C", "border": "#404040", "foreground": "#FFFFFF", "muted": "#999999", "secondary": "#CCCCCC", "subtle": "#606060", "selected": "#FFFFFF", "mood": "Brutalism", "description": "Xerox / Monochrome / High contrast"},
        {"key": "3", "name": "Maritime", "background": "#0D0C0B", "surface": "#191C1E", "elevated": "#292E36", "border": "#3F4658", "foreground": "#C9B497", "muted": "#85909A", "secondary": "#A5ADB4", "subtle": "#8B6E52", "selected": "#B58B55", "mood": "Harmony", "description": "Oil painting / Stormy seas / Amber"},
        {"key": "4", "name": "Rose", "background": "#20191D", "surface": "#2B2228", "elevated": "#392D35", "border": "#46363F", "foreground": "#EEDFD8", "muted": "#AD929F", "secondary": "#C9B4BE", "subtle": "#705D67", "selected": "#EEDFD8", "mood": "Tenderness", "description": "Romanticism / Softness / Melancholy"}
    ]
    property string schemeKey: "1"
    readonly property var currentScheme: schemes.find(s => s.key === schemeKey) || schemes[0]
    property bool ready: false
    readonly property bool applying: writer.running || wallpaper.running || windowColors.running || launcherColors.running || lockColors.running
    property string storageError: ""
    property string pendingKey: ""
    function applyScheme(key) {
        if (!ready || applying || key === schemeKey || !schemes.some(s => s.key === key)) return
        pendingKey = key
        storageError = ""
        writer.command = ["sh", "-c", 'umask 077; d="${XDG_STATE_HOME:-$HOME/.local/state}/graphite"; mkdir -p "$d" || exit 1; t=$(mktemp "$d/.scheme.XXXXXX") || exit 1; if printf "%s\\n" "$1" > "$t" && mv -f "$t" "$d/color-scheme"; then exit 0; fi; rm -f "$t"; exit 1', "sh", key]
        writer.running = true
    }
    property Process reader: Process {
        command: ["sh", "-c", 'f="${XDG_STATE_HOME:-$HOME/.local/state}/graphite/color-scheme"; if [ -f "$f" ]; then cat "$f"; fi']
        stdout: StdioCollector {
            onStreamFinished: {
                const key = text.trim()
                if (root.schemes.some(s => s.key === key)) root.schemeKey = key
                else if (key !== "") root.storageError = "Unknown saved color scheme"
            }
        }
        onExited: (code, status) => {
            if (code !== 0) root.storageError = "Could not read color scheme"
            root.ready = true
            root.updateWindowColors()
            root.updateLauncherColors()
            root.updateLockColors()
        }
    }
    property Process writer: Process {
        onExited: (code, status) => {
            if (code === 0) {
                root.schemeKey = root.pendingKey
                root.updateWindowColors()
                root.updateLauncherColors()
                root.updateLockColors()
                wallpaper.command = ["python3", Quickshell.env("HOME") + "/.local/bin/graphite-wallpaper", root.pendingKey]
                wallpaper.running = true
            }
            else root.storageError = "Could not save color scheme"
            root.pendingKey = ""
        }
    }
    property Process wallpaper: Process {
        onExited: (code, status) => {
            if (code !== 0) root.storageError = "Wallpaper unchanged or failed"
        }
    }

    function updateWindowColors() {
        const p = root.currentScheme
        const content = 'layout {\n    border {\n        active-color "' +
            p.muted + '"\n        inactive-color "' +
            p.border + '"\n    }\n}\n'

        windowColors.command = [
            "sh", "-c",
            'umask 077; d="$HOME/.config/niri"; t=$(mktemp "$d/.colors.XXXXXX") || exit 1; if printf "%s" "$1" > "$t"; then if cmp -s "$t" "$d/graphite-colors.kdl"; then rm -f "$t"; exit 0; fi; if mv -f "$t" "$d/graphite-colors.kdl"; then exit 0; fi; fi; rm -f "$t"; exit 1',
            "sh", content
        ]
        windowColors.running = true
    }

    property Process windowColors: Process {
        onExited: (code, status) => {
            if (code !== 0) {
                root.storageError = root.storageError
                    ? root.storageError + "; Window colors failed"
                    : "Window colors failed"
            }
        }
    }


    function updateLauncherColors() {
        const p = root.currentScheme
        const content = "* {\n" +
            "    bg: " + p.background + ";\n" +
            "    surface: " + p.surface + ";\n" +
            "    selected: " + p.elevated + ";\n" +
            "    border-col: " + p.border + ";\n" +
            "    fg: " + p.foreground + ";\n" +
            "    secondary: " + p.secondary + ";\n" +
            "    muted: " + p.muted + ";\n" +
            "    subtle: " + p.subtle + ";\n}\n"

        launcherColors.command = [
            "sh", "-c",
            'umask 077; d="${XDG_CONFIG_HOME:-$HOME/.config}/rofi"; t=$(mktemp "$d/.colors.XXXXXX") || exit 1; if printf "%s" "$1" > "$t"; then if cmp -s "$t" "$d/graphite-colors.rasi"; then rm -f "$t"; exit 0; fi; if mv -f "$t" "$d/graphite-colors.rasi"; then exit 0; fi; fi; rm -f "$t"; exit 1',
            "sh", content
        ]
        // Synchronize monochrome launcher icons
        const iconSync =
            'd="$HOME/.local/share/icons/Graphite-Launcher/scalable/apps"; ' +
            'if [ -d "$d" ]; then ' +
            'find "$d" -type f -name "*.svg" -exec ' +
            'sed -i "s/stroke=\\\"#[0-9a-fA-F]\\{6\\}\\\"/stroke=\\\"$2\\\"/g" {} +; ' +
            'fi; '

        const command = launcherColors.command.slice()
        command[2] = iconSync + command[2]
        command.push(p.secondary)
        launcherColors.command = command

        launcherColors.running = true
    }

    property Process launcherColors: Process {
        onExited: (code, status) => {
            if (code !== 0) {
                root.storageError = root.storageError
                    ? root.storageError + "; Launcher colors failed"
                    : "Launcher colors failed"
            }
        }
    }


    function mixLockColor(hex, target, amount) {
        let result = ""
        for (let i = 1; i < 7; i += 2) {
            const channel = parseInt(hex.substring(i, i + 2), 16)
            const mixed = Math.round(channel * (1 - amount) + target * amount)
            result += ("0" + mixed.toString(16)).slice(-2)
        }
        return result
    }

    function updateLockColors() {
        const p = root.currentScheme
        const content = [
            "font=JetBrainsMono Nerd Font",
            "font-size=15",
            "indicator-idle-visible",
            "indicator-radius=75",
            "indicator-thickness=4",
            "indicator-caps-lock",
            "show-keyboard-layout",
            "show-failed-attempts",
            "ignore-empty-password",
            "color=" + root.mixLockColor(p.background, 0, 0.30),
            "inside-color=" + p.elevated.substring(1),
            "inside-clear-color=" + p.elevated.substring(1),
            "inside-caps-lock-color=" + p.elevated.substring(1),
            "inside-ver-color=" + p.elevated.substring(1),
            "inside-wrong-color=" + p.elevated.substring(1),
            "ring-color=" + p.subtle.substring(1),
            "ring-clear-color=" + p.border.substring(1),
            "ring-caps-lock-color=" + p.secondary.substring(1),
            "ring-ver-color=" + p.foreground.substring(1),
            "line-color=" + p.border.substring(1),
            "line-clear-color=" + p.border.substring(1),
            "line-caps-lock-color=" + p.border.substring(1),
            "line-ver-color=" + p.border.substring(1),
            "line-wrong-color=" + p.border.substring(1),
            "key-hl-color=" + root.mixLockColor(p.foreground, 255, 0.15),
            "bs-hl-color=" + p.secondary.substring(1),
            "caps-lock-key-hl-color=" + root.mixLockColor(p.foreground, 255, 0.15),
            "caps-lock-bs-hl-color=" + p.secondary.substring(1),
            "separator-color=" + p.surface.substring(1),
            "text-color=" + p.foreground.substring(1),
            "text-clear-color=" + p.muted.substring(1),
            "text-caps-lock-color=" + p.secondary.substring(1),
            "text-ver-color=" + p.foreground.substring(1),
            "layout-bg-color=" + p.surface.substring(1),
            "layout-border-color=" + p.border.substring(1),
            "layout-text-color=" + p.secondary.substring(1),
            "ring-wrong-color=B87979",
            "text-wrong-color=D48689"
        ].join("\n") + "\n"

        lockColors.command = [
            "sh", "-c",
            'umask 077; d="${XDG_CONFIG_HOME:-$HOME/.config}/swaylock"; mkdir -p "$d" || exit 1; t=$(mktemp "$d/.colors.XXXXXX") || exit 1; if printf "%s" "$1" > "$t"; then if cmp -s "$t" "$d/config"; then rm -f "$t"; exit 0; fi; if mv -f "$t" "$d/config"; then exit 0; fi; fi; rm -f "$t"; exit 1',
            "sh", content
        ]
        lockColors.running = true
    }

    property Process lockColors: Process {
        onExited: (code, status) => {
            if (code !== 0) {
                root.storageError = root.storageError
                    ? root.storageError + "; Lock colors failed"
                    : "Lock colors failed"
            }
        }
    }

    Component.onCompleted: reader.running = true

    readonly property color background: currentScheme.background
    readonly property color surface: currentScheme.surface
    readonly property color elevated: currentScheme.elevated
    readonly property color border: currentScheme.border
    readonly property color foreground: currentScheme.foreground
    readonly property color muted: currentScheme.muted
    readonly property color secondary: currentScheme.secondary
    readonly property color subtle: currentScheme.subtle
    readonly property color selected: currentScheme.selected
    readonly property color accent: foreground
    readonly property color selectedForeground: background
    readonly property color danger: secondary
    readonly property color warning: secondary

    // Fonts
    readonly property string fontFamily: "Inter"
    readonly property string monoFamily: "JetBrainsMono Nerd Font"

    readonly property int fontSize: 12
    readonly property int iconSize: 15

    // Geometry
    readonly property int barHeight: 32
    readonly property int barMargin: 8
    readonly property int spacing: 6
    readonly property int radius: 10

    // Motion
    readonly property int animationDuration: 180
}
