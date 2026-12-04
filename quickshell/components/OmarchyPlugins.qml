import QtQuick
import Quickshell
import Quickshell.Io

// Real Omarchy shell plugins: read with `omarchy plugin list`, changed with
// `omarchy plugin enable|disable <id>`. Pins (shown in the left dock) are saved in
// ~/.local/state/zephyr/pins.json
Item {
    id: root
    visible: false
    width: 0
    height: 0

    // every item: { id, enabled, source, kinds, name, initials }
    property var list: []
    property var pins: ({ "omarchy.network": true, "omarchy.bluetooth": true, "omarchy.monitor": true, "_seeded": true })   // replaced as a whole on change
    property string confirmId: ""            // protected plugin waiting for a second tap
    property var tmp: []

    readonly property var protectedIds: [
        "omarchy.bar", "omarchy.polkit", "omarchy.lock", "omarchy.menu",
        "omarchy.notifications", "omarchy.osd", "omarchy.idle"
    ]

    readonly property var enabledList: list.filter(function (p) { return p.enabled })
    readonly property var disabledList: list.filter(function (p) { return !p.enabled })
    readonly property var pinnedList: list.filter(function (p) { return pins[p.id] === true })

    function initialsOf(n) {
        var w = n.replace(/[^A-Za-z0-9 ]/g, " ").split(/\s+/).filter(function (x) { return x.length > 0 })
        if (w.length >= 2) return (w[0][0] + w[1][0]).toUpperCase()
        return n.substring(0, 2).toUpperCase()
    }

    // ---------- reading ----------
    function refresh() {
        if (listProc.running) return
        tmp = []
        listProc.running = true
    }

    function parseLine(line) {
        var m = /^(\S+)\s+(enabled|disabled)\s+(\S+)\s+(\S+)\s+(.+?)\s*$/.exec(line)
        if (!m) return
        tmp.push({ id: m[1], enabled: m[2] === "enabled", source: m[3], kinds: m[4], name: m[5], initials: initialsOf(m[5]) })
    }

    Process {
        id: listProc
        command: ["omarchy", "plugin", "list"]
        stdout: SplitParser {
            onRead: data => root.parseLine(data)
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0 && root.tmp.length > 0) root.list = root.tmp
        }
    }

    // ---------- enable / disable ----------
    function byId(id) {
        for (var i = 0; i < list.length; i++) if (list[i].id === id) return list[i]
        return null
    }

    // tap on a plugin: protected ones need a second tap to be disabled
    function request(id) {
        var p = byId(id)
        if (!p) return
        if (p.enabled && protectedIds.indexOf(id) >= 0 && confirmId !== id) {
            confirmId = id
            confirmTimer.restart()
            return
        }
        confirmId = ""
        if (runner.running) return
        var action = p.enabled ? "disable" : "enable"
        // optimistic update, the refresh below corrects it
        list = list.map(function (q) {
            return q.id === id ? { id: q.id, enabled: !q.enabled, source: q.source, kinds: q.kinds, name: q.name, initials: q.initials } : q
        })
        runner.command = ["omarchy", "plugin", action, id]
        runner.running = true
    }

    Timer {
        id: confirmTimer
        interval: 3000
        onTriggered: root.confirmId = ""
    }

    Process {
        id: runner
        onExited: (exitCode, exitStatus) => refreshTimer.restart()
    }

    Timer {
        id: refreshTimer
        interval: 900
        onTriggered: root.refresh()
    }

    // ---------- open the plugin's own panel (same call its bar icon makes) ----------
    // omarchy-shell shell toggle <id>   (see omarchy/docs/omarchy-shell.md, "IPC")
    function hasPanel(p) {
        var k = p.kinds.split(",")
        return k.indexOf("panel") >= 0 || k.indexOf("overlay") >= 0 || k.indexOf("menu") >= 0 || k.indexOf("bar-widget") >= 0
    }

    function openPanel(id) {
        if (opener.running) return
        opener.command = ["omarchy-shell", "shell", "toggle", id]
        opener.running = true
    }

    Process { id: opener }

    // left click on a pinned icon: enabled -> open its panel, disabled -> enable it
    function activate(p) {
        if (!p.enabled) request(p.id)
        else if (hasPanel(p)) openPanel(p.id)
    }

    // ---------- pins ----------
    function isPinned(id) { return pins[id] === true }

    function togglePin(id) {
        var p = Object.assign({}, pins)
        if (p[id] === true) delete p[id]
        else p[id] = true
        pins = p
        saveTimer.restart()
    }

    function loadPins(text) {
        try {
            var o = JSON.parse(text)
            var p = {}
            for (var k in o) if (o[k] === true) p[k] = true
            if (p["_seeded"] !== true) {
                // first run of this version: pin Wi-Fi, Bluetooth and Display once
                p["omarchy.network"] = true
                p["omarchy.bluetooth"] = true
                p["omarchy.monitor"] = true
                p["_seeded"] = true
                saveTimer.restart()
            }
            pins = p
        } catch (e) {
        }
    }

    Process {
        running: true
        command: ["bash", "-c", "cat \"$HOME/.local/state/zephyr/pins.json\" 2>/dev/null"]
        stdout: SplitParser {
            onRead: data => root.loadPins(data)
        }
    }

    Timer {
        id: saveTimer
        interval: 400
        onTriggered: root.save()
    }

    property bool dirty: false
    function save() {
        if (saver.running) {
            dirty = true
            return
        }
        saver.command = ["bash", "-c",
            "mkdir -p \"$HOME/.local/state/zephyr\" && printf '%s' \"$1\" > \"$HOME/.local/state/zephyr/pins.json\"",
            "_", JSON.stringify(pins)]
        saver.running = true
    }

    Process {
        id: saver
        onExited: (exitCode, exitStatus) => {
            if (root.dirty) {
                root.dirty = false
                root.save()
            }
        }
    }

    Component.onCompleted: refresh()
}
