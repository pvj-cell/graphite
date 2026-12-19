import QtQuick
import QtQuick.Effects
import Quickshell.Services.Mpris
import "../../components"

Item {
    id: root
    required property var theme
    required property var media
    property var spectrumService: null
    readonly property bool spectrumRequested: root.visible && spectrumCard.visible
    readonly property var player: media.player
    readonly property real duration: player && Number.isFinite(player.length) && player.length > 0 ? player.length : 0
    property real position: 0
    property real seekTarget: -1
    property double seekDeadline: 0
    property real pendingDragFraction: -1
    readonly property bool seekAvailable: !!player && player.canControl && player.canSeek && duration > 0
    readonly property bool volumeKnown: !!player && player.volumeSupported && Number.isFinite(player.volume)
    property bool playerPickerOpen: false
    readonly property bool volumeAvailable: volumeKnown && player.canControl
    property real volumePreview: -1
    property real pendingVolume: -1
    readonly property real displayedVolume: volumePreview >= 0 ? volumePreview : (volumeKnown ? player.volume * 100 : 0)
    function resetVolume() {
        if (volumeTimer) volumeTimer.stop()
        if (volumeSettle) volumeSettle.stop()
        pendingVolume = -1
        volumePreview = -1
        if (volumeInput) volumeInput.armed = false
    }
    function writeVolume(amount) {
        if (!visible || !volumeAvailable) return
        volumePreview = amount
        player.volume = amount / 100
        volumeSettle.restart()
    }
    function changeVolume(fraction, first) {
        if (!visible || !volumeAvailable || !Number.isFinite(fraction)) return
        const amount = Math.max(0, Math.min(100, fraction * 100))
        volumePreview = amount
        if (first || !volumeTimer.running) {
            pendingVolume = -1
            writeVolume(amount)
            volumeTimer.restart()
        } else {
            pendingVolume = amount
        }
    }
    Timer {
        id: volumeTimer
        interval: 80
        onTriggered: {
            const amount = root.pendingVolume
            root.pendingVolume = -1
            if (amount >= 0 && root.visible && root.volumeAvailable) {
                root.writeVolume(amount)
                restart()
            }
        }
    }
    Timer {
        id: volumeSettle
        interval: 350
        onTriggered: {
            if (root.pendingVolume >= 0) restart()
            else root.volumePreview = -1
        }
    }
    onVolumeAvailableChanged: if (!volumeAvailable) resetVolume()
    function refreshPosition() {
        if (pendingDragFraction >= 0) return
        const value = player ? player.position : 0
        const actual = Number.isFinite(value) ? Math.max(0, value) : 0
        if (seekTarget >= 0 && Date.now() < seekDeadline && Math.abs(actual - seekTarget) > 1)
            return
        seekTarget = -1
        position = actual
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
        position = target
        player.position = target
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
            position = f * duration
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
    function stamp(value) {
        const seconds = Math.max(0, Math.floor(value))
        return Math.floor(seconds / 60) + ":" + String(seconds % 60).padStart(2, "0")
    }
    onPlayerChanged: { resetSeek(); resetVolume() }
    onVisibleChanged: { resetSeek(); resetVolume(); playerPickerOpen = false }
    onSeekAvailableChanged: if (!seekAvailable) resetSeek()
    Connections {
        target: root.player
        function onTrackChanged() { root.resetSeek() }
    }
    Timer {
        interval: 250; repeat: true
        running: root.visible && !!root.player
        onTriggered: root.refreshPosition()
    }
    component Label: Text {
        color: root.theme.foreground
        font.family: root.theme.monoFamily
        font.pixelSize: 12
        elide: Text.ElideRight
    }
    Rectangle {
        id: mainCard
        anchors { top: parent.top; left: parent.left; right: parent.right; bottom: spectrumCard.top; bottomMargin: 10 }
        radius: root.theme.radius; color: root.theme.surface
        border.color: root.theme.border
        Rectangle {
            id: cover
            anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 14 }
            width: height; radius: 7; color: root.theme.elevated
            Icon { anchors.centerIn: parent; name: "media/music"; iconSize: 48; ink: root.theme.subtle }
            Image {
                anchors.fill: parent
                source: root.visible && root.player ? root.player.trackArtUrl : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: status === Image.Ready
                layer.enabled: visible
                layer.effect: MultiEffect { maskEnabled: true; maskSource: coverMask; maskThresholdMin: 0.5; maskSpreadAtMin: 1.0 }
            }
            Rectangle { id: coverMask; anchors.fill: parent; radius: cover.radius; color: "white"; visible: false; layer.enabled: true; antialiasing: true }
        }
        Item {
            id: details
            anchors { left: cover.right; leftMargin: 22; right: parent.right; rightMargin: 18; top: parent.top; bottom: parent.bottom; topMargin: 14; bottomMargin: 14 }
            Label { id: heading; width: parent.width; text: "NOW PLAYING"; font.pixelSize: 10; color: root.theme.muted }
            Label { id: track; anchors.top: heading.bottom; anchors.topMargin: 8; width: parent.width; text: root.player ? root.player.trackTitle || "Unknown track" : "Nothing playing"; font.pixelSize: 21; font.bold: true }
            Label { id: artist; anchors.top: track.bottom; anchors.topMargin: 6; width: parent.width; text: root.player ? root.player.trackArtist || "Unknown artist" : "Open a media player"; color: root.theme.secondary; font.pixelSize: 13 }
            Label { id: album; anchors.top: artist.bottom; anchors.topMargin: 5; width: parent.width; text: root.player ? root.player.trackAlbum || "" : ""; color: root.theme.muted; font.pixelSize: 11 }
            Item {
                id: controls
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height: 38
                Row {
                    anchors.centerIn: parent; spacing: Math.max(8, (controls.width - 210) / 6)
                    MediaButton {
                        theme: root.theme
                        iconName: "media/shuffle"
                        available: !!root.player && root.player.canControl && root.player.shuffleSupported
                        active: available && root.player.shuffle
                        onClicked: if (available) root.player.shuffle = !root.player.shuffle
                    }
                    MediaButton {
                        theme: root.theme
                        iconName: "media/previous"
                        available: !!root.player && root.player.canControl && root.player.canGoPrevious
                        onClicked: if (available) root.player.previous()
                    }
                    MediaButton {
                        theme: root.theme
                        iconName: root.player && root.player.isPlaying ? "media/pause" : "media/play"
                        primary: true
                        available: !!root.player && root.player.canControl && root.player.canTogglePlaying
                        onClicked: if (available) root.player.togglePlaying()
                    }
                    MediaButton {
                        theme: root.theme
                        iconName: "media/next"
                        available: !!root.player && root.player.canControl && root.player.canGoNext
                        onClicked: if (available) root.player.next()
                    }
                    MediaButton {
                        theme: root.theme
                        iconName: available && root.player.loopState === MprisLoopState.Track ? "media/repeat-one" : "media/repeat"
                        available: !!root.player && root.player.canControl && root.player.loopSupported
                        active: available && root.player.loopState !== MprisLoopState.None
                        onClicked: {
                            if (!available) return
                            const p = root.player
                            p.loopState = p.loopState === MprisLoopState.None ? MprisLoopState.Playlist
                                : p.loopState === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None
                        }
                    }
                }
            }
            Row {
                id: timestamps
                anchors { left: parent.left; right: parent.right; bottom: controls.top; bottomMargin: 6 }
                Label { width: parent.width / 2; text: root.duration > 0 ? root.stamp(root.position) : "—"; color: root.theme.muted; font.pixelSize: 10 }
                Label { width: parent.width / 2; horizontalAlignment: Text.AlignRight; text: root.duration > 0 ? root.stamp(root.duration) : "—"; color: root.theme.muted; font.pixelSize: 10 }
            }
            Level {
                id: seekDisplay
                anchors { left: parent.left; right: parent.right; bottom: timestamps.top }
                theme: root.theme; showHeader: false; available: false; trackThickness: 4
                minimum: 0; maximum: Math.max(1, root.duration)
                current: root.duration > 0 ? Math.min(root.position, root.duration) : 0
            }
            // Level stays display-only. One input owner, no release writes.
            MouseArea {
                id: seekInput
                property bool armed: false
                anchors.fill: seekDisplay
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
    }
    SpectrumCard {
        id: spectrumCard
        values: root.visible && root.spectrumService ? root.spectrumService.values : []
        anchors { left: parent.left; right: parent.right; bottom: lowerRow.top; bottomMargin: 10 }
        theme: root.theme
        height: 58
    }
    Item {
        id: lowerRow
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 72
        Rectangle {
            id: playerCard
            anchors { top: parent.top; bottom: parent.bottom; left: parent.left }
            width: (parent.width - 10) / 2
            color: root.theme.surface; radius: root.theme.radius; border.color: root.theme.border
            Label { anchors { top: parent.top; left: parent.left; margins: 12 }
                text: "ACTIVE PLAYER"; font.pixelSize: 10; color: root.theme.muted }
            Rectangle {
                id: playerIcon
                x: 14; y: 32; width: 28; height: 28; radius: 14; color: root.theme.elevated
                Icon { anchors.centerIn: parent; name: "media/music"; iconSize: 18; ink: root.theme.secondary }
            }
            Column {
                anchors { left: playerIcon.right; leftMargin: 10; right: parent.right; rightMargin: 36; verticalCenter: playerIcon.verticalCenter }
                spacing: 3
                Label { width: parent.width; text: root.player ? root.player.identity : "No player"; font.pixelSize: 13 }
                Label { width: parent.width; text: root.player ? (root.player.isPlaying ? "Playing" : "Not playing") : "No active session"; color: root.theme.muted; font.pixelSize: 10 }
            }
            Icon { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                name: "media/chevron-down"; iconSize: 16; ink: root.theme.secondary
                rotation: root.playerPickerOpen ? 180 : 0
            }
            MouseArea {
                anchors.fill: parent
                enabled: root.media.players.length > 0
                cursorShape: Qt.PointingHandCursor
                onClicked: root.playerPickerOpen = !root.playerPickerOpen
            }
        }
        Rectangle {
            id: volumeCard
            anchors { top: parent.top; bottom: parent.bottom; left: playerCard.right; leftMargin: 10; right: parent.right }
            color: root.theme.surface; radius: root.theme.radius; border.color: root.theme.border
            Label { anchors { top: parent.top; left: parent.left; margins: 12 }
                text: "PLAYER VOLUME"; font.pixelSize: 10; color: root.theme.muted }
            Label { anchors { top: parent.top; right: parent.right; margins: 12 }
                text: root.volumeKnown ? Math.round(root.displayedVolume) + "%" : "—"; font.pixelSize: 11; color: root.theme.secondary }
            Icon { id: volumeIcon; x: 14; y: 37; name: "media/volume"; iconSize: 18; ink: root.theme.secondary }
            Level {
                id: volumeDisplay
                anchors { left: volumeIcon.right; leftMargin: 12; right: parent.right; rightMargin: 14; verticalCenter: volumeIcon.verticalCenter }
                theme: root.theme; showHeader: false; available: false; trackThickness: 4
                current: root.displayedVolume
            }
            MouseArea {
                id: volumeInput
                property bool armed: false
                anchors.fill: volumeDisplay
                enabled: root.volumeAvailable && root.visible
                acceptedButtons: Qt.LeftButton
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                function inside(x, y) { return width > 0 && x >= 0 && x <= width && y >= 0 && y <= height }
                onPressed: mouse => {
                    armed = inside(mouse.x, mouse.y)
                    if (armed) root.changeVolume(mouse.x / width, true)
                }
                onPositionChanged: mouse => {
                    if (!armed) return
                    if (!(mouse.buttons & Qt.LeftButton) || !inside(mouse.x, mouse.y)) { armed = false; return }
                    root.changeVolume(mouse.x / width, false)
                }
                onExited: armed = false
                onReleased: armed = false
                onCanceled: armed = false
                onEnabledChanged: if (!enabled) armed = false
            }
        }
    }
    // In-page picker: no second native popup or keyboard grab.
    Item {
        anchors.fill: parent
        z: 10
        visible: root.playerPickerOpen && root.media.players.length > 0
        MouseArea { anchors.fill: parent; onClicked: root.playerPickerOpen = false }
        Rectangle {
            anchors.left: parent.left
            y: lowerRow.y - height - 6
            width: playerCard.width
            height: Math.min(root.media.players.length * 34 + 12, Math.max(46, lowerRow.y - 6))
            radius: root.theme.radius
            color: root.theme.background
            border.color: root.theme.border
            MouseArea { anchors.fill: parent }
            ListView {
                anchors.fill: parent
                anchors.margins: 6
                clip: true
                model: root.media.players
                delegate: Rectangle {
                    required property var modelData
                    width: ListView.view.width
                    height: 34
                    radius: 6
                    color: pickHit.containsMouse || modelData === root.player ? root.theme.elevated : root.theme.background
                    Label {
                        anchors { left: parent.left; leftMargin: 10; right: parent.right; rightMargin: 30; verticalCenter: parent.verticalCenter }
                        text: modelData.identity || "Media player"
                    }
                    Label {
                        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                        text: modelData === root.player ? "✓" : ""
                    }
                    MouseArea {
                        id: pickHit
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.media.selectPlayer(modelData)
                            root.playerPickerOpen = false
                        }
                    }
                }
            }
        }
    }
    Connections {
        target: root.media
        function onPlayersChanged() { if (!root.media.players.length) root.playerPickerOpen = false }
    }
}
