import QtQuick
import QtQuick.Controls as C

Column {
    id: level
    required property var theme
    component Label: Text { color: level.theme.foreground; font.family: level.theme.fontFamily; font.pixelSize: 12 }
    property string caption: ""
    property string glyph: ""
    property real current: 0
    property real minimum: 0
    property real maximum: 100
    property bool showHeader: true
    property real trackThickness: 2
    property bool manualSeek: false
    readonly property bool pressed: level.manualSeek ? manualMouse.pressed : slider.pressed
    readonly property alias value: slider.value
    signal moved(real amount)
    signal interactionStarted()
    signal interactionFinished()
    property bool available: true
    property bool muteControl: false
    property bool muted: false
    signal toggleMute()
    signal commit(real amount)
    width: parent.width; spacing: 2
    Row {
        width: parent.width
        visible: level.showHeader
        Rectangle {
            width: 22; height: 22; radius: 5
            color: muteMouse.containsMouse && level.muteControl ? level.theme.border : "transparent"
            Label { anchors.centerIn: parent; text: level.glyph; font.family: level.theme.monoFamily; color: level.muted ? level.theme.muted : level.theme.foreground }
            MouseArea { id: muteMouse; anchors.fill: parent; enabled: level.available && level.muteControl; hoverEnabled: enabled; cursorShape: Qt.PointingHandCursor; onClicked: level.toggleMute() }
        }
        Label { anchors.verticalCenter: parent.verticalCenter; text: level.caption; leftPadding: 4; width: parent.width - 77 }
        Label { anchors.verticalCenter: parent.verticalCenter; width: 55; horizontalAlignment: Text.AlignRight; text: !level.available ? "—" : level.muted ? "Muted" : Math.round(slider.value) + "%"; color: level.muted ? level.theme.muted : level.theme.foreground }
    }
    C.Slider {
        id: slider; width: parent.width; height: 18; from: level.minimum; to: level.maximum; enabled: level.available
        Binding { target: slider; property: "value"; value: Math.max(level.minimum, Math.min(level.maximum, level.current)); when: level.manualSeek || !slider.pressed; restoreMode: Binding.RestoreNone }
        onMoved: if (!level.manualSeek) level.moved(value)
        onPressedChanged: if (!pressed && !level.manualSeek) level.commit(value)
        MouseArea {
            id: manualMouse
            z: 2
            anchors.fill: parent
            enabled: level.manualSeek && slider.enabled
            preventStealing: true
            function updatePosition(x) {
                const span = Math.max(1, slider.availableWidth)
                level.moved(slider.from + (slider.to - slider.from) * Math.max(0, Math.min(1, (x - slider.leftPadding) / span)))
            }
            onPressed: mouse => { level.interactionStarted(); updatePosition(mouse.x) }
            onPositionChanged: mouse => { if (pressed) updatePosition(mouse.x) }
            onReleased: mouse => { updatePosition(mouse.x); level.interactionFinished() }
            onCanceled: level.interactionFinished()
        }
        background: Rectangle { x: slider.leftPadding; y: slider.topPadding + (slider.availableHeight - height)/2; width: slider.availableWidth; height: level.trackThickness; radius: height / 2; color: level.theme.border; Rectangle { width: slider.visualPosition * parent.width; height: parent.height; radius: height / 2; color: level.muted ? level.theme.muted : level.theme.foreground } }
        handle: Item { implicitWidth: 0; implicitHeight: 0; width: 0; height: 0 }
    }
}
