pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// Focus timer state, streamed by `focus status --watch --json`.
// Actions mirror the ones offered by `focus menu`.
Singleton {
    id: root

    property var snapshot: ({ status: "offline" })

    readonly property string status: snapshot.status ?? "offline"   // idle, running, paused, offline
    readonly property bool offline: status === "offline"
    readonly property bool active: status === "running" || status === "paused"
    readonly property bool pomodoro: snapshot.mode === "pomodoro"
    readonly property bool onBreak: pomodoro && snapshot.phase === "break"
    readonly property string text: snapshot.text ?? ""
    readonly property string project: snapshot.project ?? ""
    readonly property string time: snapshot.time_str ?? ""
    readonly property int percent: snapshot.percent ?? 0
    readonly property color color: snapshot.color || "#9ccfd8"

    // alert_id of the last phase end seen; -1 until the first snapshot, so
    // an alert already pending at startup does not ring again.
    property real lastAlert: -1

    // A phase just ended on the server: ring here (the focus CLI only
    // shows the notification; its sound path no longer exists).
    // Read snapshot.status, not `offline`: that binding may not be updated
    // yet here, and an offline line would reset lastAlert to 0 and ring the
    // last alert again when the network comes back.
    onSnapshotChanged: {
        if (snapshot.status === "offline")
            return;
        const id = snapshot.alert_id ?? 0;
        if (lastAlert >= 0 && id > lastAlert)
            Quickshell.execDetached(["pw-play", Quickshell.env("HOME") + "/.config/quickshell/sounds/deepwork-alarm.mp3"]);
        lastAlert = id;
    }

    function run(...args): void {
        Quickshell.execDetached(["focus", ...args]);
    }

    Process {
        id: watcher

        command: ["focus", "status", "--watch", "--json"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                try {
                    root.snapshot = JSON.parse(line);
                } catch (e) {
                    console.warn("focus: unreadable status", line);
                }
            }
        }
        onExited: restart.start()
    }

    // The watcher exits when the daemon goes away: retry quietly.
    Timer {
        id: restart

        interval: 5000
        onTriggered: watcher.running = true
    }
}
