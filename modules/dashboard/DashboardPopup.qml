import QtQuick
import Quickshell
import Quickshell.Io
import "widgets"
import "../notifications"
PopupWindow {
    id: root
    required property var theme
    required property var media
    property var spectrumService: null
    readonly property bool spectrumRequested: root.visible && root.page === 1 && mediaPage.spectrumRequested
    required property var notifications
    required property var monitor
    Connections {
        target: root.notifications
        function onOpeningApplication() { root.visible = false }
    }
    onPageChanged: updateViewing()
    function updateViewing() { notifications.viewing = visible && page === 3; if (notifications.viewing) notifications.markRead() }
    visible: false
    grabFocus: true
    implicitWidth: 760
    implicitHeight: 460
    color: "transparent"
    readonly property int contentMargin: 14
    property int page: 0
    property string uptime: "—"
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Process {
        id: uptimeProcess
        command: ["cat", "/proc/uptime"]
        stdout: StdioCollector {
            onStreamFinished: {
                const seconds = Number(text.trim().split(/\s+/)[0])
                if (Number.isFinite(seconds)) {
                    const m = Math.floor(seconds / 60)
                    root.uptime = (m >= 1440 ? Math.floor(m / 1440) + "d " : "") + Math.floor(m % 1440 / 60) + "h " + m % 60 + "m"
                }
            }
        }
    }
    Timer { interval: 30000; repeat: true; running: root.visible; onTriggered: if (!uptimeProcess.running) uptimeProcess.running = true }
    onVisibleChanged: {
        updateViewing()
        if (visible) {
        page = 0
        calendar.reset()
        if (!uptimeProcess.running) uptimeProcess.running = true
        body.opacity = 0
        appear.restart()
        }
    }
    NumberAnimation { id: appear; target: body; property: "opacity"; from: 0; to: 1; duration: root.theme.animationDuration }
    Rectangle {
        id: body
        anchors.fill: parent
        color: root.theme.background
        radius: root.theme.radius
        border.color: root.theme.border
        DashboardNavigation { id: nav; anchors { top: parent.top; left: parent.left; right: parent.right; margins: 14 }
         theme: root.theme; current: root.page; onSelected: index => root.page = index }
        Rectangle { id: line; anchors { top: nav.bottom; topMargin: 10; left: parent.left; right: parent.right; leftMargin: 14; rightMargin: 14 }
         height: 1; color: root.theme.border }
        Item {
            anchors { top: line.bottom; topMargin: root.contentMargin; bottom: parent.bottom; bottomMargin: root.contentMargin; left: parent.left; right: parent.right; leftMargin: root.contentMargin; rightMargin: root.contentMargin }
            visible: root.page === 0
            OverviewStatistics {
                id: overviewStats
                width: 195; height: parent.height
                theme: root.theme; monitor: root.monitor
            }
            CalendarWidget {
                id: calendar
                theme: root.theme; today: clock.date; uptime: root.uptime
                photoSource: "file://" + Quickshell.env("HOME") + "/.local/share/graphite/personal/overview.jpg"
                width: 250; height: parent.height - 66
                anchors.left: overviewStats.right; anchors.leftMargin: 10
            }
            Rectangle {
                width: calendar.width; height: 56; anchors.left: calendar.left; anchors.bottom: parent.bottom
                radius: root.theme.radius; color: root.theme.surface
                Row {
                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8
                    Canvas {
                        id: bellIcon
                        width: 20; height: 20
                        anchors.verticalCenter: parent.verticalCenter
                        property color ink: root.notifications.unread > 0 ? root.theme.foreground : root.theme.muted
                        onInkChanged: requestPaint()
                        onPaint: {
                            const c = getContext("2d")
                            c.clearRect(0, 0, width, height)
                            c.strokeStyle = ink
                            c.lineWidth = 1.5
                            c.lineCap = "round"
                            c.lineJoin = "round"
                            c.beginPath()
                            c.moveTo(3, 15); c.lineTo(5, 12); c.lineTo(5, 8)
                            c.bezierCurveTo(5, 1, 15, 1, 15, 8)
                            c.lineTo(15, 12); c.lineTo(17, 15); c.closePath(); c.stroke()
                            c.beginPath(); c.moveTo(8, 17); c.quadraticCurveTo(10, 20, 12, 17); c.stroke()
                        }
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 3
                        Text { text: "Notifications"; color: root.theme.foreground; font.family: root.theme.monoFamily; font.pixelSize: 12 }
                        Text { text: root.notifications.unread + " unread"; color: root.theme.muted; font.family: root.theme.monoFamily; font.pixelSize: 11 }
                    }
                }
                Text { anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; text: "›"; color: root.theme.muted; font.pixelSize: 18 }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.page = 3 }
            }
            Rectangle {
                id: artPanel
                anchors { left: calendar.right; leftMargin: 10; right: parent.right; top: parent.top; bottom: parent.bottom }
                radius: root.theme.radius; color: root.theme.surface
                border.color: root.theme.border
                Item {
                    anchors.fill: parent; anchors.margins: 8
                    readonly property int gap: 7
                    readonly property real topHeight: Math.round((height - gap * 2) * 0.31)
                    readonly property real bottomHeight: 47
                    readonly property real middleHeight: height - topHeight - bottomHeight - gap * 2
                    ArtTile {
                        tileTheme: root.theme
                        id: moonTile
                        width: Math.floor((parent.width - parent.gap) / 2); height: parent.topHeight
                        design: "moon"
                    }
                    ArtTile {
                        tileTheme: root.theme
                        anchors.right: parent.right
                        width: parent.width - moonTile.width - parent.gap; height: parent.topHeight
                        design: "mountains"
                    }
                    ArtTile {
                        tileTheme: root.theme
                        id: catTile
                        y: parent.topHeight + parent.gap
                        width: parent.width - 46 - parent.gap; height: parent.middleHeight

                        design: "cat"
                    }
                    ArtTile {
                        tileTheme: root.theme
                        anchors.right: parent.right; y: catTile.y
                        width: 46; height: catTile.height
                        design: "stars"
                    }
                    ArtTile {
                        tileTheme: root.theme
                        anchors.bottom: parent.bottom
                        width: parent.width; height: parent.bottomHeight
                        design: "garden"
                    }
                }
            }
        }
        MediaPage {
            id: mediaPage
            spectrumService: root.spectrumService
            anchors { top: line.bottom; topMargin: root.contentMargin; bottom: parent.bottom; bottomMargin: root.contentMargin; left: parent.left; right: parent.right; leftMargin: root.contentMargin; rightMargin: root.contentMargin }
            visible: root.visible && root.page === 1
            theme: root.theme; media: root.media
        }
        SystemGrid {
            anchors { top: line.bottom; topMargin: root.contentMargin; bottom: parent.bottom; bottomMargin: root.contentMargin; left: parent.left; right: parent.right; leftMargin: root.contentMargin; rightMargin: root.contentMargin }
            visible: root.visible && root.page === 2
            theme: root.theme; monitor: root.monitor
        }
        NotificationCenter {
            anchors { top: line.bottom; topMargin: root.contentMargin; bottom: parent.bottom; bottomMargin: root.contentMargin; left: parent.left; right: parent.right; leftMargin: root.contentMargin; rightMargin: root.contentMargin }
            visible: root.page === 3
            theme: root.theme; service: root.notifications
        }
        SettingsPage {
            anchors { top: line.bottom; topMargin: root.contentMargin; bottom: parent.bottom; bottomMargin: root.contentMargin; left: parent.left; right: parent.right; leftMargin: root.contentMargin; rightMargin: root.contentMargin }
            visible: root.visible && root.page === 4
            theme: root.theme
        }
    }
}
