import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// One jig: what it is, which project's installer it follows, where it comes from on this machine,
// and one button that adds it to (or takes it off) the list of changes to review.
Frame {
    id: card
    required property var item
    property string choice: ""              // "install", "remove", "run" when selected
    signal toggle(string action)
    signal details()

    readonly property bool available: !item.source.startsWith("none")
    readonly property bool isAction: item.installed === "action"
    readonly property bool isInstalled: item.installed === "yes"
    // Installed some other way (its own launcher entry, such as a build in ~/.local/opt): left alone.
    readonly property bool isManual: item.installed === "manual"
    // An x86 app on ARM, through FEX-Emu: a script you read and run yourself. The card only links to it.
    readonly property bool isScript: item.kind === "script"
    // Anything from Omarchy's package repo is marked: it's a separate project from Arch Linux ARM.
    readonly property bool fromOmarchyRepo: (" " + item.repos).includes(" omarchy/")

    function sourceText() {
        if (!available) return item.source.replace(/^none: /, "")
        if (isScript) return "Script you run"
        if (item.source === "flatpak") return "Flathub: " + item.flatpak
        if (item.source === "repos" && fromOmarchyRepo) return "Omarchy's repo"
        if (item.source === "repos") return item.repos
        if (item.origin) return item.origin
        if (item.repos) return item.repos
        return isAction ? "Runs commands" : "Script"
    }
    function projects() {
        return ["Bazzite", "CachyOS", "Omarchy"].filter(p => item.from.includes(p))
    }

    background: Rectangle {
        radius: 8
        color: card.choice ? Qt.alpha(palette.highlight, 0.10) : palette.base
        border.color: card.choice ? palette.highlight : Qt.alpha(palette.text, 0.15)
        border.width: card.choice ? 2 : 1
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 6
        RowLayout {
            Layout.fillWidth: true
            Label {
                text: card.item.name
                font.bold: true
                font.pointSize: Qt.application.font.pointSize * 1.1
                elide: Text.ElideRight
                // As wide as the name needs, so the x86 chip sits right after it.
                Layout.minimumWidth: 0
                Layout.preferredWidth: implicitWidth
            }
            Chip {
                visible: card.isScript
                text: "x86 · runs through FEX-Emu"
                tint: "#1f9e8f"
            }
            Item { Layout.fillWidth: true }
            Chip { visible: card.item.mark === "new"; text: "New"; tint: "#3d7fd6" }
            Chip { visible: card.item.mark === "changed"; text: "Changed"; tint: "#d68a1e" }
            Chip { visible: card.isInstalled; text: "Installed"; tint: "#2e9d5b" }
            Chip { visible: card.isManual; text: "Installed by hand"; tint: "#2e9d5b" }
        }
        Label {
            text: card.item.summary
            wrapMode: Text.WordWrap
            maximumLineCount: 3
            elide: Text.ElideRight
            opacity: 0.85
            Layout.fillWidth: true
        }
        Flow {
            Layout.fillWidth: true
            spacing: 4
            Repeater {
                model: card.projects()
                Chip { required property string modelData; text: "In " + modelData; tint: "#7a5bd6" }
            }
            Chip {
                visible: card.available && (card.item.trust === "third-party" || card.item.trust === "direct" || card.item.trust === "unsigned")
                text: card.item.trust === "unsigned" ? "✖ Unsigned: refused" : card.item.trust === "direct" ? "⚠ Vendor download" : "⚠ Third party"
                tint: card.item.trust === "unsigned" ? "#c0392b" : "#d68a1e"
                HoverHandler { id: trustHover }
                ToolTip.visible: trustHover.hovered
                ToolTip.text: card.item.why
            }
            Chip { visible: card.item.trust === "verified"; text: "✓ Verified publisher"; tint: "#2e9d5b" }
            Chip {
                text: card.sourceText()
                tint: !card.available ? "#c0392b" : card.isScript ? "#1f9e8f" : card.fromOmarchyRepo ? "#d68a1e" : "#3d7fd6"
            }
        }
        // Where it will come from, in words: the full sentence is in the tooltip and the review.
        Label {
            visible: card.available && card.item.where !== ""
            text: card.item.where
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
            font.pointSize: Qt.application.font.pointSize * 0.85
            opacity: 0.7
            Layout.fillWidth: true
            HoverHandler { id: whereHover }
            ToolTip.visible: whereHover.hovered && truncated
            ToolTip.text: card.item.where
        }
        Item { Layout.fillHeight: true }
        RowLayout {
            Layout.fillWidth: true
            Button {
                text: "Show the jig"
                flat: true
                onClicked: card.details()
            }
            Item { Layout.fillWidth: true }
            Button {
                visible: card.isScript
                text: "Open script"
                ToolTip.visible: hovered
                ToolTip.text: card.item.script
                onClicked: Qt.openUrlExternally("file://" + card.item.script)
            }
            Button {
                visible: !card.isScript && !card.isManual && ((card.available && card.item.trust !== "unsigned") || card.isInstalled)
                checkable: true
                checked: card.choice !== ""
                text: card.isAction ? (checked ? "✓ Will run" : "Run")
                    : card.isInstalled ? (checked ? "✓ Will remove" : "Remove")
                    : (checked ? "✓ Will install" : "Install")
                onClicked: card.toggle(card.isAction ? "run" : card.isInstalled ? "remove" : "install")
            }
        }
    }
}
