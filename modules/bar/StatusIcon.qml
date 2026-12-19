import QtQuick

Canvas {
    id: root
    required property string kind
    required property string value
    required property color tint
    width: {
    switch (kind) {
        case "battery": return 16
        case "wifi":    return 16
        case "volume":  return 16
        default:        return 14
    }
}

height: {
    switch (kind) {
        case "battery": return 15
        case "wifi":    return 15
        case "volume":  return 15
        default:        return 14
    }
}
    property real level: {
        const n = parseFloat(value)
        return isFinite(n) ? Math.max(0, Math.min(100, n)) : 0
    }
    Behavior on level { NumberAnimation { duration: 180; easing.type: Easing.InOutCubic } }
    onLevelChanged: requestPaint()
    onValueChanged: requestPaint()
    onTintChanged: requestPaint()
    onKindChanged: requestPaint()
    onPaint: {
        const c = getContext("2d")
        c.reset()
        c.clearRect(0, 0, width, height)
        c.scale(width / (kind === "battery" ? 23 : 17), height / 17)
        c.strokeStyle = tint
        c.fillStyle = tint
        c.lineWidth = 1.4
        c.lineCap = "round"
        c.lineJoin = "round"
        function rounded(x,y,w,h,r) { c.moveTo(x+r,y); c.lineTo(x+w-r,y); c.quadraticCurveTo(x+w,y,x+w,y+r); c.lineTo(x+w,y+h-r); c.quadraticCurveTo(x+w,y+h,x+w-r,y+h); c.lineTo(x+r,y+h); c.quadraticCurveTo(x,y+h,x,y+h-r); c.lineTo(x,y+r); c.quadraticCurveTo(x,y,x+r,y); c.closePath() }
        function line(x,y,u,v) { c.beginPath(); c.moveTo(x,y); c.lineTo(u,v); c.stroke() }
        function arc(x,y,r,a,b) { c.beginPath(); c.arc(x,y,r,a,b); c.stroke() }
        if (kind === "battery") {
            c.beginPath(); rounded(1,3.5,19,10,2.5); c.stroke()
            line(22,6.5,22,10.5)
            if (level > 0) {
                const w = 15 * level / 100
                c.beginPath(); rounded(3,5.5,w,6,Math.min(1,w/2)); c.fill()
            }
        } else if (kind === "wifi") {
            const online = value === "online" || value === "ready"
            c.globalAlpha = online ? 1 : 0.45
            arc(8.5,13,10,-2.35,-0.79)
            arc(8.5,13,6.5,-2.35,-0.79)
            arc(8.5,13,3,-2.35,-0.79)
            c.beginPath(); c.arc(8.5,13,0.8,0,Math.PI*2); c.fill()
            if (!online) line(2,15,15,2)
        } else {
            c.beginPath(); c.moveTo(1,6); c.lineTo(4,6); c.lineTo(8,2.5); c.lineTo(8,14.5); c.lineTo(4,11); c.lineTo(1,11); c.closePath(); c.stroke()
            if (value === "Muted" || level === 0) { line(11,6,15,11); line(15,6,11,11) }
            else { arc(8,8.5,4,-0.9,0.9); if (level > 50) arc(8,8.5,7,-0.8,0.8) }
        }
    }
}
