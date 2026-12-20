//@ pragma UseQApplication
import QtQuick
import Quickshell
import "theme"
import "services"
import "modules/bar"
import "modules/notifications"
import "modules/osd"
import "modules/powermenu"
import "modules/windowmenu"
import Quickshell.Io
ShellRoot {
    SystemEventService { id: systemEvents; active: true }
    TrayService { id: trayState; niri: niriService }
    Theme { id: palette }
    Niri { id: niriService }
    Media { id: mediaService }
    AudioSpectrumService {
        id: graphiteSpectrumService
        active: bars.instances.some(bar => bar.spectrumRequested)
    }
    SystemMonitor { id: systemMonitor; diagnostics: false; active: true }
    NotificationService { id: notificationService; niri: niriService }
    SystemNotificationTransport { id: systemNotifications; notifications: notificationService }
    TimerService {
        id: countdownService
        transport: systemNotifications
    }
    BatteryEventBridge { detector: systemEvents; transport: systemNotifications }
    BluetoothEventBridge { detector: systemEvents; transport: systemNotifications }
    NotificationOverlay { id: notificationOverlay; theme: palette; service: notificationService }
    BrightnessService { id: brightnessState }
    Osd {
        brightnessService: brightnessState
        suppressed: bars.instances.some(bar => bar.controlCenterVisible)
        theme: palette
        notificationOffset: notificationOverlay.visible ? notificationOverlay.implicitHeight + 8 : 0
    }
    PowerMenu { id: powerMenu; theme: palette }
    WindowMenu { id: windowMenu; theme: palette; niri: niriService }
    IpcHandler {
        target: "graphiteWindow"
        function toggle(): void {
            if (windowMenu.visible) { windowMenu.closeMenu(); return }
            if (powerMenu.visible || !niriService.connected) return
            const w = niriService.focusedWindow
            if (!w) return
            const ws = niriService.workspaces.find(x => x.id === w.workspace_id)
            const targetScreen = ws ? Quickshell.screens.find(x => x.name === ws.output) : null
            if (!targetScreen) return
            for (const bar of bars.instances) bar.closePopups()
            windowMenu.openMenu(w, targetScreen, niriService.application)
        }
    }
    IpcHandler {
        target: "graphitePower"
        function toggle(): void {
            windowMenu.closeMenu(true)
            if (powerMenu.visible) powerMenu.closeMenu()
            else {
                for (const bar of bars.instances) bar.closePopups()
                powerMenu.openMenu(Quickshell.screens[0])
            }
        }
        function contextualClose(): void {
            if (windowMenu.visible && !windowMenu.closing) { windowMenu.closeTarget(); return }
            if (powerMenu.visible) {
                powerMenu.closeMenu()
                return
            }
            if (!focusedWindowQuery.running)
                focusedWindowQuery.running = true
        }
    }
    Process {
        id: focusedWindowQuery
        command: ["niri", "msg", "--json", "focused-window"]
        stdout: StdioCollector { id: focusedWindowOutput }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0 || powerMenu.visible) return
            try {
                const window = JSON.parse(focusedWindowOutput.text)
                if (window === null) {
                    for (const bar of bars.instances) bar.closePopups()
                    powerMenu.openMenu(Quickshell.screens[0])
                } else if (window && Number.isInteger(window.id)) {
                    Quickshell.execDetached(["niri", "msg", "action", "close-window", "--id", String(window.id)])
                }
            } catch (error) {
                console.warn("Power Menu IPC:", error)
            }
        }
    }
    Variants {
        id: bars
        model: Quickshell.screens
        Bar {
            required property var modelData
            screen: modelData
            theme: palette
            niri: niriService
            media: mediaService
            spectrumService: graphiteSpectrumService
            timerService: countdownService
            notifications: notificationService
            trayService: trayState
            brightnessService: brightnessState
            monitor: systemMonitor
            onPowerRequested: {
                windowMenu.closeMenu(true)
                if (powerMenu.visible) powerMenu.closeMenu()
                else {
                    for (const bar of bars.instances) bar.closePopups()
                    powerMenu.openMenu(modelData)
                }
            }
        }
    }
}
