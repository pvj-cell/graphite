import QtQuick

// One controller per bar. Observe native popup dismissal as well as UI actions.
QtObject {
    id: root
    required property var trayWindow
    required property var mediaPopup
    required property var controlWindow
    required property var dashboardWindow
    property string activePopup: ""
    property bool switching: false

    function open(name) {
        if (name !== "media" && name !== "control" && name !== "dashboard" && name !== "tray") return
        switching = true
        // Close the old native popup before requesting a new grab.
        if (name !== "media") mediaPopup.visible = false
        if (name !== "control") controlWindow.visible = false
        if (name !== "dashboard") dashboardWindow.visible = false
        if (name !== "tray") trayWindow.visible = false
        activePopup = name
        if (name === "media") mediaPopup.visible = true
        else if (name === "control") controlWindow.visible = true
        else if (name === "dashboard") dashboardWindow.visible = true
        else trayWindow.visible = true
        switching = false
    }
    function close() {
        switching = true
        if (mediaPopup) mediaPopup.visible = false
        if (controlWindow) controlWindow.visible = false
        if (dashboardWindow) dashboardWindow.visible = false
        if (trayWindow) trayWindow.visible = false
        activePopup = ""
        switching = false
    }
    function toggle(name) {
        if (activePopup === name) close()
        else open(name)
    }
    function dismissed(name, window) {
        if (!switching && activePopup === name && window && !window.visible)
            close()
    }
    property Connections trayObserver: Connections {
        target: root.trayWindow
        function onVisibleChanged() { root.dismissed("tray", root.trayWindow) }
    }
    property Connections dashboardObserver: Connections {
        target: root.dashboardWindow
        function onVisibleChanged() { root.dismissed("dashboard", root.dashboardWindow) }
    }
    property Connections mediaObserver: Connections {
        target: root.mediaPopup
        function onVisibleChanged() { root.dismissed("media", root.mediaPopup) }
    }
    property Connections controlObserver: Connections {
        target: root.controlWindow
        function onVisibleChanged() { root.dismissed("control", root.controlWindow) }
    }
}
