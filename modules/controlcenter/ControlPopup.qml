import QtQuick
import QtQuick.Controls as C
import "../../components" as Shared
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
PopupWindow {
    id: root
    required property var theme
    visible: false
    grabFocus: true
    color: "transparent"
    implicitWidth: 340
    implicitHeight: content.implicitHeight + 32
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property bool outputAvailable: !!sink && !!sink.audio
    readonly property real outputVolume: outputAvailable ? sink.audio.volume : 0
    readonly property bool outputMuted: outputAvailable && sink.audio.muted
    function toggleOutputMute() {
        if (outputAvailable) sink.audio.muted = !sink.audio.muted
    }
    readonly property bool inputAvailable: !!source && !!source.audio
    readonly property real inputVolume: inputAvailable ? source.audio.volume : 0
    readonly property bool inputMuted: inputAvailable && source.audio.muted
    function toggleInputMute() {
        if (inputAvailable) source.audio.muted = !source.audio.muted
    }
    property bool keepAwake: true
    property bool preferencesReady: false
    property bool requestedKeepAwake: true
    Process {
        id: readPreferences
        command: ["sh", "-c", "f=\"${XDG_STATE_HOME:-$HOME/.local/state}/quickshell/keep-awake\"; if [ ! -e \"$f\" ]; then exit 0; fi; case $(cat \"$f\") in off) exit 10;; on) exit 0;; *) exit 2;; esac"]
        onExited: (code, status) => {
            root.keepAwake = code !== 10
            root.preferencesReady = true
            if (code !== 0 && code !== 10) root.errorText = "Keep Awake settings read failed"
        }
    }
    Process {
        id: writePreferences
        onExited: (code, status) => {
            if (code === 0) root.keepAwake = root.requestedKeepAwake
            else root.errorText = "Keep Awake settings save failed"
        }
    }
    Component.onCompleted: readPreferences.running = true
    function toggleKeepAwake() {
        if (!preferencesReady || writePreferences.running) return
        requestedKeepAwake = !keepAwake
        errorText = ""
        writePreferences.command = ["sh", "-c", "umask 077; d=\"${XDG_STATE_HOME:-$HOME/.local/state}/quickshell\"; mkdir -p \"$d\" && t=$(mktemp \"$d/.keep-awake.XXXXXX\") && { printf '%s\\n' \"$1\" > \"$t\" && mv -f \"$t\" \"$d/keep-awake\" || { rm -f \"$t\"; exit 1; }; }", "sh", requestedKeepAwake ? "on" : "off"]
        writePreferences.running = true
    }
    required property var brightnessService
    readonly property int keyboardLevel: brightnessService.keyboardLevel
    readonly property bool keyboardAvailable: keyboardLevel >= 0 && !brightnessService.keyboardBusy
    readonly property int brightness: brightnessService.brightness
    function setKeyboard(n) { errorText = ""; brightnessService.setKeyboard(n) }
    Connections { target: root.brightnessService; function onFailed(message) { root.errorText = message } }
    readonly property var batteryDevice: UPower.displayDevice

    readonly property bool batteryAvailable:
        !!batteryDevice && batteryDevice.ready
        && batteryDevice.isPresent && batteryDevice.powerSupply
        && batteryDevice.type === UPowerDeviceType.Battery

    readonly property real batteryPercent:
        batteryAvailable
        && Number.isFinite(batteryDevice.percentage)
        && batteryDevice.percentage >= 0
        ? Math.min(100, batteryDevice.percentage * 100) : -1

    readonly property string battery:
        batteryPercent >= 0 ? Math.round(batteryPercent) + "%" : "—"

    readonly property string batteryStatus: {
        if (!batteryAvailable) return "Unavailable"

        switch (batteryDevice.state) {
        case UPowerDeviceState.Charging:
            return "Charging"
        case UPowerDeviceState.Discharging:
        case UPowerDeviceState.PendingDischarge:
            return "Discharging"
        case UPowerDeviceState.FullyCharged:
            return "Full"
        case UPowerDeviceState.PendingCharge:
            return "Not charging"
        case UPowerDeviceState.Empty:
            return "Empty"
        default:
            return "Unknown"
        }
    }
    property string errorText: ""
    PwObjectTracker { objects: [root.sink, root.source].filter(n => n !== null && n !== undefined) }
    property bool wifiPage: false
    property bool bluetoothPage: false
    readonly property bool mainPage: !wifiPage && !bluetoothPage
    onMainPageChanged: if (!mainPage) powerProfileSelector.close()
    readonly property var adapter: Bluetooth.defaultAdapter
    property var scanAdapter: null
    function stopBluetoothScan() {
        if (scanAdapter) scanAdapter.discovering = false
        scanAdapter = null
        scanTimeout.stop()
    }
    function startBluetoothScan() {
        if (!adapter || !adapter.enabled) return
        if (scanAdapter) { stopBluetoothScan(); return }
        if (adapter.discovering) return
        scanAdapter = adapter
        adapter.discovering = true
        scanTimeout.restart()
    }
    Timer { id: scanTimeout; interval: 15000; onTriggered: root.stopBluetoothScan() }
    onBluetoothPageChanged: {
        if (!bluetoothPage) {
            stopBluetoothScan()
            if (root.visible) root.refreshWifi()
        }
    }
    property bool wifiPowered: false
    property bool wifiKnown: false
    property var networks: []
    property string wifiError: ""
    property bool wifiStateFailed: false
    property bool wifiListFailed: false

    readonly property string wifiQueryError:
        wifiStateFailed || wifiListFailed
            ? "Wi-Fi refresh failed"
            : ""
    readonly property var connectedNetwork: networks.find(n => n.connected)
    function refreshWifi() {
        if (!wifiState.running) wifiState.running = true
        if (!wifiList.running) wifiList.running = true
    }
    function wifiAction(args) {
        if (wifiCommand.running) return
        wifiError = ""
        wifiCommand.command = ["connmanctl"].concat(args)
        wifiCommand.running = true
    }
    Process {
        id: wifiState
        command: ["connmanctl", "technologies"]
        stdout: StdioCollector { id: wifiStateOutput }
        stderr: StdioCollector { id: wifiStateError }

        onExited: (code, status) => {
            root.wifiStateFailed = code !== 0 || /Error/i.test(wifiStateError.text)
            if (root.wifiStateFailed) return

            const block = wifiStateOutput.text.split("/net/connman/technology/wifi")[1]
            root.wifiKnown = !!block
            root.wifiPowered = !!block && /Powered = True/.test(block.split("/net/connman/technology/")[0])
        }
    }

    Process {
        id: wifiList
        command: ["connmanctl", "services"]
        stdout: StdioCollector { id: wifiListOutput }
        stderr: StdioCollector { id: wifiListError }

        onExited: (code, status) => {
            root.wifiListFailed = code !== 0 || /Error/i.test(wifiListError.text)
            if (root.wifiListFailed) return

            const result = []
            for (const line of wifiListOutput.text.split("\n")) {
                const m = line.match(/^(.{3})\s+(.*?)\s+(wifi_\S+)\s*$/)
                if (m) result.push({name: m[2] || "Hidden network", service: m[3], connected: /[OR]/.test(m[1]), saved: m[1].includes("*"), secured: !m[3].endsWith("_none")})
            }
            root.networks = result
        }
    }
    Process { id: wifiCommand; stderr: StdioCollector { id: wifiStderr } onExited: (code, status) => {
        if (code !== 0 || /Error/i.test(wifiStderr.text)) root.wifiError = wifiStderr.text.trim() || "Wi-Fi operation failed"
        root.refreshWifi()
    } }
    Timer {
        interval: root.wifiPage ? 3000 : 5000
        repeat: true
        running: root.visible && !root.bluetoothPage
        onTriggered: root.refreshWifi()
    }
    onVisibleChanged: {
        powerProfileSelector.close()
        if (visible) { wifiPage = false; bluetoothPage = false; root.brightnessService.refreshKeyboard(false); refreshWifi(); body.opacity = 0; appear.restart();  }
        else { bluetoothPage = false; stopBluetoothScan() }
    }
    NumberAnimation { id: appear; target: body; property: "opacity"; from: 0; to: 1; duration: root.theme.animationDuration }
    component Label: Text { color: root.theme.foreground; font.family: root.theme.fontFamily; font.pixelSize: 12 }
    Rectangle {
        id: body
        focus: true
        Keys.onEscapePressed: event => { root.visible = false; event.accepted = true }
        anchors.fill: parent; radius: 16; color: root.theme.background; border.color: root.theme.border
        Column {
            id: content; x: 16; y: 16; width: parent.width-32; spacing: 12
            Label { visible: root.mainPage; text: "CONTROL CENTER"; color: root.theme.muted }
            Row {
                visible: root.mainPage; width: parent.width; spacing: 8
            Rectangle {
                width: (parent.width-8)/2; height: 62; radius: 12; color: wifiTileMouse.containsMouse ? root.theme.elevated : root.theme.surface
                Label { x: 12; y: 10; text: "󰤨"; font.family: root.theme.monoFamily; font.pixelSize: 18 }
                Label { x: 36; y: 12; text: "Wi-Fi" }
                Label { x: 12; y: 36; color: root.theme.muted; text: root.wifiQueryError !== "" ? "Status unavailable" : root.connectedNetwork ? root.connectedNetwork.name : root.wifiPowered ? "Not connected" : "Disabled"; width: parent.width-52; elide: Text.ElideRight }
                Label { anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; text: ""; font.family: root.theme.monoFamily }
                MouseArea { id: wifiTileMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { root.wifiPage = true; root.refreshWifi() } }
            }
                Rectangle {
                    width: (parent.width-8)/2; height: 62; radius: 12; color: bluetoothTileMouse.containsMouse ? root.theme.elevated : root.theme.surface
                    Label { x: 12; y: 10; text: "󰂯"; font.family: root.theme.monoFamily; font.pixelSize: 18 }
                    Label { x: 36; y: 12; text: "Bluetooth" }
                    Label { x: 12; y: 36; width: parent.width-24; elide: Text.ElideRight; color: root.theme.muted; text: !root.adapter ? "Unavailable" : root.adapter.enabled ? "Enabled" : "Disabled" }
                    Label { anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; text: ""; font.family: root.theme.monoFamily }
                    MouseArea { id: bluetoothTileMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.bluetoothPage = true }
                }
            }
            Column {
                visible: !root.mainPage; width: parent.width; spacing: 12
                Row {
                    width: parent.width; spacing: 10
                    Rectangle {
                        width: 32; height: 32; radius: 10; color: backMouse.containsMouse ? root.theme.elevated : root.theme.surface
                        Label { anchors.centerIn: parent; text: "‹"; font.pixelSize: 24 }
                        MouseArea { id: backMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { root.wifiPage = false; root.bluetoothPage = false } }
                    }
                    Label { anchors.verticalCenter: parent.verticalCenter; text: root.wifiPage ? "Wi-Fi" : "Bluetooth"; font.pixelSize: 15; font.bold: true }
                }
                DeviceRow { theme: root.theme; width: parent.width; glyph: root.wifiPage ? "󰤨" : "󰂯"; caption: root.wifiPage ? "Wi-Fi" : "Bluetooth"; detail: available ? (active ? "Enabled" : "Disabled") : "Unavailable"; available: root.wifiPage ? root.wifiKnown : !!root.adapter; active: root.wifiPage ? root.wifiPowered : !!root.adapter && root.adapter.enabled; trailing: active ? "ON" : "OFF"; onClicked: { if (root.wifiPage) root.wifiAction([root.wifiPowered ? "disable" : "enable", "wifi"]); else if (root.adapter) { root.stopBluetoothScan(); root.adapter.enabled = !root.adapter.enabled } } }
                Row {
                    visible: root.wifiPage ? root.wifiPowered : !!root.adapter && root.adapter.enabled; width: parent.width; spacing: 8
                    Label { width: parent.width - 40; anchors.verticalCenter: parent.verticalCenter; color: root.theme.muted; text: root.wifiPage ? "NETWORKS" : "DEVICES" }
                    Rectangle {
                        id: scanButton
                        readonly property bool scanning: root.wifiPage ? wifiCommand.running && wifiCommand.command[1] === "scan" : !!root.adapter && root.adapter.discovering
                        width: 32; height: 30; radius: 10; color: scanMouse.containsMouse ? root.theme.elevated : root.theme.surface
                        Label { anchors.centerIn: parent; visible: !scanButton.scanning; text: "↻"; font.pixelSize: 18 }
                        Row {
                            anchors.centerIn: parent; spacing: 3
                            visible: scanButton.scanning
                            Repeater {
                                model: 3
                                Rectangle {
                                    id: dot
                                    required property int index
                                    width: 4; height: 4; radius: 2; color: root.theme.foreground
                                    opacity: 0.25
                                    SequentialAnimation on opacity {
                                        running: root.visible && scanButton.visible && scanButton.scanning
                                        loops: Animation.Infinite
                                        PauseAnimation { duration: dot.index * 150 }
                                        NumberAnimation { from: 0.25; to: 1; duration: 250 }
                                        NumberAnimation { from: 1; to: 0.25; duration: 350 }
                                        PauseAnimation { duration: 600 - dot.index * 150 }
                                    }
                                }
                            }
                        }
                        MouseArea { id: scanMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { if (root.wifiPage) root.wifiAction(["scan", "wifi"]); else root.startBluetoothScan() } }
                    }
                }
                ListView {
                    visible: root.bluetoothPage && !!root.adapter && root.adapter.enabled; width: parent.width; height: visible ? Math.min(contentHeight, 280) : 0; clip: true; spacing: 6
                    model: visible ? root.adapter.devices : null
                    delegate: DeviceRow {
                        required property var modelData
                        theme: root.theme; width: ListView.view.width; glyph: "󰂯"; caption: modelData.name || modelData.address; active: modelData.connected
                        detail: (modelData.pairing ? "Pairing…" : modelData.state === BluetoothDeviceState.Connecting ? "Connecting…" : modelData.state === BluetoothDeviceState.Disconnecting ? "Disconnecting…" : modelData.connected ? "Connected" : modelData.paired ? "Paired" : "Not paired") + (modelData.batteryAvailable ? " · " + Math.round(modelData.battery * 100) + "%" : "")
                        trailing: ""
                        onClicked: { if (modelData.pairing || modelData.state === BluetoothDeviceState.Connecting || modelData.state === BluetoothDeviceState.Disconnecting) return; if (modelData.connected) modelData.disconnect(); else if (modelData.paired) modelData.connect(); else modelData.pair() }
                    }
                }
                ListView {
                    visible: root.wifiPage && root.wifiPowered; width: parent.width; height: visible ? Math.min(contentHeight, 280) : 0; clip: true; spacing: 6; model: visible ? root.networks : []
                    delegate: DeviceRow {
                        required property var modelData
                        theme: root.theme; width: ListView.view.width; glyph: "󰤨"; caption: modelData.name; active: modelData.connected; detail: active ? "Connected" : modelData.saved ? "Saved" : modelData.secured ? "Secured" : "Open network"; trailing: !active && modelData.secured ? "󰌾" : ""
                        onClicked: { if (!modelData.connected && modelData.secured && !modelData.saved) { root.wifiError = "New secured network: use connmanctl agent in terminal"; return } root.wifiAction([modelData.connected ? "disconnect" : "connect", modelData.service]) }
                    }
                }
                Label { visible: root.wifiPage && (root.wifiError !== "" || root.wifiQueryError !== ""); width: parent.width; wrapMode: Text.Wrap; text: [root.wifiError, root.wifiQueryError].filter(Boolean).join("\n"); color: root.theme.muted }
            }
            Rectangle {
                visible: root.mainPage; width: parent.width; height: levels.implicitHeight + 24; radius: 12; color: root.theme.surface
                Column {
                    id: levels; x: 12; y: 12; width: parent.width-24; spacing: 10
                    Shared.Level { theme: root.theme; caption: "Volume"; glyph: root.outputMuted ? "󰖁" : "󰕾"; available: root.outputAvailable; current: root.outputVolume * 100; muteControl: true; muted: root.outputMuted; onToggleMute: root.toggleOutputMute(); onCommit: amount => { if (available) root.sink.audio.volume = amount/100 } }
                    Shared.Level {
                        theme: root.theme
                        caption: "Microphone"
                        glyph: root.inputMuted ? "󰍭" : "󰍬"
                        available: root.inputAvailable
                        current: root.inputVolume * 100
                        muteControl: true
                        muted: root.inputMuted
                        onToggleMute: root.toggleInputMute()
                        onCommit: amount => { if (available) root.source.audio.volume = amount/100 }
                    }
                    Shared.Level { theme: root.theme; caption: "Brightness"; glyph: "󰃠"; minimum: 5; current: root.brightness; available: root.brightness >= 0 && !root.brightnessService.brightnessBusy; onCommit: amount => { root.errorText = ""; root.brightnessService.setBrightness(amount) } }
                }
            }
            Rectangle {
                visible: root.mainPage; width: parent.width; height: 76; radius: 12; color: root.theme.surface
                Column { x: 12; y: 10; width: parent.width - 24; spacing: 8
                    Label { text: "󰌌  Keyboard backlight" }
                    Row { width: parent.width; spacing: 6
                        Repeater { model: 4; delegate: Rectangle {
                            required property int index
                            width: (parent.width - 18)/4; height: 28; radius: 8; color: root.keyboardLevel === index ? root.theme.foreground : root.theme.background
                            Label { anchors.centerIn: parent; text: String(index); color: root.keyboardLevel === index ? root.theme.background : root.theme.muted }
                            MouseArea { anchors.fill: parent; enabled: root.keyboardAvailable; cursorShape: Qt.PointingHandCursor; onClicked: root.setKeyboard(index) }
                        } }
                    }
                }
            }
            DeviceRow { visible: root.mainPage; theme: root.theme; width: parent.width; glyph: "󰅶"; caption: "Keep Awake"; detail: root.keepAwake ? "Idle inhibition requested" : "Normal idle behavior"; active: root.keepAwake; trailing: active ? "ON" : "OFF"; onClicked: root.toggleKeepAwake() }
            PowerProfileSelector {
                id: powerProfileSelector
                visible: root.mainPage
                width: parent.width
                theme: root.theme
                battery: root.battery
                batteryStatus: root.batteryStatus
            }
            Label { visible: root.errorText !== ""; text: root.errorText; color: root.theme.muted }
        }
    }
}
