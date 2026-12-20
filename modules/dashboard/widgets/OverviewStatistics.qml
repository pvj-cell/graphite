import QtQuick

Column {
    id: root
    required property var theme
    required property var monitor
    spacing: 8
    function percent(v) { return v >= 0 && isFinite(v) ? Math.round(v) + "%" : "—" }
    function gib(v) { return (v / 1073741824).toFixed(1) }
    function rate(v) {
        if (v < 0 || !isFinite(v)) return "—"
        if (v >= 1048576) return (v / 1048576).toFixed(1) + " MiB/s"
        if (v >= 1024) return (v / 1024).toFixed(1) + " KiB/s"
        return Math.round(v) + " B/s"
    }
    readonly property real ramPercent: monitor.ramTotal > 0 && monitor.ramUsed >= 0 ? 100 * monitor.ramUsed / monitor.ramTotal : -1
    component Metric: Column {
        required property string label
        required property string valueText
        required property real value
        property real displayedPercent: 0
        function updatePercent() {
            if (isFinite(value) && value >= 0) displayedPercent = Math.min(100, value)
        }
        onValueChanged: updatePercent()
        Component.onCompleted: updatePercent()
        Behavior on displayedPercent { NumberAnimation { duration: 400; easing.type: Easing.InOutCubic } }
        width: parent.width
        spacing: 2
        Item {
            width: parent.width; height: 13
            Text { anchors.left: parent.left; text: parent.parent.label; color: root.theme.secondary; font.family: root.theme.monoFamily; font.pixelSize: 11 }
            Text { anchors.right: parent.right; text: parent.parent.valueText; color: root.theme.foreground; font.family: root.theme.monoFamily; font.pixelSize: 11 }
        }
        Rectangle {
            width: parent.width; height: 3; radius: 1.5; color: root.theme.border
            Rectangle { width: parent.width * parent.parent.displayedPercent / 100; height: parent.height; radius: 1.5; color: root.theme.secondary }
        }
    }
    Rectangle {
        width: root.width; height: 66; radius: root.theme.radius; color: root.theme.surface
        border.color: root.theme.border
        border.width: 1
        Column {
            anchors { fill: parent; margins: 9 }
            spacing: 3
            Text { text: "System"; color: root.theme.foreground; font.family: root.theme.monoFamily; font.pixelSize: 13 }
            Text { text: "Artix Linux"; color: root.theme.secondary; font.family: root.theme.monoFamily; font.pixelSize: 11 }
            Text { text: "Niri · Wayland · runit"; color: root.theme.muted; font.family: root.theme.monoFamily; font.pixelSize: 10 }
        }
    }
    Rectangle {
        id: resourcesCard
        width: root.width; height: systemContent.implicitHeight + 18; radius: root.theme.radius; color: root.theme.surface
        border.color: root.theme.border
        border.width: 1
        Column {
            id: systemContent
            x: 10; y: 9; width: parent.width - 20; spacing: 12
            Text { text: "Resources"; color: root.theme.foreground; font.family: root.theme.monoFamily; font.pixelSize: 13 }
            Metric { label: "CPU"; value: root.monitor.cpuPercent; valueText: root.percent(value) }
            Metric { label: "RAM"; value: root.ramPercent; valueText: value >= 0 ? root.gib(root.monitor.ramUsed) + "/" + root.gib(root.monitor.ramTotal) + " GiB" : "—" }
            Metric { label: "Disk"; value: root.monitor.diskPercent; valueText: root.percent(value) }
            Metric { label: "Battery"; value: root.monitor.batteryPercent; valueText: root.percent(value) }
            Item {
                width: parent.width; height: 16
                Text { text: "CPU Temp"; color: root.theme.secondary; font.family: root.theme.monoFamily; font.pixelSize: 11 }
                Text { anchors.right: parent.right; text: root.monitor.cpuTemperature >= 0 ? Math.round(root.monitor.cpuTemperature) + "°C" : "—"; color: root.theme.foreground; font.family: root.theme.monoFamily; font.pixelSize: 11 }
            }
        }
    }
    Rectangle {
        width: root.width; height: Math.max(networkContent.implicitHeight + 18, root.height - resourcesCard.height - 66 - 2 * root.spacing); radius: root.theme.radius; color: root.theme.surface
        border.color: root.theme.border
        border.width: 1
        Column {
            id: networkContent
            x: 10; y: 9; width: parent.width - 20; spacing: 4
            Text { text: "Network"; color: root.theme.foreground; font.family: root.theme.monoFamily; font.pixelSize: 13 }
            Text { width: parent.width; elide: Text.ElideRight; text: root.monitor.networkInterface || "No default route"; color: root.theme.muted; font.family: root.theme.monoFamily; font.pixelSize: 11 }
            Item {
                width: parent.width; height: 15
                Text { text: "↓ Down"; color: root.theme.secondary; font.family: root.theme.monoFamily; font.pixelSize: 11 }
                Text { anchors.right: parent.right; text: root.rate(root.monitor.downloadRate); color: root.theme.foreground; font.family: root.theme.monoFamily; font.pixelSize: 11 }
            }
            Item {
                width: parent.width; height: 15
                Text { text: "↑ Up"; color: root.theme.secondary; font.family: root.theme.monoFamily; font.pixelSize: 11 }
                Text { anchors.right: parent.right; text: root.rate(root.monitor.uploadRate); color: root.theme.foreground; font.family: root.theme.monoFamily; font.pixelSize: 11 }
            }
        }
    }
}
