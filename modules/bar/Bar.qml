import QtQuick
import Quickshell
import Quickshell.Io
import "../../components"
import "../media"
import "../controlcenter"
import "../dashboard"
import "../tray"
import Quickshell.Wayland
import Quickshell.Wayland._IdleInhibitor as Idle
PanelWindow {
    id: root
    signal powerRequested()
    required property var brightnessService
    required property var trayService
    required property var theme
    required property var niri
    required property var media
    property var spectrumService: null
    property var timerService: null
    readonly property bool spectrumRequested: dashboardPopup.spectrumRequested
    required property var notifications
    required property var monitor
    readonly property bool controlCenterVisible: controlPopup.visible
    readonly property var spaces: niri.workspaces.filter(w => w.output === screen.name).sort((a,b) => a.idx-b.idx)
    anchors { top: true; left: true; right: true }
    margins { top: 8; left: 8; right: 8 }
    implicitHeight: theme.barHeight
    exclusiveZone: theme.barHeight
    color: "transparent"
    property bool trayFocusRelease: false
    function releaseTrayFocus() {
        if (popupController.activePopup !== "") return
        trayFocusRelease = true
        trayFocusReset.restart()
    }
    Timer {
        id: trayFocusReset
        interval: 150
        onTriggered: root.trayFocusRelease = false
    }
    WlrLayershell.keyboardFocus: popupController.activePopup !== "" ? WlrKeyboardFocus.Exclusive : trayFocusRelease ? WlrKeyboardFocus.None : WlrKeyboardFocus.OnDemand
    Item {
        id: keyboardTarget
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: event => {
            root.closePopups()
            event.accepted = true
        }
    }
    Connections {
        target: popupController
        function onActivePopupChanged() {
            if (popupController.activePopup !== "")
                Qt.callLater(function() { keyboardTarget.forceActiveFocus() })
        }
    }
    Shortcut { sequence: "Escape"; context: Qt.ApplicationShortcut; enabled: popupController.activePopup !== ""; onActivated: root.closePopups() }
    MouseArea { anchors.fill: parent; z: -1; enabled: popupController.activePopup !== ""; onClicked: root.closePopups() }
    readonly property string activeWorkspaceKey: spaces.filter(w => w.is_active).map(w => String(w.id)).join(",")
    ListModel { id: workspaceIndicators }
    function syncWorkspaceIndicators() {
        const desired = root.spaces
        for (let i = workspaceIndicators.count - 1; i >= 0; --i) {
            if (!desired.some(w => String(w.id) === workspaceIndicators.get(i).workspaceKey))
                workspaceIndicators.remove(i)
        }
        for (let i = 0; i < desired.length; ++i) {
            const w = desired[i]
            const key = String(w.id)
            let j = i
            while (j < workspaceIndicators.count && workspaceIndicators.get(j).workspaceKey !== key) ++j
            if (j === workspaceIndicators.count) {
                workspaceIndicators.insert(i, {workspaceKey: key, workspaceIndex: w.idx, workspaceActive: w.is_active})
            } else {
                if (j !== i) workspaceIndicators.move(j, i, 1)
                const row = workspaceIndicators.get(i)
                if (row.workspaceIndex !== w.idx) workspaceIndicators.setProperty(i, "workspaceIndex", w.idx)
                if (row.workspaceActive !== w.is_active) workspaceIndicators.setProperty(i, "workspaceActive", w.is_active)
            }
        }
    }
    onSpacesChanged: Qt.callLater(root.syncWorkspaceIndicators)
    Component.onCompleted: Qt.callLater(root.syncWorkspaceIndicators)
    onActiveWorkspaceKeyChanged: root.closePopups()
    function closePopups() { if (popupController) popupController.close() }
    PopupController {
        id: popupController
        trayWindow: trayPopup
        mediaPopup: musicPopup
        controlWindow: controlPopup
        dashboardWindow: dashboardPopup
    }
    function stepWorkspace(delta) {
        const i = spaces.findIndex(w => w.is_active)
        const target = spaces[i + delta]
        if (i >= 0 && target) niri.focusWorkspace(target.idx)
    }
    readonly property string battery: controlPopup.battery
    property string network: "—"
    readonly property string volume: controlPopup.outputAvailable ? (controlPopup.outputMuted ? "Muted" : Math.round(controlPopup.outputVolume * 100) + "%") : "—"
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Process {
    id: launcher
    command: [Quickshell.env("HOME") + "/.local/bin/graphite-launcher"]
    }
    Process {
        id: net
        command: ["connmanctl", "state"]
        stdout: StdioCollector {
            onStreamFinished: {
                const match = text.match(/^\s*State\s*=\s*(\S+)\s*$/m)
                root.network = match ? match[1] : "—"
            }
        }
    }
    Timer {
        interval: 5000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            if (!net.running) net.running = true
        }
    }
    component Label: Text {
        color: root.theme.foreground
        font.family: root.theme.fontFamily
        font.pixelSize: 12
    }
    Row {
        anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
        spacing: root.theme.spacing
        Pill {
            theme: root.theme; interactive: true
            onClicked: { root.closePopups(); launcher.running = true }
            content: Label { text: "󰣇"; font.family: root.theme.monoFamily; color: root.theme.accent; font.pixelSize: 18 }
        }
        Pill {
            theme: root.theme
            content: Item {
                implicitWidth: indicators.implicitWidth
                implicitHeight: root.theme.barHeight - 2
                Row {
                    id: indicators
                    anchors.centerIn: parent
                    spacing: 6
                    Repeater {
                        model: workspaceIndicators
                        delegate: Item {
                            required property string workspaceKey
                            required property int workspaceIndex
                            required property bool workspaceActive
                            width: workspaceActive ? 26 : 12
                            height: 26
                            Behavior on width { NumberAnimation { duration: 200 } }
                            Rectangle {
                                anchors.centerIn: parent
                                width: parent.width - 4; height: 7; radius: 4
                                color: workspaceActive ? root.theme.foreground : root.niri.windows.some(w => String(w.workspace_id) === workspaceKey) ? root.theme.muted : root.theme.subtle
                                Behavior on color { ColorAnimation { duration: 200 } }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { root.closePopups(); root.niri.focusWorkspace(workspaceIndex) }
                                onWheel: wheel => root.stepWorkspace(wheel.angleDelta.y > 0 ? -1 : 1)
                            }
                        }
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.NoButton
                    onWheel: wheel => root.stepWorkspace(wheel.angleDelta.y > 0 ? -1 : 1)
                }
            }
        }
        Pill { theme: root.theme; interactive: true; onClicked: root.closePopups(); content: Label { text: root.niri.connected ? root.niri.application : "Niri"; width: Math.min(implicitWidth, 100); elide: Text.ElideRight } }
    }
    Pill {
        anchors.centerIn: parent; theme: root.theme; interactive: true; onClicked: popupController.toggle("dashboard")
        content: [
            Label { text: Qt.formatDateTime(clock.date, "ddd, dd MMM HH:mm") },
            Row {
                visible: root.notifications.dnd || root.notifications.unread > 0
                spacing: 4
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.notifications.dnd ? "󰂛" : "󰂚"
                    font.family: root.theme.monoFamily
                    font.pixelSize: 13
                    color: root.notifications.dnd ? root.theme.muted : root.theme.secondary
                }
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.notifications.unread > 0
                    text: String(root.notifications.unread)
                }
            }
        ]
    }
    Row {
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        spacing: root.theme.spacing
        Pill {
            theme: root.theme; interactive: true
            onClicked: { root.closePopups(); root.niri.switchLayout() }
            content: Label { text: ["EN", "UA", "RU"][root.niri.layoutIndex] || "—" }
        }
        Tray {
            id: trayPill
            theme: root.theme
            service: root.trayService
            hostWindow: root
            popupOpen: trayPopup.visible
            onReleaseFocus: root.releaseTrayFocus()
            onTogglePopup: {
                if (!trayPopup.visible) {
                    trayPopup.sessionCapacity = Math.max(1, root.trayService.items.length)
                    trayPopup.sessionAnchorX = Math.max(0, trayPill.x + trayPill.parent.x + trayPill.width - trayPopup.implicitWidth)

                }
                popupController.toggle("tray")
            }
            onActivating: root.closePopups()
        }
        Pill {
            id: musicPill
            theme: root.theme; interactive: true
            onClicked: popupController.toggle("media")
            content: Label { text: root.media.player && root.media.player.isPlaying ? "󰏤" : "󰎆"; font.family: root.theme.monoFamily; color: root.media.player && root.media.player.isPlaying ? root.theme.foreground : root.theme.muted }
        }
        Rectangle {
            id: controlPill
            width: controlIndicators.implicitWidth + 24
            height: root.theme.barHeight
            radius: root.theme.radius
            color: controlPopup.visible ? root.theme.elevated : controlMouse.containsMouse ? root.theme.surface : root.theme.background
            border.width: 1
            border.color: controlPopup.visible ? root.theme.subtle : root.theme.border
            Behavior on color { ColorAnimation { duration: 180 } }
            Behavior on border.color { ColorAnimation { duration: 180 } }
            Row {
                id: controlIndicators
                anchors.centerIn: parent
                spacing: 0
                StatusIcon { anchors.verticalCenter: parent.verticalCenter; kind: "wifi"; value: root.network; tint: root.theme.secondary }
                Item { width: 10; height: 1 }
                StatusIcon { anchors.verticalCenter: parent.verticalCenter; kind: "volume"; value: root.volume; tint: root.theme.secondary }
                Item { width: 10; height: 1 }
                StatusIcon { anchors.verticalCenter: parent.verticalCenter; kind: "battery"; value: root.battery; tint: root.theme.secondary }
                Item { width: 5; height: 1 }
                Label { anchors.verticalCenter: parent.verticalCenter; text: root.battery; font.family: root.theme.monoFamily }
            }
            MouseArea {
                id: controlMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: popupController.toggle("control")
            }
        }
        Pill { theme: root.theme; interactive: true; onClicked: root.powerRequested(); content: Label { text: "󰐥"; font.family: root.theme.monoFamily } }
    }
    TrayPopup {
        id: trayPopup
        theme: root.theme
        service: root.trayService
        anchor.window: root
        property int sessionAnchorX: 0
        anchor.rect.x: sessionAnchorX

        anchor.rect.y: root.theme.barHeight + 8
        onActivating: root.closePopups()
    }
    DashboardPopup {
        id: dashboardPopup
        spectrumService: root.spectrumService
        timerService: root.timerService
        monitor: root.monitor
        notifications: root.notifications
        theme: root.theme
        media: root.media
        anchor.window: root
        anchor.rect.x: Math.max(0, (root.width - implicitWidth) / 2)
        anchor.rect.y: root.theme.barHeight + 8
    }
    Idle.IdleInhibitor { window: root; enabled: controlPopup.keepAwake }
    ControlPopup {
        id: controlPopup
        brightnessService: root.brightnessService
        theme: root.theme
        anchor.window: root
        anchor.rect.x: Math.max(0, controlPill.x + controlPill.parent.x + controlPill.width - implicitWidth)
        anchor.rect.y: root.theme.barHeight + 8
    }
    MediaPopup {
        id: musicPopup
        theme: root.theme; media: root.media
        anchor.window: root
        anchor.rect.x: musicPill.x + musicPill.parent.x + musicPill.width - implicitWidth
        anchor.rect.y: root.theme.barHeight + 8
    }
}
