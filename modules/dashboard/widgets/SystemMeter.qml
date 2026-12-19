import QtQuick
Rectangle {
    id:root
    required property var theme
    required property real value
    property real displayed: 0
    height:4; radius:2; color:theme.border
    function update(){if(isFinite(value)&&value>=0) displayed=Math.min(100,value)}
    onValueChanged:update()
    Component.onCompleted:update()
    Behavior on displayed { enabled: root.visible; NumberAnimation { duration:1000; easing.type:Easing.InOutCubic } }
    Rectangle { height:parent.height; width:parent.width*root.displayed/100; radius:2; color:root.theme.secondary; visible:root.value>=0 }
}
