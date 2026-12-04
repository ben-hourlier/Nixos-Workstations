pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import QtQuick

// MPRIS players. The main one is the one the media keys drive: playerctl goes
// through playerctld, whose PlayerNames lists players most recently active
// first. Without it, the playing player comes first, else a paused one.
// playerctld itself only mirrors other players, so it is never listed.
Singleton {
    id: root

    property var order: []

    readonly property var players: Mpris.players.values.filter(p => !p.dbusName.includes("playerctld"))
    readonly property var live: players.filter(p => p.playbackState !== MprisPlaybackState.Stopped)
    readonly property MprisPlayer player: {
        for (const name of order) {
            const p = live.find(p => p.dbusName === name);
            if (p)
                return p;
        }
        return live.find(p => p.isPlaying) ?? live[0] ?? null;
    }
    // The other players worth controlling, playing ones first.
    readonly property var others: live.filter(p => p !== player).sort((a, b) => b.isPlaying - a.isPlaying)

    readonly property string title: player?.trackTitle || "Untitled"
    readonly property string artist: player?.trackArtist ?? ""

    function time(seconds: real): string {
        const s = Math.max(0, Math.floor(seconds));
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
    }

    function readOrder(): void {
        if (!orderProc.running)
            orderProc.running = true;
    }

    Process {
        id: orderProc

        command: ["busctl", "--user", "--json=short", "get-property", "org.mpris.MediaPlayer2.playerctld", "/org/mpris/MediaPlayer2", "com.github.altdesktop.playerctld", "PlayerNames"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.order = JSON.parse(text).data;
                } catch (e) {
                    root.order = [];
                }
            }
        }
    }

    // Any signal from playerctld may change the order: read it again.
    Process {
        id: monitor

        command: ["gdbus", "monitor", "--session", "--dest", "org.mpris.MediaPlayer2.playerctld", "--object-path", "/org/mpris/MediaPlayer2"]
        running: true
        stdout: SplitParser {
            onRead: debounce.restart()
        }
        onExited: restart.start()
    }

    Timer {
        id: debounce

        interval: 100
        onTriggered: root.readOrder()
    }

    // playerctld restarted or not yet up: try again later.
    Timer {
        id: restart

        interval: 5000
        onTriggered: {
            root.readOrder();
            monitor.running = true;
        }
    }
}
