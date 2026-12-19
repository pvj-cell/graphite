import QtQuick
import QtQuick.Effects
import QtQuick.Controls as C
import Quickshell
import Quickshell.Services.Mpris
PopupWindow {
    id: root
    required property var theme
    required property var media
    grabFocus: true
    readonly property var p: media.player
    property real pos: 0
    visible: false
    implicitWidth: 340
    implicitHeight: content.implicitHeight + 32
    color: "transparent"
    readonly property real duration:
        p && Number.isFinite(p.length) && p.length > 0
            ? p.length : 0

    readonly property bool seekAvailable:
        !!p && p.canControl && p.canSeek && duration > 0

    property real seekTarget: -1
    property double seekDeadline: 0
    property real pendingDragFraction: -1
    property real localVolume: 0
    property bool volumePending: false
    function syncVolume() { if (!loudness.pressed && !volumePending) localVolume = p ? p.volume : 0 }
    function flushVolume() { if (p && p.volumeSupported && p.canControl) p.volume = localVolume }
    Timer { id: volumeThrottle; interval: 80; onTriggered: root.flushVolume() }
    Timer { id: volumeSettle; interval: 350; onTriggered: { root.volumePending = false; root.syncVolume() } }
    function refreshPosition() {
        if (pendingDragFraction >= 0) return
        const value = p ? p.position : 0
        const actual = Number.isFinite(value) ? Math.max(0, value) : 0
        if (seekTarget >= 0 && Date.now() < seekDeadline && Math.abs(actual - seekTarget) > 1)
            return
        seekTarget = -1
        pos = actual
    }
    function resetSeek() {
        if (seekInput) seekInput.armed = false
        if (seekMoveTimer) seekMoveTimer.stop()
        pendingDragFraction = -1
        seekTarget = -1
        seekDeadline = 0
        refreshPosition()
    }
    function seekAt(fraction) {
        if (!seekAvailable || !visible || !Number.isFinite(fraction)) return
        const target = Math.max(0, Math.min(1, fraction)) * duration
        seekTarget = target
        seekDeadline = Date.now() + 650
        pos = target
        p.position = target
    }
    // Only a valid press or held-button motion supplies a target.
    // Release coordinates are never used, even if delivery is delayed.
    function beginSeekDrag(fraction) {
        seekMoveTimer.stop()
        pendingDragFraction = -1
        seekAt(fraction)
        seekMoveTimer.start()
    }
    function moveSeekDrag(fraction) {
        if (!seekAvailable || !visible || !Number.isFinite(fraction)) return
        const f = Math.max(0, Math.min(1, fraction))
        if (!seekMoveTimer.running) {
            seekAt(f)
            seekMoveTimer.start()
        } else {
            pendingDragFraction = f
            pos = f * duration
        }
    }
    Timer {
        id: seekMoveTimer
        interval: 120
        repeat: false
        onTriggered: {
            const f = root.pendingDragFraction
            root.pendingDragFraction = -1
            if (f >= 0 && root.visible && root.seekAvailable) {
                root.seekAt(f)
                restart()
            }
        }
    }
    onPChanged: {
        resetSeek()
        volumeThrottle.stop()
        volumeSettle.stop()
        volumePending = false
        localVolume = p ? p.volume : 0
    }

    onSeekAvailableChanged: if (!seekAvailable) resetSeek()

    Connections {
        target: root.p
        ignoreUnknownSignals: true

        function onTrackChanged() {
            root.resetSeek()
        }

        function onVolumeChanged() {
            root.syncVolume()
        }
    }

    onVisibleChanged: {
        resetSeek()
        syncVolume()

        if (visible) {
            body.opacity = 0
            appear.restart()
        }
    }

    NumberAnimation {
        id: appear
        target: body
        property: "opacity"
        from: 0
        to: 1
        duration: root.theme.animationDuration
    }

    Timer {
        interval: 250
        running: root.visible && !!root.p
        repeat: true
        onTriggered: root.refreshPosition()
    }

    function stamp(s) { s = Math.max(0, Math.floor(s || 0)); return Math.floor(s/60) + ":" + String(s%60).padStart(2,"0") }
    component Label: Text { color: root.theme.foreground; font.family: root.theme.fontFamily; font.pixelSize: 12; elide: Text.ElideRight }
    component Button: Rectangle {
        property string glyph: ""
        property bool available: true
        property bool active: false
        signal clicked()
        width: 42; height: 36; radius: 10
        color: active ? root.theme.elevated : hit.containsMouse ? root.theme.elevated : root.theme.surface
        opacity: available ? 1 : 0.35
        Label { anchors.centerIn: parent; text: parent.glyph; font.family: root.theme.monoFamily; font.pixelSize: 18; color: parent.active ? root.theme.foreground : root.theme.secondary }
        MouseArea { id: hit; anchors.fill: parent; hoverEnabled: true; enabled: parent.available; cursorShape: Qt.PointingHandCursor; onClicked: parent.clicked() }
    }
    Rectangle {
        id: body
        anchors.fill: parent; radius: 16; color: root.theme.background; border.color: root.theme.border
        focus: true
        Keys.onEscapePressed: event => { root.visible = false; event.accepted = true }
        Column {
            id: content
            x: 16; y: 16; width: parent.width - 32; spacing: 12
            Row {
                width: parent.width; spacing: 8
                Label { text: "NOW PLAYING"; color: root.theme.muted; width: 120 }
                Label { width: parent.width-128; horizontalAlignment: Text.AlignRight; font.family: root.theme.monoFamily; text: root.p ? root.p.identity + "  " : "No player"; MouseArea { anchors.fill: parent; onClicked: root.media.cycle(); cursorShape: Qt.PointingHandCursor } }
            }
            Row {
                spacing: 12; width: parent.width
                Rectangle { id: cover; width: 88; height: 88; radius: 16; color: root.theme.surface; clip: true
                    Label { anchors.centerIn: parent; text: "♫"; font.pixelSize: 28 }
                    Image {
                        anchors.fill: parent; source: root.p ? root.p.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; visible: status === Image.Ready
                        layer.enabled: true
                        layer.effect: MultiEffect { maskEnabled: true; maskSource: coverMask; maskThresholdMin: 0.5; maskSpreadAtMin: 1.0 }
                    }
                    Rectangle { id: coverMask; anchors.fill: parent; radius: cover.radius; color: "white"; visible: false; layer.enabled: true; antialiasing: true }
                }
                Column { width: parent.width-100; spacing: 6; anchors.verticalCenter: parent.verticalCenter
                    Label { width: parent.width; text: root.p ? root.p.trackTitle || "Unknown track" : "Nothing playing"; font.pixelSize: 16; font.bold: true }
                    Label { width: parent.width; text: root.p ? root.p.trackArtist : "Open a media player"; color: root.theme.secondary }
                    Label { width: parent.width; text: root.p ? root.p.trackAlbum : ""; color: root.theme.muted }
                }
            }
            Item {
                width: parent.width
                height: 20

                C.Slider {
                    id: seek
                    anchors.fill: parent
                    from: 0
                    to: Math.max(1, root.duration)
                    value: root.duration > 0
                        ? Math.min(root.pos, root.duration)
                        : 0

                    enabled: false

                    background: Rectangle {
                        x: seek.leftPadding
                        y: seek.height / 2 - 2
                        width: seek.availableWidth
                        height: 4
                        radius: 2
                        color: root.theme.border

                        Rectangle {
                            width: seek.visualPosition * parent.width
                            height: 4
                            radius: 2
                            color: root.theme.foreground
                        }
                    }

                    handle: Item {
                        implicitWidth: 0
                        implicitHeight: 0
                        width: 0
                        height: 0
                    }
                }

                // Slider stays display-only. One input owner, no release writes.
                MouseArea {
                    id: seekInput
                    property bool armed: false
                    anchors.fill: seek
                    enabled: root.seekAvailable && root.visible
                    acceptedButtons: Qt.LeftButton
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    function inside(x, y) {
                        return width > 0 && x >= 0 && x <= width && y >= 0 && y <= height
                    }
                    onPressed: mouse => {
                        armed = inside(mouse.x, mouse.y)
                        if (armed) root.beginSeekDrag(mouse.x / width)
                    }
                    onPositionChanged: mouse => {
                        if (!armed) return
                        if (!(mouse.buttons & Qt.LeftButton) || !inside(mouse.x, mouse.y)) {
                            armed = false
                            return
                        }
                        root.moveSeekDrag(mouse.x / width)
                    }
                    onExited: armed = false
                    onReleased: armed = false
                    onCanceled: armed = false
                    onEnabledChanged: if (!enabled) armed = false
                }
            }
            Row { width: parent.width; Label { width: parent.width/2; text: root.stamp(root.pos); color: root.theme.muted } Label { width: parent.width/2; horizontalAlignment: Text.AlignRight; text: root.stamp(root.p ? root.p.length : 0); color: root.theme.muted } }
            Item { width: parent.width; height: 36
                Row { anchors.centerIn: parent; spacing: 12
                    Button { glyph: "󰒝"; available: !!root.p && root.p.canControl && root.p.shuffleSupported; active: !!root.p && root.p.shuffle; onClicked: root.p.shuffle = !root.p.shuffle }
                    Button { glyph: "󰒮"; available: !!root.p && root.p.canGoPrevious; onClicked: root.p.previous() }
                    Button { glyph: root.p && root.p.isPlaying ? "󰏤" : "󰐊"; available: !!root.p && root.p.canTogglePlaying; onClicked: root.p.togglePlaying() }
                    Button { glyph: "󰒭"; available: !!root.p && root.p.canGoNext; onClicked: root.p.next() }
                    Button { glyph: root.p && root.p.loopState === MprisLoopState.Track ? "󰑘" : "󰑖"; available: !!root.p && root.p.canControl && root.p.loopSupported; active: !!root.p && root.p.loopState !== MprisLoopState.None; onClicked: root.p.loopState = root.p.loopState === MprisLoopState.None ? MprisLoopState.Playlist : root.p.loopState === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None }

                }
            }
            Rectangle { width: parent.width; height: 1; color: root.theme.border }
            Row {
                width: parent.width; spacing: 8
                Label { width: 22; anchors.verticalCenter: parent.verticalCenter; text: "󰕾"; font.family: root.theme.monoFamily; color: root.theme.muted }
                C.Slider {
                    id: loudness; width: parent.width - 78; height: 20; from: 0; to: 1
                    enabled: !!root.p && root.p.canControl && root.p.volumeSupported
                    value: root.localVolume
                    onMoved: if (enabled) {
                        root.localVolume = value
                        root.volumePending = true
                        if (!volumeThrottle.running) volumeThrottle.start()
                        volumeSettle.restart()
                    }
                    onPressedChanged: if (!pressed && root.volumePending) {
                        volumeThrottle.stop()
                        root.flushVolume()
                        volumeSettle.restart()
                    }
                    background: Rectangle { x: loudness.leftPadding; y: loudness.height/2-2; width: loudness.availableWidth; height: 4; radius: 2; color: root.theme.border; Rectangle { width: loudness.visualPosition*parent.width; height: 4; radius: 2; color: root.theme.foreground } }
                    handle: Item { implicitWidth: 0; implicitHeight: 0; width: 0; height: 0 }
                }
                Label { width: 40; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; text: loudness.enabled ? Math.round(loudness.value*100)+"%" : "—"; color: root.theme.muted }
            }
        }
    }
}
