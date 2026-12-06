// gStone IP Widget
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kquickcontrolsaddons as KQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as Plasma5Support
import org.kde.plasma.plasmoid
import "IpParse.js" as IpParse

PlasmoidItem {
    id: root

    readonly property string widgetVersion: "v0.1"
    readonly property string widgetDate: "6 Dec 2026"
    readonly property int textSize: {
        var n = Number(Plasmoid.configuration.textSize)
        if (!n || n < 12)
            return 16
        if (n > 32)
            return 32
        return n
    }
    readonly property bool compactMode: Plasmoid.configuration.compactMode !== false
    readonly property bool useIcons: Plasmoid.configuration.useIcons !== false
    readonly property bool loginNotice: Plasmoid.configuration.loginNotice !== false
    readonly property bool showPublicIp: Plasmoid.configuration.showPublicIp === true

    property var detected: []
    property var shown: []
    property var connectionActions: []
    property string publicAddress: ""
    property string publicState: ""
    property string addressTip: "No IPv4 address yet"
    property string copyNote: ""
    property bool menuReady: false
    property bool menuSync: false
    property bool loginCheckDone: false
    property bool localBusy: false
    property bool publicBusy: false

    toolTipMainText: "gStone IP Widget " + widgetVersion
    toolTipSubText: (copyNote.length > 0 ? copyNote + "\n" : "") + widgetDate + "\n" + addressTip
    toolTipTextFormat: 0

    readonly property int sizeFallback: Kirigami.Units.gridUnit * 10

    function takenSize(value) {
        var n = Number(value)
        if (!isFinite(n) || n < 1)
            return sizeFallback
        return n
    }

    Layout.minimumWidth: takenSize(compactRepresentationItem ? compactRepresentationItem.Layout.minimumWidth : 0)
    Layout.preferredWidth: takenSize(compactRepresentationItem ? compactRepresentationItem.Layout.preferredWidth : 0)
    Layout.minimumHeight: takenSize(compactRepresentationItem ? compactRepresentationItem.Layout.minimumHeight : 0)
    Layout.preferredHeight: takenSize(compactRepresentationItem ? compactRepresentationItem.Layout.preferredHeight : 0)
    implicitWidth: Layout.preferredWidth
    implicitHeight: Layout.preferredHeight

    // Plasma leaves the compact view unbuilt unless a full view also exists.
    // The panel stays on the compact view.
    fullRepresentation: Item {
        implicitWidth: Kirigami.Units.gridUnit * 10
        implicitHeight: Kirigami.Units.gridUnit * 4
        Layout.minimumWidth: implicitWidth
        Layout.minimumHeight: implicitHeight
        Layout.preferredWidth: implicitWidth
        Layout.preferredHeight: implicitHeight
    }
    preferredRepresentation: compactRepresentation
    compactRepresentation: CompactView {
        shownRows: root.shown
        textSize: root.textSize
        useIcons: root.useIcons
        onCopyRequested: root.copyCompact()
    }
    activationTogglesExpanded: false

    Plasmoid.icon: "network-wired"
    Plasmoid.status: PlasmaCore.Types.ActiveStatus

    KQuick.Clipboard {
        id: clipboard
    }

    AboutWindow {
        id: aboutWindow
        versionText: root.widgetVersion
        dateText: root.widgetDate
    }

    LoginPopup {
        id: loginPopup
        anchorRect: root.screenGeometry
    }

    Plasma5Support.DataSource {
        id: localSource
        engine: "executable"
        interval: 0
        onNewData: function (sourceName, data) {
            localSource.disconnectSource(sourceName)
            root.localBusy = false
            localWatchdog.stop()
            root.ingestLocal(data)
        }
    }

    Plasma5Support.DataSource {
        id: publicSource
        engine: "executable"
        interval: 0
        onNewData: function (sourceName, data) {
            publicSource.disconnectSource(sourceName)
            root.publicBusy = false
            root.ingestPublic(data)
        }
    }

    Timer {
        id: localTimer
        interval: 3000
        repeat: true
        running: false
        onTriggered: root.pollLocal()
    }

    Timer {
        id: localWatchdog
        interval: 8000
        onTriggered: root.localBusy = false
    }

    Timer {
        id: publicTimer
        interval: 300000
        repeat: true
        running: root.showPublicIp
        onTriggered: root.pollPublic()
    }

    Timer {
        id: copyNoteTimer
        interval: 1600
        onTriggered: root.copyNote = ""
    }

    PlasmaCore.Action {
        id: copyFullAction
        text: "Copy full"
        icon.name: "edit-copy"
        onTriggered: root.copyFull()
    }

    PlasmaCore.Action {
        id: sepAfterCopy
        isSeparator: true
    }

    PlasmaCore.ActionGroup {
        id: lengthGroup
    }

    PlasmaCore.Action {
        id: shortAction
        text: "Short addresses"
        checkable: true
        checked: true
        actionGroup: lengthGroup
        onTriggered: root.setCompact(true)
    }

    PlasmaCore.Action {
        id: fullAction
        text: "Full addresses"
        checkable: true
        actionGroup: lengthGroup
        onTriggered: root.setCompact(false)
    }

    PlasmaCore.ActionGroup {
        id: markGroup
    }

    PlasmaCore.Action {
        id: iconsAction
        text: "Icons"
        checkable: true
        checked: true
        actionGroup: markGroup
        onTriggered: root.setUseIcons(true)
    }

    PlasmaCore.Action {
        id: labelsAction
        text: "Text labels"
        checkable: true
        actionGroup: markGroup
        onTriggered: root.setUseIcons(false)
    }

    PlasmaCore.Action {
        id: sepAfterDisplay
        isSeparator: true
    }

    PlasmaCore.Action {
        id: smallerAction
        text: "Smaller text"
        icon.name: "format-font-size-less"
        onTriggered: root.changeTextSize(-2)
    }

    PlasmaCore.Action {
        id: largerAction
        text: "Larger text"
        icon.name: "format-font-size-more"
        onTriggered: root.changeTextSize(2)
    }

    PlasmaCore.Action {
        id: sizeAction
        text: "Text size: 16"
        enabled: false
    }

    PlasmaCore.Action {
        id: sepAfterSize
        isSeparator: true
    }

    PlasmaCore.Action {
        id: loginAction
        text: "Login pop-up"
        checkable: true
        checked: true
        onTriggered: function (checked) {
            root.setLoginNotice(checked)
        }
    }

    PlasmaCore.Action {
        id: publicAction
        text: "Public IP"
        checkable: true
        onTriggered: function (checked) {
            root.setShowPublicIp(checked)
        }
    }

    PlasmaCore.Action {
        id: sepAfterOptions
        isSeparator: true
    }

    PlasmaCore.Action {
        id: sepBeforeAbout
        isSeparator: true
    }

    PlasmaCore.Action {
        id: aboutAction
        text: "About gStone IP Widget"
        icon.name: "help-about"
        onTriggered: aboutWindow.show()
    }

    PlasmaCore.Action {
        id: versionAction
        enabled: false
    }

    Component {
        id: connectionActionComponent

        PlasmaCore.Action {
            property string iface: ""
            checkable: true
            visible: false
            onTriggered: function (checked) {
                root.setConnectionShown(iface, checked)
            }
        }
    }

    Connections {
        target: Plasmoid
        function onContextualActionsAboutToShow() {
            root.prepareMenu()
        }
        function onActivated() {
            root.copyCompact()
        }
    }

    onShowPublicIpChanged: {
        if (!showPublicIp) {
            publicAddress = ""
            publicState = ""
            refreshShown()
            return
        }
        publicState = "pending"
        refreshShown()
        pollPublic()
    }

    Component.onCompleted: {
        buildMenu()
        menuReady = true
        hideConfigure()
        prepareMenu()
        pollLocal()
        localTimer.start()
        if (showPublicIp) {
            publicState = "pending"
            pollPublic()
        }
    }

    function hideConfigure() {
        Plasmoid.hasConfigurationInterface = false
        var configure = Plasmoid.internalAction("configure")
        if (configure)
            configure.visible = false
    }

    function buildMenu() {
        var pool = []
        for (var i = 0; i < 16; i++)
            pool.push(connectionActionComponent.createObject(root))
        connectionActions = pool

        var ordered = [copyFullAction, sepAfterCopy, shortAction, fullAction, iconsAction, labelsAction, sepAfterDisplay]
        for (var j = 0; j < pool.length; j++)
            ordered.push(pool[j])
        ordered.push(sepAfterSize)
        ordered.push(smallerAction)
        ordered.push(largerAction)
        ordered.push(sizeAction)
        ordered.push(sepAfterOptions)
        ordered.push(loginAction)
        ordered.push(publicAction)
        ordered.push(sepBeforeAbout)
        ordered.push(aboutAction)
        ordered.push(versionAction)
        for (var k = 0; k < ordered.length; k++)
            Plasmoid.contextualActions.push(ordered[k])
    }

    function hiddenList() {
        var value = Plasmoid.configuration.hiddenConnections
        var out = []
        if (!value)
            return out
        for (var i = 0; i < value.length; i++)
            out.push(String(value[i]))
        return out
    }

    function labelFor(item, group) {
        var count = 0
        for (var i = 0; i < group.length; i++) {
            if (group[i].kind === item.kind)
                count++
        }
        if (count > 1)
            return item.label + " " + item.iface
        return item.label
    }

    function decorate(item, group) {
        var copy = {
            iface: item.iface,
            kind: item.kind,
            label: item.label,
            address: item.address,
            icon: item.icon,
            valid: item.valid,
            status: item.status || "",
            displayLabel: labelFor(item, group)
        }
        if (copy.valid)
            copy.shownText = compactMode ? IpParse.lastPart(copy.address) : copy.address
        else if (copy.status === "pending")
            copy.shownText = "…"
        else
            copy.shownText = "unavailable"
        return copy
    }

    function refreshShown() {
        var hidden = hiddenList()
        var visibleLocals = []
        for (var i = 0; i < detected.length; i++) {
            if (hidden.indexOf(detected[i].iface) < 0)
                visibleLocals.push(detected[i])
        }
        var rows = []
        for (var j = 0; j < visibleLocals.length; j++)
            rows.push(decorate(visibleLocals[j], visibleLocals))
        if (showPublicIp) {
            var pub = IpParse.publicItem(publicAddress, publicState)
            pub.displayLabel = "Public"
            if (pub.valid)
                pub.shownText = compactMode ? IpParse.lastPart(pub.address) : pub.address
            else
                pub.shownText = publicState === "pending" ? "…" : "unavailable"
            rows.push(pub)
        }
        shown = rows

        var tip = []
        for (var t = 0; t < rows.length; t++)
            tip.push(rows[t].displayLabel + " " + (rows[t].valid ? rows[t].address : rows[t].shownText))
        if (tip.length === 0)
            tip.push("No IPv4 address")
        tip.push("Left-click copies the short address")
        addressTip = tip.join("\n")
        if (menuReady)
            prepareMenu()
    }

    function prepareMenu() {
        if (!menuReady)
            return
        menuSync = true
        hideConfigure()
        shortAction.checked = compactMode
        fullAction.checked = !compactMode
        iconsAction.checked = useIcons
        labelsAction.checked = !useIcons
        loginAction.checked = loginNotice
        publicAction.checked = showPublicIp
        sizeAction.text = "Text size: " + textSize
        versionAction.text = widgetVersion + " · " + widgetDate
        smallerAction.enabled = textSize > 12
        largerAction.enabled = textSize < 32

        var hidden = hiddenList()
        for (var i = 0; i < connectionActions.length; i++) {
            var action = connectionActions[i]
            if (i < detected.length) {
                var item = detected[i]
                action.iface = item.iface
                action.text = "Show " + item.label + " (" + item.iface + ")"
                action.checked = hidden.indexOf(item.iface) < 0
                action.visible = true
                action.enabled = true
            } else {
                action.iface = ""
                action.visible = false
                action.enabled = false
            }
        }
        menuSync = false
    }

    function setCompact(value) {
        if (menuSync)
            return
        Plasmoid.configuration.compactMode = value
        refreshShown()
    }

    function setUseIcons(value) {
        if (menuSync)
            return
        Plasmoid.configuration.useIcons = value
        refreshShown()
    }

    function setLoginNotice(value) {
        if (menuSync)
            return
        Plasmoid.configuration.loginNotice = value
    }

    function setShowPublicIp(value) {
        if (menuSync)
            return
        Plasmoid.configuration.showPublicIp = value
    }

    function setConnectionShown(iface, shownNow) {
        if (menuSync || !iface)
            return
        var list = hiddenList()
        var idx = list.indexOf(iface)
        if (shownNow && idx >= 0)
            list.splice(idx, 1)
        if (!shownNow && idx < 0)
            list.push(iface)
        Plasmoid.configuration.hiddenConnections = list.slice()
        refreshShown()
    }

    function changeTextSize(delta) {
        var next = textSize + delta
        if (next < 12)
            next = 12
        if (next > 32)
            next = 32
        Plasmoid.configuration.textSize = next
        prepareMenu()
    }

    function collectCommand() {
        var path = String(Qt.resolvedUrl("../code/collect-ips.sh"))
        if (path.indexOf("file://") === 0)
            path = decodeURIComponent(path.substring(7))
        if (path.length === 0 || path.indexOf(":") >= 0)
            return ""
        return "sh '" + path.replace(/'/g, "'\\''") + "'"
    }

    function pollLocal() {
        if (localBusy)
            return
        var command = collectCommand()
        if (command.length === 0)
            return
        localBusy = true
        localWatchdog.restart()
        localSource.connectSource(command)
    }

    function pollPublic() {
        if (!showPublicIp || publicBusy)
            return
        publicBusy = true
        publicSource.connectSource("curl -4 -fsS --max-time 5 https://api.ipify.org || wget -4 -qO- -T 5 https://api.ipify.org")
    }

    function ingestLocal(data) {
        var stdout = data && data["stdout"] !== undefined ? String(data["stdout"]) : ""
        var parsed = IpParse.parseLocal(stdout)
        if (!parsed.ok)
            return
        detected = parsed.items
        refreshShown()
        maybeLoginNotice(parsed.items)
    }

    function ingestPublic(data) {
        var stdout = data && data["stdout"] !== undefined ? String(data["stdout"]) : ""
        var ip = IpParse.cleanPublic(stdout)
        publicAddress = ip
        publicState = ip.length > 0 ? "ready" : "unavailable"
        refreshShown()
    }

    function maybeLoginNotice(items) {
        var raw = IpParse.snapshotJson(items)
        if (!loginCheckDone) {
            loginCheckDone = true
            var previous = String(Plasmoid.configuration.lastSnapshot || "")
            Plasmoid.configuration.lastSnapshot = raw
            if (loginNotice && previous.length > 0) {
                var messages = IpParse.loginMessages(previous, items)
                if (messages.length > 0)
                    loginPopup.showMessage(messages.join("\n"))
            }
            return
        }
        if (String(Plasmoid.configuration.lastSnapshot || "") !== raw)
            Plasmoid.configuration.lastSnapshot = raw
    }

    function copyCompact() {
        copyText(IpParse.copyLines(shown, false))
    }

    function copyFull() {
        copyText(IpParse.copyLines(shown, true))
    }

    function copyText(text) {
        if (!text) {
            copyNote = "Nothing to copy"
            copyNoteTimer.restart()
            return
        }
        clipboard.content = text
        copyNote = "Copied"
        copyNoteTimer.restart()
    }
}
