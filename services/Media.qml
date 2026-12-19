import QtQuick
import Quickshell.Services.Mpris
Item {
    id: root
    visible: false
    property var chosen: null
    readonly property var players: Mpris.players.values
    readonly property var player: players.indexOf(chosen) >= 0 ? chosen : (players.find(p => p.identity.toLowerCase().includes("spotify")) || players.find(p => p.isPlaying) || players[0] || null)
    function selectPlayer(candidate) {
        if (!candidate || players.indexOf(candidate) < 0)
            return

        chosen = candidate
    }

    function cycle() {
        if (!players.length) return
        selectPlayer(
            players[(players.indexOf(player) + 1) % players.length]
        )
    }
}
