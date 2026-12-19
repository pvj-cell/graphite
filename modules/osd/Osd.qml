import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Services.Pipewire

PanelWindow {
    id: root
    required property var theme
    property bool suppressed: false
    onSuppressedChanged: {
        if (suppressed) {
            timeout.stop()
            fadeIn.stop()
            fadeOut.stop()
            root.visible = false
            body.opacity = 0
        }
    }
    property int notificationOffset: 0
    property string mode: "volume"
    property int level: 65
    property bool muted: false
    screen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
    anchors { right: true; top: true }
    margins { right: 16; top: root.theme.barMargin + root.theme.barHeight + 16 + root.notificationOffset }
    implicitWidth: 320
    implicitHeight: 56
    exclusiveZone: -1
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    color: "transparent"
    mask: Region {}
    visible: false

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var sinkAudio: sink ? sink.audio : null
    readonly property var sourceAudio: source ? source.audio : null
    readonly property real sinkVolume: sinkAudio ? sinkAudio.volume : -1
    readonly property bool sinkMuted: !!sinkAudio && sinkAudio.muted
    readonly property real sourceVolume: sourceAudio ? sourceAudio.volume : -1
    readonly property bool sourceMuted: !!sourceAudio && sourceAudio.muted
    property var previousSink: null
    property var previousSource: null
    property int previousVolume: -1
    property bool previousMute: false
    property bool previousMicMute: false
    property bool audioReady: false
    PwObjectTracker { objects: [root.sink, root.source].filter(n => n !== null && n !== undefined) }
    function syncAudio() {
        const volume = Math.round(sinkVolume * 100)
        const outputValid = !!sinkAudio && Number.isFinite(sinkVolume) && sinkVolume >= 0
        const inputValid = !!sourceAudio && Number.isFinite(sourceVolume) && sourceVolume >= 0
        const outputChanged = audioReady && outputValid && previousSink === sinkAudio && previousVolume >= 0 && (previousVolume !== volume || previousMute !== sinkMuted)
        const micChanged = audioReady && inputValid && previousSource === sourceAudio && previousMicMute !== sourceMuted
        previousSink = outputValid ? sinkAudio : null
        previousSource = inputValid ? sourceAudio : null
        previousVolume = outputValid ? volume : -1
        previousMute = sinkMuted
        previousMicMute = sourceMuted
        if (outputChanged) showLevel(sinkMuted ? "mute" : "volume", volume)
        if (micChanged) showLevel("mic", Math.round(sourceVolume * 100), sourceMuted)
    }
    Timer { id: audioUpdate; interval: 25; onTriggered: root.syncAudio() }
    Timer { interval: 1000; running: true; onTriggered: { root.syncAudio(); root.audioReady = true } }
    onSinkAudioChanged: audioUpdate.restart()
    onSourceAudioChanged: audioUpdate.restart()
    onSinkVolumeChanged: audioUpdate.restart()
    onSinkMutedChanged: audioUpdate.restart()
    onSourceVolumeChanged: audioUpdate.restart()
    onSourceMutedChanged: audioUpdate.restart()


    required property var brightnessService
    Connections {
        target: root.brightnessService
        function onLevelEvent(kind, value) { root.showLevel(kind, value) }
    }

    function showLevel(kind, value, explicitMute) {
        if (suppressed) return
        if (["volume", "brightness", "keyboard", "mute", "mic"].indexOf(kind) < 0) return
        mode = kind
        muted = explicitMute === undefined ? (kind === "mute" || (kind === "mic" && value === 0)) : explicitMute
        level = Math.max(0, Math.min(kind === "keyboard" ? 3 : 100, value))
        fadeOut.stop()
        if (!visible) {
            body.opacity = 0
            visible = true
        }
        fadeIn.restart()
        timeout.restart()
    }
    IpcHandler {
        target: "graphiteOsd"
        function preview(kind: string, value: int): void { root.showLevel(kind, value) }
        function keyboardChanged(): void { root.brightnessService.refreshKeyboard(true) }
    }
    Timer { id: timeout; interval: 1500; onTriggered: { fadeIn.stop(); fadeOut.restart() } }
    NumberAnimation { id: fadeIn; target: body; property: "opacity"; to: 1; duration: root.theme.animationDuration; easing.type: Easing.OutCubic }
    NumberAnimation { id: fadeOut; target: body; property: "opacity"; to: 0; duration: root.theme.animationDuration; easing.type: Easing.InCubic; onFinished: root.visible = false }
    Rectangle {
        id: body
        anchors.fill: parent
        radius: root.theme.radius
        color: root.theme.background
        border.color: root.theme.border
        border.width: 1
        Text {
            id: glyph
            anchors.left: parent.left; anchors.leftMargin: 14; anchors.verticalCenter: parent.verticalCenter
            text: root.mode === "brightness" ? "󰃠" : root.mode === "keyboard" ? "󰌌" : root.mode === "mic" ? (root.muted ? "󰍭" : "󰍬") : root.muted || root.level === 0 ? "󰝟" : "󰕾"
            font.family: root.theme.monoFamily; font.pixelSize: 20; color: root.theme.foreground
        }
        Text {
            id: valueLabel
            width: 48
            horizontalAlignment: Text.AlignRight
            anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter
            text: root.muted ? "Muted" : root.mode === "mic" ? "On" : root.mode === "keyboard" ? root.level + "/3" : root.level + "%"
            font.family: root.theme.monoFamily; font.pixelSize: 12; color: root.theme.foreground
        }
        Rectangle {
            anchors.left: glyph.right; anchors.leftMargin: 14
            anchors.right: valueLabel.left; anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            height: 2; radius: 1; color: root.theme.border
            Rectangle {
                property real displayedFraction: root.muted ? 0 : root.level / (root.mode === "keyboard" ? 3 : 100)
                width: parent.width * displayedFraction
                height: parent.height; radius: 1; color: root.theme.foreground
                Behavior on displayedFraction { NumberAnimation { duration: 650; easing.type: Easing.OutCubic } }
            }
        }
    }
}
