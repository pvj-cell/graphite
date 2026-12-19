import QtQuick

Rectangle {
    id: tile
    required property var tileTheme
    required property string design
    radius: Math.max(4, tile.tileTheme.radius - 3)
    color: tile.tileTheme.background
    border.color: tile.tileTheme.border
    clip: true

    // Static, normalized positions. Each glyph/line has its own center,
    // so fallback font widths do not shift the other rows.
    readonly property var motifs: ({
        moon: [
            [0.36,0.48,"☾",53], [0.13,0.18,"·",12], [0.67,0.18,"✧",15],
            [0.87,0.14,".",11], [0.80,0.38,"·",12], [0.68,0.57,"°",11],
            [0.88,0.72,"✦",12], [0.58,0.83,".",11], [0.20,0.85,"·",12],
            [0.12,0.55,".",10], [0.91,0.51,"·",9], [0.59,0.09,".",9],
            [0.78,0.87,"·",9]
        ],
        mountains: [
            [0.16,0.20,"·",11], [0.60,0.15,"✧",12], [0.85,0.32,".",11],
            [0.91,0.81,"·",10], [0.34,0.90,".",10], [0.76,0.15,"·",9]
        ],
        cat: [
            [0.50,0.32,"/\\_/\\",30], [0.50,0.50,"( -.- )",30],
            [0.50,0.68,"/ づ♡",30]
        ],
        stars: [
            [0.43,0.15,"✧",17], [0.48,0.26,"·",11], [0.54,0.37,"◇",12],
            [0.57,0.50,"·",11], [0.54,0.63,"✦",14],
            [0.48,0.74,"·",11], [0.43,0.85,"✧",17]
        ],
        garden: [
            [0.076,0.56,"✧",16], [0.188,0.25,"·",10],
            [0.312,0.47,"◇",10], [0.428,0.67,"✦",12],
            [0.576,0.25,"✧",19], [0.712,0.49,"·",11],
            [0.812,0.25,"°",10], [0.928,0.36,"✧",14]
        ]
    })

    // Fixed line segments, expressed in the same normalized tile space.
    // Mountain segments are derived from shared apex-to-base diagonals.
    readonly property var mountainLines: {
        let lines = []
        function slope(ax, ay, bx, by, ranges) {
            for (let i = 0; i < ranges.length; ++i) {
                const a = ranges[i][0], b = ranges[i][1]
                lines.push([ax + (bx-ax)*a, ay + (by-ay)*a,
                            ax + (bx-ax)*b, ay + (by-ay)*b])
            }
        }
        const main = [[0,0.27],[0.37,0.64],[0.74,1]]
        const small = [[0,0.43],[0.56,1]]
        slope(0.34,0.23,0.10,0.81,main)
        slope(0.34,0.23,0.58,0.81,main)
        slope(0.74,0.45,0.58,0.81,small)
        slope(0.74,0.45,0.90,0.81,small)
        return lines
    }
    // Subtle dotted trail along the static constellation, no animation.
    readonly property var celestialDots: {
        const points = [[0.076,0.62],[0.188,0.28],[0.312,0.47],
                        [0.428,0.67],[0.576,0.30],[0.712,0.49],
                        [0.812,0.30],[0.928,0.40]]
        let dots = []
        for (let i = 0; i < points.length - 1; ++i) {
            const a = points[i], b = points[i+1]
            for (let j = 1; j <= 3; ++j) {
                const t = j / 4
                dots.push([a[0]+(b[0]-a[0])*t, a[1]+(b[1]-a[1])*t])
            }
        }
        return dots
    }
    Repeater {
        model: tile.design === "garden" ? tile.celestialDots : []
        delegate: Rectangle {
            required property var modelData
            width: 1; height: 1; radius: 0.5
            color: tile.tileTheme.muted
            opacity: 0.45
            x: tile.width * modelData[0] - width/2
            y: tile.height * modelData[1] - height/2
        }
    }
    Repeater {
        model: tile.design === "mountains" ? tile.mountainLines : []
        delegate: Rectangle {
            required property var modelData
            readonly property real dx: (modelData[2] - modelData[0]) * tile.width
            readonly property real dy: (modelData[3] - modelData[1]) * tile.height
            width: Math.sqrt(dx*dx + dy*dy)
            height: 1.4
            radius: height / 2
            color: tile.tileTheme.muted
            x: (modelData[0]+modelData[2])*tile.width/2 - width/2
            y: (modelData[1]+modelData[3])*tile.height/2 - height/2
            rotation: Math.atan2(dy,dx)*180/Math.PI
            antialiasing: true
        }
    }
    Repeater {
        model: tile.motifs[tile.design] || []
        delegate: Text {
            required property var modelData
            text: modelData[2]
            textFormat: Text.PlainText
            color: tile.tileTheme.muted
            font.family: tile.tileTheme.monoFamily
            font.pixelSize: Math.max(8, Math.round(modelData[3] * Math.min(1,
                tile.width / (tile.design === "cat" ? 190 : tile.design === "stars" ? 46 : tile.design === "garden" ? 250 : 120),
                tile.height / (tile.design === "cat" || tile.design === "stars" ? 180 : tile.design === "garden" ? 47 : 100))))
            x: tile.width * modelData[0] - width / 2
            y: tile.height * modelData[1] - height / 2
        }
    }
}
