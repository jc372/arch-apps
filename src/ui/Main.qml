import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Pick what to install, remove or run; review every command; then watch it happen. The commands come from
// jigs, so what the review shows is exactly what runs.
ApplicationWindow {
    id: window
    width: 1180
    height: 800
    visible: true
    title: "Jigs"

    property string category: "All"
    property var choices: ({})                 // id -> "install" | "remove" | "run"
    readonly property var order: ["thinhammer tools", "Gaming", "Emulators", "Games", "Streaming", "Browsers", "Communication",
        "Media", "Office & notes", "Security & privacy", "Network & sync", "AI & agents", "Development",
        "System", "Fixes"]

    function choiceCount() { return Object.keys(choices).length }
    function toggle(id, action) {
        const next = Object.assign({}, choices)
        if (next[id]) delete next[id]; else next[id] = action
        choices = next
    }
    function idsFor(action) { return Object.keys(choices).filter(id => choices[id] === action) }
    function count(cat) { return backend.items.filter(i => cat === "All" || i.category === cat).length }
    function shown() {
        const q = search.text.toLowerCase()
        return backend.items.filter(i => (category === "All" || i.category === category)
            && (q === "" || (i.name + " " + i.summary + " " + i.from).toLowerCase().includes(q)))
            .sort((a, b) => order.indexOf(a.category) - order.indexOf(b.category) || rank(a) - rank(b) || a.name.localeCompare(b.name))
    }
    // The chosen jigs that reach outside the distro's own repos: the review names them and asks.
    function outside() {
        return backend.items.filter(i => (choices[i.id] === "install" || choices[i.id] === "run")
            && (i.trust === "third-party" || i.trust === "direct"))
    }
    function rank(i) { return ["distro", "verified", "third-party", "direct", "unsigned"].indexOf(i.trust) }
    function review() {
        acceptOutside.checked = false
        let text = ""
        for (const action of ["install", "remove", "run"]) {
            const ids = idsFor(action)
            if (ids.length) text += backend.plan(action, ids) + "\n"
        }
        planText.text = text.trim()
        reviewPage.open()
    }

    header: ToolBar {
        RowLayout {
            anchors.fill: parent
            anchors.margins: 6
            Label { text: "Jigs"; font.bold: true; font.pointSize: Qt.application.font.pointSize * 1.3 }
            Label {
                text: "reviewed jigs, each one readable before it runs"
                opacity: 0.7
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            TextField { id: search; placeholderText: "Search"; Layout.preferredWidth: 220 }
            ToolButton {
                text: backend.loading ? "Checking…" : "Refresh"
                enabled: !backend.loading
                onClicked: backend.refresh()
            }
            ToolButton {
                text: "Update catalog"
                enabled: !backend.running && backend.catalog.canUpdate === true
                ToolTip.visible: hovered
                ToolTip.text: backend.catalog.canUpdate ? "Download the newest signed catalog from thinhammer/jigs"
                    : "This build has no catalog key to check an update with"
                onClicked: {
                    progressPage.updating = true
                    progressPage.open()
                    backend.start("update", [])
                }
            }
            ToolButton {
                text: "ⓘ"
                Accessible.name: "About catalog updates"
                onClicked: catalogInfo.open()
            }
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0
        ListView {
            id: categories
            Layout.preferredWidth: 200
            Layout.fillHeight: true
            model: ["All"].concat(window.order)
            currentIndex: 0
            delegate: ItemDelegate {
                required property string modelData
                required property int index
                width: ListView.view.width
                highlighted: window.category === modelData
                text: modelData.replace("&", "&&") + "  (" + window.count(modelData) + ")"
                onClicked: window.category = modelData
            }
        }
        ToolSeparator { orientation: Qt.Vertical; Layout.fillHeight: true }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0
            Frame {
                id: welcomeBanner
                visible: welcome
                Layout.fillWidth: true
                Layout.margins: 10
                Layout.bottomMargin: 0
                background: Rectangle { radius: 8; color: Qt.alpha(palette.highlight, 0.12); border.color: palette.highlight }
                RowLayout {
                    anchors.fill: parent
                    ColumnLayout {
                        Layout.fillWidth: true
                        Label { text: "Welcome to your new system"; font.bold: true; font.pointSize: Qt.application.font.pointSize * 1.2 }
                        Label {
                            text: "The install gave you the system, the desktop and your laptop's Snapdragon support. Everything else "
                                + "comes from here: pick what you want, and each one shows the exact commands before it runs. "
                                + "This opens once; later, find Jigs in the menu."
                            wrapMode: Text.WordWrap
                            Layout.fillWidth: true
                        }
                    }
                    Button { text: "Got it"; onClicked: welcomeBanner.visible = false }
                }
            }
            // What the last catalog update changed, until dismissed.
            Frame {
                id: catalogNews
                readonly property var c: backend.catalog
                readonly property var counts: [["new", c.new], ["changed", c.changed], ["removed", c.removed]]
                    .filter(p => p[1] && p[1].length).map(p => p[1].length + " " + p[0])
                visible: c.catalog === "downloaded" && !c.seen && (counts.length > 0 || c.shared === true)
                Layout.fillWidth: true
                Layout.margins: 10
                Layout.bottomMargin: 0
                background: Rectangle { radius: 8; color: Qt.alpha(palette.highlight, 0.12); border.color: palette.highlight }
                RowLayout {
                    anchors.fill: parent
                    Label {
                        text: "Catalog updated to " + catalogNews.c.tag + (catalogNews.counts.length ? ": " + catalogNews.counts.join(", ") : "")
                            + "." + (catalogNews.c.shared ? " The shared steps (catalog/lib.sh) changed too." : "")
                            + (catalogNews.counts.length ? " Marked below; \"Show the jig\" shows each change." : "")
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                    Button { text: "Dismiss"; onClicked: backend.dismissCatalogNews() }
                }
            }
            // thinhammer tools: what they are, and where their code is.
            Frame {
                visible: window.category === "thinhammer tools"
                Layout.fillWidth: true
                Layout.margins: 10
                Layout.bottomMargin: 0
                background: Rectangle { radius: 8; color: Qt.alpha(palette.highlight, 0.08); border.color: palette.mid }
                ColumnLayout {
                    anchors.fill: parent
                    Label { text: "thinhammer tools"; font.bold: true; font.pointSize: Qt.application.font.pointSize * 1.15 }
                    Label {
                        text: "Tools by thinhammer, the author of bootaarch and Jigs, made while running Linux on "
                            + "Snapdragon laptops (the ASUS Zenbook A16 and Vivobook S15). Free and open source, MIT license. "
                            + "Each installs from its GitHub release, which has to be signed.<br>"
                            + "<a href=\"https://github.com/thinhammer/shrew\">Shrew</a>: a system monitor that also watches the kernel "
                            + "log for the problems seen on the A16. "
                            + "<a href=\"https://github.com/thinhammer/fixtures\">Fixtures</a>: Plasma panel widgets for AI agent usage, "
                            + "battery and power, and Tailscale. "
                            + "<a href=\"https://github.com/thinhammer/bootaarch\">bootaarch</a>: the installer this system came from. "
                            + "<a href=\"https://github.com/thinhammer/jigs\">Jigs</a>: this app."
                        textFormat: Text.StyledText
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                        onLinkActivated: link => Qt.openUrlExternally(link)
                        HoverHandler { cursorShape: parent.hoveredLink ? Qt.PointingHandCursor : Qt.ArrowCursor }
                    }
                }
            }
            BusyIndicator {
                running: backend.loading && backend.items.length === 0
                visible: running
                Layout.alignment: Qt.AlignCenter
                Layout.topMargin: 80
            }
            Label {
                visible: backend.loading && backend.items.length === 0
                text: "Checking what this computer can install…"
                Layout.alignment: Qt.AlignHCenter
            }
            GridView {
                id: grid
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.margins: 10
                clip: true
                cellWidth: width / Math.max(1, Math.floor(width / 380))
                cellHeight: 236
                model: window.shown()
                ScrollBar.vertical: ScrollBar {}
                delegate: Item {
                    required property var modelData
                    width: grid.cellWidth
                    height: grid.cellHeight
                    ItemCard {
                        anchors.fill: parent
                        anchors.margins: 6
                        item: parent.modelData
                        choice: window.choices[parent.modelData.id] || ""
                        onToggle: action => window.toggle(item.id, action)
                        onDetails: {
                            detailsTitle.text = item.name
                            detailsText.text = backend.source(item.id)
                                + (item.mark === "changed" ? "\n\n# ── What the last catalog update changed ──\n\n" + backend.diff(item.id) : "")
                            detailsPage.open()
                        }
                    }
                }
            }
        }
    }

    footer: ToolBar {
        visible: window.choiceCount() > 0
        RowLayout {
            anchors.fill: parent
            anchors.margins: 6
            Label {
                text: [["install", "to install"], ["remove", "to remove"], ["run", "to run"]]
                    .map(p => window.idsFor(p[0]).length ? window.idsFor(p[0]).length + " " + p[1] : "")
                    .filter(s => s).join(", ")
                Layout.fillWidth: true
            }
            Button { text: "Clear"; flat: true; onClicked: window.choices = ({}) }
            Button { text: "Review the commands…"; highlighted: true; onClicked: window.review() }
        }
    }

    // Every command, before anything runs.
    Dialog {
        id: reviewPage
        title: "Exactly what will run"
        modal: true
        anchors.centerIn: parent
        width: window.width * 0.85
        height: window.height * 0.85
        ColumnLayout {
            anchors.fill: parent
            Label {
                text: "\"As root\" steps run together after you type your password once. Lines starting with $ are commands; "
                    + "nothing else runs."
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
            ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                TextArea { id: planText; readOnly: true; font.family: "monospace"; wrapMode: TextEdit.NoWrap }
            }
            Label {
                visible: window.outside().length > 0
                text: "⚠ Outside your distribution's own repos:\n"
                    + window.outside().map(i => "• " + i.name + ": " + i.why).join("\n")
                wrapMode: Text.WordWrap
                color: "#d68a1e"
                Layout.fillWidth: true
            }
            CheckBox {
                id: acceptOutside
                visible: window.outside().length > 0
                text: "I've read these commands and accept software from those sources"
            }
        }
        footer: DialogButtonBox {
            Button { text: "Back"; DialogButtonBox.buttonRole: DialogButtonBox.RejectRole }
            Button {
                text: "Do it"; highlighted: true; DialogButtonBox.buttonRole: DialogButtonBox.AcceptRole
                enabled: window.outside().length === 0 || acceptOutside.checked
            }
        }
        onAccepted: {
            const actions = ["install", "remove", "run"].filter(a => window.idsFor(a).length)
            progressPage.queue = actions
            progressPage.open()
            progressPage.next()
        }
    }

    // The same output a terminal would show, live.
    Dialog {
        id: progressPage
        property var queue: []
        property bool failed: false
        property bool updating: false   // a catalog update, not your choices
        function next() {
            if (queue.length === 0) return
            const action = queue[0]
            queue = queue.slice(1)
            backend.start(action, window.idsFor(action), acceptOutside.checked)
        }
        title: backend.running ? (updating ? "Updating the catalog…" : "Working…") : (failed ? "Something failed: the log says what" : "Done")
        modal: true
        closePolicy: Popup.NoAutoClose
        anchors.centerIn: parent
        width: window.width * 0.85
        height: window.height * 0.85
        onOpened: failed = false
        ScrollView {
            id: logScroll
            anchors.fill: parent
            TextArea {
                text: backend.log
                readOnly: true
                font.family: "monospace"
                wrapMode: TextEdit.NoWrap
                onTextChanged: cursorPosition = length
            }
        }
        Connections {
            target: backend
            function onFinished(ok) {
                if (!ok) { progressPage.failed = true; progressPage.queue = [] }
                else if (progressPage.queue.length) progressPage.next()
            }
        }
        footer: DialogButtonBox {
            Button {
                text: "Close"
                enabled: !backend.running
                DialogButtonBox.buttonRole: DialogButtonBox.AcceptRole
            }
        }
        onAccepted: { if (!failed && !updating) window.choices = ({}); updating = false }
    }

    // Catalog updates in short; the README has the rest.
    Dialog {
        id: catalogInfo
        title: "Catalog updates"
        modal: true
        anchors.centerIn: parent
        width: Math.min(560, window.width * 0.9)
        Label {
            width: parent.width
            wrapMode: Text.WordWrap
            textFormat: Text.StyledText
            text: "Update catalog downloads the newest catalog from thinhammer/jigs. It's used only if it's signed with the "
                + "project's catalog key, and it's kept in a folder only root can change, which is why it asks for your password.<br><br>"
                + "<a href=\"https://github.com/thinhammer/jigs#catalog-updates\">How catalog updates work</a>"
            onLinkActivated: link => Qt.openUrlExternally(link)
            HoverHandler { cursorShape: parent.hoveredLink ? Qt.PointingHandCursor : Qt.ArrowCursor }
        }
        footer: DialogButtonBox { standardButtons: DialogButtonBox.Close }
    }

    // An item's catalog file, as it will run.
    Dialog {
        id: detailsPage
        modal: true
        anchors.centerIn: parent
        width: window.width * 0.8
        height: window.height * 0.8
        header: Label { id: detailsTitle; padding: 12; font.bold: true; font.pointSize: Qt.application.font.pointSize * 1.2 }
        ColumnLayout {
            anchors.fill: parent
            Label {
                text: "This is the whole jig. The shared steps it uses (run, write, installing from a repo or Flathub) are in "
                    + "catalog/lib.sh, and \"Review the commands\" shows the exact result for this computer."
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
            ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                TextArea { id: detailsText; readOnly: true; font.family: "monospace"; wrapMode: TextEdit.NoWrap }
            }
        }
        footer: DialogButtonBox { standardButtons: DialogButtonBox.Close }
    }
}
