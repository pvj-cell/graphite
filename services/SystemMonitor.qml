import QtQuick
import Quickshell.Io
import Quickshell.Services.UPower

Item {
    id: root
    visible: false
    property bool active: false
    property bool diagnostics: false
    readonly property bool sampling: active || diagnostics
    property real cpuPercent: -1
    property var cpuCores: []
    property var previousCpu: ({})
    property real ramTotal: -1
    property real ramUsed: -1
    property real swapTotal: -1
    property real swapUsed: -1
    property real uptimeSeconds: -1
    property string networkInterface: ""
    property real rxBytes: -1
    property real txBytes: -1
    property real downloadRate: -1
    property real uploadRate: -1
    property real previousTime: 0
    property real cpuTemperature: -1
    property real ssdTemperature: -1
    property real diskTotal: -1
    property real diskUsed: -1
    property real diskPercent: -1
    readonly property var battery: UPower.displayDevice
    readonly property real batteryPercent:
        battery && battery.ready && battery.isPresent
        && battery.powerSupply
        && battery.type === UPowerDeviceType.Battery
        && Number.isFinite(battery.percentage)
        && battery.percentage >= 0
        ? Math.min(100, battery.percentage * 100) : -1

    property var history: []
    property string cpuModel: ""
    property string filesystem: ""
    property real batteryEnergy: -1
    property real batteryFull: -1
    property real batteryDesign: -1
    property real batteryPower: -1
    property string batteryState: ""
    function parseFast(text) {
        let cpuValid = false, ramValid = false, netValid = false
        let next = {}, cores = [], mem = {}, iface = "", rx = -1, tx = -1
        let lines = text.trim().split("\n"), section = ""
        for (let line of lines) {
            if (line.startsWith("@")) { section = line; continue }
            let p = line.trim().split(/\s+/)
            if (section === "@cpu" && /^cpu\d*$/.test(p[0])) {
                let v = p.slice(1, 9).map(Number)
                if (v.length !== 8 || v.some(x => !isFinite(x))) continue
                let total = v.reduce((a,b) => a+b, 0), idle = v[3]+v[4]
                next[p[0]] = [total,idle]
                let old = previousCpu[p[0]], usage = -1
                if (old && total > old[0]) usage = Math.max(0,Math.min(100,100*(1-(idle-old[1])/(total-old[0]))))
                if (p[0] === "cpu") { if (usage >= 0) { cpuPercent = usage; cpuValid = true } }
                else cores.push(usage)
            } else if (section === "@mem") mem[p[0].replace(":", "")] = Number(p[1])*1024
            else if (section === "@model") cpuModel = line.trim()
            else if (section === "@uptime") uptimeSeconds = Number(p[0])
            else if (section === "@route" && p[0] === "default" && !iface) { let i=p.indexOf("dev"); if(i>=0) iface=p[i+1] || "" }
            else if (section === "@net" && line.includes(":")) {
                let parts=line.split(":"), name=parts[0].trim(), n=parts[1].trim().split(/\s+/).map(Number)
                if(name===iface && n.length>=16) { rx=n[0]; tx=n[8] }
            }
        }
        if (Object.keys(next).length > 0) previousCpu=next
        if (cores.length > 0 && cores.every(v => v >= 0)) cpuCores=cores
        ramTotal=mem.MemTotal || -1; ramUsed=ramTotal>0 && isFinite(mem.MemAvailable) ? ramTotal-mem.MemAvailable : -1
        swapTotal=isFinite(mem.SwapTotal)?mem.SwapTotal:-1; swapUsed=swapTotal>=0 && isFinite(mem.SwapFree)?swapTotal-mem.SwapFree:-1
        ramValid = ramTotal > 0 && ramUsed >= 0
        let now=uptimeSeconds, dt=now-previousTime
        let valid=iface && iface===networkInterface && rx>=rxBytes && tx>=txBytes && rxBytes>=0 && txBytes>=0 && dt>0
        if (valid) { netValid = true; downloadRate=(rx-rxBytes)/dt; uploadRate=(tx-txBytes)/dt }
        else if (iface !== networkInterface || !iface) { downloadRate=-1; uploadRate=-1 }
        networkInterface=iface; rxBytes=rx; txBytes=tx; previousTime=now
        if (isFinite(now) && now >= 0) {
            let samples = history.filter(x => x.t >= now - 60)
            samples.push({t:now, cpu:cpuValid ? cpuPercent : -1, ram:ramValid ? 100*ramUsed/ramTotal : -1, net:netValid ? downloadRate : -1})
            history = samples.slice(-31)
        }
        if(diagnostics) console.log("SystemMonitor", JSON.stringify({cpu:cpuPercent,cores:cpuCores,ramUsed:ramUsed,ramTotal:ramTotal,swapUsed:swapUsed,swapTotal:swapTotal,interface:iface,down:downloadRate,up:uploadRate,uptime:uptimeSeconds,battery:batteryPercent,cpuTemp:cpuTemperature,ssdTemp:ssdTemperature,disk:diskPercent}))
    }
    function refresh() { if (!fast.running) fast.running=true; if (!thermal.running) thermal.running=true; if (!storage.running) storage.running=true }
    onSamplingChanged: {
        previousCpu=({}); previousTime=0; rxBytes=-1; txBytes=-1
        if(sampling) refresh()
    }
    Component.onCompleted: if(sampling) refresh()
    Process {
        id: fast
        command: ["bash", "-c", "\nexport LC_ALL=C\n\nawk '\nFNR == 1 {\n    if (FILENAME == \"/proc/cpuinfo\") print \"@model\"\n    else if (FILENAME == \"/proc/stat\") print \"@cpu\"\n    else if (FILENAME == \"/proc/meminfo\") print \"@mem\"\n    else if (FILENAME == \"/proc/uptime\") print \"@uptime\"\n}\n\nFILENAME == \"/proc/cpuinfo\" {\n    if (!model && /^model name[[:space:]]*:/) {\n        sub(/^model name[[:space:]]*:[[:space:]]*/, \"\")\n        print\n        model = 1\n    }\n    next\n}\n\nFILENAME == \"/proc/stat\" {\n    if (/^cpu/) print\n    next\n}\n\n{ print }\n\n' /proc/cpuinfo /proc/stat /proc/meminfo /proc/uptime\n\necho @route\nip route show default\n\necho @net\ncat /proc/net/dev\n"]
        stdout: StdioCollector { onStreamFinished: if(root.sampling) root.parseFast(text) }
    }
    Process {
        id: thermal
        command: ["bash","-c","for h in /sys/class/hwmon/hwmon*; do read -r n < \"$h/name\" || continue; case $n in coretemp|nvme) for f in \"$h\"/temp*_input; do [ -r \"$f\" ] || continue; l=${f%_input}_label; label=; [ ! -r \"$l\" ] || read -r label < \"$l\"; case \"$n:$label\" in coretemp:Package*|nvme:Composite) read -r v < \"$f\"; printf '%s %s\\n' \"$n\" \"$v\";; esac; done;; esac; done; for b in /sys/class/power_supply/*; do [ -r \"$b/type\" ] || continue; read -r t < \"$b/type\"; [ \"$t\" = Battery ] || continue; case ${b##*/} in BAT*) ;; *) continue;; esac; for k in energy_now energy_full energy_full_design power_now status; do [ -r \"$b/$k\" ] || continue; read -r v < \"$b/$k\"; printf '%s %s\\n' \"$k\" \"$v\"; done; break; done"]
        stdout: StdioCollector { onStreamFinished: {
            let cpu=-1,ssd=-1
            root.batteryEnergy=-1; root.batteryFull=-1; root.batteryDesign=-1; root.batteryPower=-1; root.batteryState=""
            for(let line of text.trim().split("\n")) { let p=line.split(/\s+/),v=Number(p[1])/1000; if(p[0]==="status") root.batteryState=p.slice(1).join(" "); if(p[0]==="energy_now") root.batteryEnergy=v/1000; if(p[0]==="energy_full") root.batteryFull=v/1000; if(p[0]==="energy_full_design") root.batteryDesign=v/1000; if(p[0]==="power_now") root.batteryPower=v/1000; if(!isFinite(v)) continue; if(p[0]==="coretemp") cpu=Math.max(cpu,v); if(p[0]==="nvme") ssd=Math.max(ssd,v) }
            root.cpuTemperature=cpu; root.ssdTemperature=ssd
        } }
    }
    Process {
        id: storage
        command: ["env","LC_ALL=C","df","-B1","--output=size,used,pcent,fstype","/"]
        stdout: StdioCollector { onStreamFinished: {
            let p=text.trim().split("\n").pop().trim().split(/\s+/)
            root.filesystem=p[3] || ""; root.diskTotal=Number(p[0])||-1; root.diskUsed=isFinite(Number(p[1]))?Number(p[1]):-1; root.diskPercent=isFinite(parseFloat(p[2]))?parseFloat(p[2]):-1
        } }
    }
    Timer { interval: 4000; repeat: true; running: root.sampling; onTriggered: if(!fast.running) fast.running=true }
    Timer { interval: 10000; repeat: true; running: root.sampling; onTriggered: if(!thermal.running) thermal.running=true }
    Timer { interval: 30000; repeat: true; running: root.sampling; onTriggered: if(!storage.running) storage.running=true }
}
