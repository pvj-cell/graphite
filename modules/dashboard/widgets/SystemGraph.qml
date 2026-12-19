import QtQuick
Canvas {
    id: root
    required property var theme
    required property var samples
    required property string metric
    property bool dynamicScale: false
    property var frameSamples: []
    property real endTime: 0
    property real scaleMax: 100
    property real targetEnd: 0
    property real targetScale: 100
    function sync(animate) {
        motion.stop()
        if (!samples || !samples.length) { frameSamples = []; requestPaint(); return }
        let end = samples[samples.length-1].t
        let max = dynamicScale ? Math.max(1024, ...samples.map(s => s[metric])) : 100
        // Keep the departing point until the transition finishes.
        let old = frameSamples.filter(s => s.t < samples[0].t && s.t >= endTime-64)
        frameSamples = animate ? old.concat(samples) : samples.slice()
        targetEnd = end
        targetScale = max
        if (animate && endTime > 0 && end > endTime && end-endTime <= 6) motion.start()
        else { endTime = end; scaleMax = max; frameSamples = samples.slice(); requestPaint() }
    }
    onSamplesChanged: if (visible) sync(true)
    onVisibleChanged: { if (visible) sync(false); else motion.stop() }
    Component.onCompleted: if (visible) sync(false)
    onEndTimeChanged: if (visible) requestPaint()
    onScaleMaxChanged: if (visible) requestPaint()
    onWidthChanged: if (visible) requestPaint()
    onHeightChanged: if (visible) requestPaint()
    ParallelAnimation {
        id: motion
        NumberAnimation { target: root; property: "endTime"; to: root.targetEnd; duration: 1000; easing.type: Easing.InOutCubic }
        NumberAnimation { target: root; property: "scaleMax"; to: root.targetScale; duration: 1000; easing.type: Easing.InOutCubic }
        onFinished: { root.frameSamples = root.samples.slice(); if (root.visible) root.requestPaint() }
    }
    onPaint: {
        if (!visible) return
        let c=getContext("2d"); c.clearRect(0,0,width,height)
        c.strokeStyle=theme.border; c.lineWidth=1
        for(let i=0;i<3;i++){let y=1+i*(height-2)/2; c.beginPath(); c.moveTo(0,y); c.lineTo(width,y); c.stroke()}
        if(!frameSamples.length) return
        c.strokeStyle=theme.secondary; c.lineWidth=1.5; c.lineJoin="round"; c.beginPath()
        let started=false, last=-1
        for(let s of frameSamples){let v=s[metric]; if(v<0 || !isFinite(v)){started=false;continue} let x=width*(1-(endTime-s.t)/60), y=height-1-(height-2)*Math.min(1,v/Math.max(1,scaleMax)); if(!started || s.t-last>6)c.moveTo(x,y);else c.lineTo(x,y);started=true;last=s.t}
        c.stroke()
    }
}
