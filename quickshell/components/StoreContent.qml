import QtQuick
import Quickshell
import Quickshell.Io

// Plugin store: the catalog of plugins.omarchy.org shown as cards (preview, author, stars, category, tags),
// with search, category filter, sorting, and install / enable / disable / remove through the omarchy CLI.
Item {
    id: root
    property var plugin
    property var store
    property var panel
    property real viewHeight: 0           // set by the settings window: the page fills the window

    width: parent ? parent.width : 600
    implicitHeight: viewHeight > 0 ? viewHeight : 560

    property var all: []
    property string query: ""
    property string category: "ALL"
    property string sortBy: "stars"       // stars | new | name
    property string status: ""
    property string confirmId: ""
    property string confirmKind: ""       // install | remove
    property bool loading: false

    readonly property string headerTitle: "Plugin store"
    readonly property string headerSub: all.length > 0 ? (all.length + " PLUGINS  ·  PLUGINS.OMARCHY.ORG") : "PLUGINS.OMARCHY.ORG"

    readonly property var categories: {
        var seen = {}
        for (var i = 0; i < all.length; i++) if (all[i].category) seen[all[i].category] = true
        return ["ALL"].concat(Object.keys(seen).sort())
    }

    readonly property var filtered: {
        var q = query.toLowerCase().trim()
        var out = []
        for (var i = 0; i < all.length; i++) {
            var p = all[i]
            if (category !== "ALL" && p.category !== category) continue
            if (q !== "") {
                var hay = (p.name + " " + p.description + " " + p.author + " " + p.id + " " + p.tags.join(" ")).toLowerCase()
                if (hay.indexOf(q) < 0) continue
            }
            out.push(p)
        }
        if (sortBy === "name") out.sort(function (a, b) { return a.name.toLowerCase() < b.name.toLowerCase() ? -1 : 1 })
        else if (sortBy === "new") out.sort(function (a, b) { return a.addedAt < b.addedAt ? 1 : -1 })
        else out.sort(function (a, b) { return b.stars - a.stars })
        return out
    }

    // ---------- catalog ----------
    function apply(text, fromFetch) {
        try {
            var o = JSON.parse(text)
            if (o.plugins && o.plugins.length > 0) all = o.plugins
            if (fromFetch) status = o.error ? ("Offline: showing the saved list (" + o.error + ")") : ""
        } catch (e) {
            if (fromFetch) status = "Could not read the catalog"
        }
        if (fromFetch) loading = false
    }

    function refresh() {
        if (fetchProc.running) return
        loading = true
        status = "Updating from plugins.omarchy.org ..."
        fetchProc.running = true
    }

    Process {
        id: cachedProc
        command: ["python3", Quickshell.shellPath("scripts/plugins-catalog.py"), "cached"]
        stdout: StdioCollector { onStreamFinished: root.apply(text, false) }
    }

    Process {
        id: fetchProc
        command: ["python3", Quickshell.shellPath("scripts/plugins-catalog.py"), "fetch"]
        stdout: StdioCollector { onStreamFinished: root.apply(text, true) }
    }

    Component.onCompleted: {
        cachedProc.running = true
        root.refresh()
        if (store) store.refresh()
    }

    // ---------- install / remove ----------
    function run(args) {
        if (actProc.running) return
        actProc.command = ["bash", Quickshell.shellPath("scripts/plugin-install.sh")].concat(args)
        status = (args[0] === "install" ? "Installing " : "Removing ") + args[1] + " ..."
        actProc.running = true
    }

    function ask(id, kind, args) {
        if (confirmId === id && confirmKind === kind) {
            confirmId = ""
            confirmKind = ""
            run(args)
        } else {
            confirmId = id
            confirmKind = kind
            confirmTimer.restart()
        }
    }

    Timer {
        id: confirmTimer
        interval: 4000
        onTriggered: { root.confirmId = ""; root.confirmKind = "" }
    }

    Process {
        id: actProc
        stdout: StdioCollector { id: actOut }
        stderr: StdioCollector { id: actErr }
        onExited: (exitCode, exitStatus) => {
            var msg = (actErr.text + " " + actOut.text).trim()
            root.status = exitCode === 0 ? "Done" : ("Failed: " + msg)
            if (root.store) root.store.refresh()
            storeRefresh.restart()
        }
    }

    Timer {
        id: storeRefresh
        interval: 1500
        onTriggered: if (root.store) root.store.refresh()
    }

    Process { id: opener }

    // ---------- header: search, sort, categories ----------
    Column {
        id: head
        width: root.width
        spacing: 10

        Row {
            spacing: 8

            Rectangle {
                width: Math.max(140, root.width - 3 * 76 - 96 - 4 * 8)
                height: 40
                radius: 12
                color: "#33081c3a"
                border.width: 1
                border.color: searchInput.activeFocus ? "#aaf2fbff" : "#66d8f2ff"

                TextInput {
                    id: searchInput
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    verticalAlignment: TextInput.AlignVCenter
                    color: "#f2fbff"
                    font.pixelSize: 13
                    font.family: "monospace"
                    clip: true
                    onTextChanged: root.query = text
                    onActiveFocusChanged: if (root.panel) root.panel.editing = activeFocus

                    Text {
                        visible: searchInput.text.length === 0
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Search plugins, authors, tags ..."
                        color: "#7fb8d8"
                        font.pixelSize: 13
                        font.family: "monospace"
                    }
                }
            }

            Repeater {
                model: [ { id: "stars", t: "STARS" }, { id: "new", t: "NEW" }, { id: "name", t: "A-Z" } ]
                WaterToggle {
                    required property var modelData
                    width: 76
                    height: 40
                    compact: true
                    glyph: modelData.t
                    level: root.sortBy === modelData.id ? 1.0 : 0.0
                    onClicked: root.sortBy = modelData.id
                }
            }

            WaterToggle {
                width: 96
                height: 40
                compact: true
                glyph: root.loading ? "UPDATING" : "REFRESH"
                level: root.loading ? 1.0 : 0.0
                onClicked: root.refresh()
            }
        }

        Flow {
            width: root.width
            spacing: 6
            Repeater {
                model: root.categories
                WaterToggle {
                    required property var modelData
                    width: Math.max(64, modelData.length * 8 + 28)
                    height: 28
                    compact: true
                    glyph: modelData.toUpperCase()
                    level: root.category === modelData ? 1.0 : 0.0
                    onClicked: root.category = modelData
                }
            }
        }

        Text {
            width: root.width
            wrapMode: Text.WordWrap
            visible: root.status !== "" || root.all.length === 0
            text: root.status !== "" ? root.status : "No plugins yet. Press REFRESH to download the catalog."
            color: "#9fd2ee"
            font.pixelSize: 11
            font.family: "monospace"
        }
    }

    // ---------- cards ----------
    GridView {
        id: grid
        x: 0
        y: head.height + 10
        width: root.width
        height: Math.max(120, root.height - y)
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        readonly property int cols: Math.max(1, Math.floor(width / 300))
        cellWidth: Math.floor(width / cols)
        cellHeight: 356
        model: root.filtered

        delegate: Item {
            id: card
            required property var modelData
            // installed? (re-evaluates when the plugin list changes)
            readonly property var inst: root.store ? root.store.byId(modelData.id) : null
            width: grid.cellWidth
            height: grid.cellHeight

            Rectangle {
                id: box
                anchors.fill: parent
                anchors.margins: 6
                radius: 16
                color: "#22081c3a"
                border.width: 1
                border.color: "#44d8f2ff"

                // preview image
                Rectangle {
                    x: 8
                    y: 8
                    width: box.width - 16
                    height: 140
                    radius: 10
                    color: "#33071a36"
                    clip: true

                    Image {
                        id: img
                        anchors.fill: parent
                        source: card.modelData.previewThumbnail !== "" ? card.modelData.previewThumbnail : card.modelData.previewImage
                        asynchronous: true
                        smooth: true
                        fillMode: Image.PreserveAspectCrop
                        sourceSize.width: 640
                        visible: status === Image.Ready
                    }
                    Text {
                        visible: img.status !== Image.Ready
                        anchors.centerIn: parent
                        text: card.modelData.initials
                        color: "#9fd2ee"
                        font.pixelSize: 34
                        font.bold: true
                        font.family: "monospace"
                    }

                    // category and verification badges
                    Rectangle {
                        visible: card.modelData.category !== ""
                        x: 8
                        y: 8
                        width: catText.width + 16
                        height: 20
                        radius: 10
                        color: "#aa0a1f3d"
                        Text {
                            id: catText
                            anchors.centerIn: parent
                            text: card.modelData.category.toUpperCase()
                            color: "#f2fbff"
                            font.pixelSize: 9
                            font.letterSpacing: 1
                            font.family: "monospace"
                        }
                    }
                    Rectangle {
                        visible: card.modelData.verificationStatus !== ""
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        y: 8
                        width: verText.width + 16
                        height: 20
                        radius: 10
                        color: card.modelData.verificationStatus === "verified" ? "#cc1d7a4a" : "#cc5a4a1a"
                        Text {
                            id: verText
                            anchors.centerIn: parent
                            text: card.modelData.verificationStatus.toUpperCase()
                            color: "#f2fbff"
                            font.pixelSize: 9
                            font.letterSpacing: 1
                            font.family: "monospace"
                        }
                    }
                }

                // name, author, stars
                Text {
                    x: 14
                    y: 156
                    width: box.width - 28 - 60
                    elide: Text.ElideRight
                    text: card.modelData.name
                    color: "#f2fbff"
                    font.pixelSize: 15
                    font.bold: true
                    font.family: "monospace"
                }
                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    y: 158
                    text: "★ " + card.modelData.stars
                    color: "#ffe39a"
                    font.pixelSize: 12
                    font.family: "monospace"
                }
                Text {
                    x: 14
                    y: 178
                    width: box.width - 28
                    elide: Text.ElideRight
                    text: card.modelData.author + (card.modelData.version !== "" ? "   v" + card.modelData.version : "")
                    color: "#9fd2ee"
                    font.pixelSize: 10
                    font.family: "monospace"
                }
                Text {
                    x: 14
                    y: 196
                    width: box.width - 28
                    height: 54
                    wrapMode: Text.WordWrap
                    maximumLineCount: 4
                    elide: Text.ElideRight
                    text: card.modelData.description
                    color: "#d8f0fc"
                    font.pixelSize: 11
                    font.family: "monospace"
                }

                // tags
                Row {
                    x: 14
                    y: 258
                    spacing: 6
                    Repeater {
                        model: card.modelData.tags.slice(0, 3)
                        Rectangle {
                            required property string modelData
                            width: tagText.width + 12
                            height: 18
                            radius: 9
                            color: "#2258b8ff"
                            Text {
                                id: tagText
                                anchors.centerIn: parent
                                text: "#" + parent.modelData
                                color: "#bfe6fa"
                                font.pixelSize: 9
                                font.family: "monospace"
                            }
                        }
                    }
                }

                // installed badge
                Text {
                    visible: card.inst !== null
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    y: 261
                    text: card.inst && card.inst.enabled ? "INSTALLED · ON" : "INSTALLED"
                    color: "#9ff5c4"
                    font.pixelSize: 9
                    font.letterSpacing: 1
                    font.family: "monospace"
                }

                // actions
                Row {
                    id: actions
                    x: 10
                    y: box.height - 46
                    spacing: 8
                    readonly property bool canRemove: card.inst !== null && card.inst.source === "third-party"
                    readonly property real pillW: (box.width - 20 - (canRemove ? 16 : 8)) / (canRemove ? 3 : 2)

                    WaterToggle {
                        width: actions.pillW
                        height: 36
                        compact: true
                        unavailable: actProc.running
                        glyph: card.inst === null
                               ? (root.confirmId === card.modelData.id && root.confirmKind === "install" ? "TAP AGAIN" : "INSTALL")
                               : (card.inst.enabled ? "ENABLED" : "ENABLE")
                        level: card.inst !== null && card.inst.enabled ? 1.0 : 0.0
                        onClicked: {
                            if (card.inst !== null) root.store.request(card.modelData.id)
                            else if (card.modelData.repoUrl !== "") root.ask(card.modelData.id, "install", ["install", card.modelData.repoUrl])
                            else root.status = "This plugin has no repository address in the catalog"
                        }
                    }
                    WaterToggle {
                        width: actions.pillW
                        height: 36
                        compact: true
                        glyph: "GITHUB"
                        unavailable: card.modelData.repoUrl === ""
                        onClicked: {
                            opener.command = ["xdg-open", card.modelData.repoUrl]
                            opener.running = true
                        }
                    }
                    WaterToggle {
                        visible: actions.canRemove
                        width: actions.pillW
                        height: 36
                        compact: true
                        unavailable: actProc.running
                        glyph: root.confirmId === card.modelData.id && root.confirmKind === "remove" ? "TAP AGAIN" : "REMOVE"
                        onClicked: root.ask(card.modelData.id, "remove", ["remove", card.modelData.id])
                    }
                }
            }
        }
    }

    Text {
        visible: root.all.length > 0 && root.filtered.length === 0
        x: 0
        y: grid.y + 20
        text: "No plugin matches this search."
        color: "#9fd2ee"
        font.pixelSize: 12
        font.family: "monospace"
    }
}
