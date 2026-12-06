// gStone IP Widget
.pragma library

var KIND_ORDER = {
    wired: 0,
    wifi: 1,
    tailscale: 2,
    public: 3
}

var KIND_LABEL = {
    wired: "Wired",
    wifi: "WiFi",
    tailscale: "Tailscale",
    public: "Public"
}

var KIND_ICON = {
    wired: "network-wired-symbolic",
    wifi: "network-wireless-symbolic",
    tailscale: "network-vpn-symbolic",
    public: "network-connect-symbolic"
}

function isIpv4(text) {
    if (typeof text !== "string")
        return false
    var parts = text.split(".")
    if (parts.length !== 4)
        return false
    for (var i = 0; i < 4; i++) {
        if (!/^\d{1,3}$/.test(parts[i]))
            return false
        var n = parseInt(parts[i], 10)
        if (n < 0 || n > 255)
            return false
    }
    return true
}

function lastPart(ip) {
    if (!isIpv4(ip))
        return ""
    return ip.slice(ip.lastIndexOf("."))
}

function usableAddress(addr) {
    if (!isIpv4(addr))
        return false
    if (addr === "0.0.0.0")
        return false
    if (addr.indexOf("127.") === 0)
        return false
    if (addr.indexOf("169.254.") === 0)
        return false
    return true
}

function kindLabel(kind) {
    return KIND_LABEL[kind] || kind
}

function makeItem(iface, kind, address) {
    return {
        iface: iface,
        kind: kind,
        label: kindLabel(kind),
        address: address,
        icon: KIND_ICON[kind] || "network-wired-symbolic",
        valid: usableAddress(address)
    }
}

function parseLocal(stdout) {
    var text = String(stdout || "")
    var sep = text.indexOf("---GS---")
    if (sep < 0)
        return { ok: false, items: [] }
    var jsonPart = text.slice(0, sep)
    var kindPart = text.slice(sep + "---GS---".length)
    var start = jsonPart.indexOf("[")
    var end = jsonPart.lastIndexOf("]")
    if (start < 0 || end < start)
        return { ok: false, items: [] }

    var records
    try {
        records = JSON.parse(jsonPart.slice(start, end + 1))
    } catch (e) {
        return { ok: false, items: [] }
    }
    if (!Array.isArray(records))
        return { ok: false, items: [] }

    var kinds = {}
    var lines = kindPart.split("\n")
    for (var i = 0; i < lines.length; i++) {
        var line = lines[i].trim()
        if (line.length === 0)
            continue
        var bits = line.split(/\s+/)
        if (bits.length < 2)
            continue
        if (bits[1] !== "wired" && bits[1] !== "wifi" && bits[1] !== "tailscale")
            continue
        kinds[bits[0]] = bits[1]
    }

    var byIface = {}
    for (var r = 0; r < records.length; r++) {
        var rec = records[r]
        if (!rec || typeof rec.ifname !== "string")
            continue
        var kind = kinds[rec.ifname]
        if (!kind)
            continue
        var infos = rec.addr_info || []
        for (var a = 0; a < infos.length; a++) {
            var info = infos[a]
            if (!info)
                continue
            if (info.family && info.family !== "inet")
                continue
            if (info.scope && info.scope !== "global")
                continue
            var local = String(info.local || "")
            if (!usableAddress(local))
                continue
            if (!byIface[rec.ifname])
                byIface[rec.ifname] = makeItem(rec.ifname, kind, local)
            break
        }
    }

    var items = []
    for (var name in byIface)
        items.push(byIface[name])
    items.sort(function (a, b) {
        var delta = (KIND_ORDER[a.kind] || 9) - (KIND_ORDER[b.kind] || 9)
        if (delta !== 0)
            return delta
        return a.iface < b.iface ? -1 : (a.iface > b.iface ? 1 : 0)
    })
    return { ok: true, items: items }
}

function cleanPublic(stdout) {
    var line = String(stdout || "").trim().split(/\s+/)[0] || ""
    if (!usableAddress(line))
        return ""
    return line
}

function publicItem(address, status) {
    var item = makeItem("public", "public", address || "")
    item.status = status || ""
    item.valid = usableAddress(address)
    return item
}

function snapshotJson(items) {
    var snap = {}
    for (var i = 0; i < items.length; i++) {
        var item = items[i]
        if (!item.valid || item.kind === "public")
            continue
        snap[item.iface] = {
            kind: item.kind,
            address: item.address,
            label: item.label
        }
    }
    return JSON.stringify(snap)
}

function kindCount(map, kind) {
    var count = 0
    for (var iface in map) {
        if (map[iface] && map[iface].kind === kind)
            count++
    }
    return count
}

function displayName(map, iface) {
    var entry = map[iface]
    if (!entry)
        return iface
    if (kindCount(map, entry.kind) > 1)
        return entry.label + " " + iface
    return entry.label
}

function loginMessages(previousJson, items) {
    var previousText = String(previousJson || "")
    if (previousText.length === 0)
        return []
    var prev
    try {
        prev = JSON.parse(previousText)
    } catch (e) {
        return []
    }
    if (!prev || typeof prev !== "object" || Array.isArray(prev))
        return []

    var current = {}
    for (var i = 0; i < items.length; i++) {
        var item = items[i]
        if (!item.valid || item.kind === "public")
            continue
        current[item.iface] = {
            kind: item.kind,
            address: item.address,
            label: item.label
        }
    }

    var messages = []
    for (var iface in current) {
        var was = prev[iface]
        var now = current[iface]
        if (!was || !was.address || was.address === now.address)
            continue
        if (!usableAddress(was.address))
            continue
        messages.push(displayName(current, iface) + " changed: " + lastPart(was.address) + " is now " + lastPart(now.address))
    }

    var prevKinds = {}
    var currKinds = {}
    for (var prevIface in prev) {
        if (prev[prevIface] && prev[prevIface].kind)
            prevKinds[prev[prevIface].kind] = true
    }
    for (var currIface in current)
        currKinds[current[currIface].kind] = true

    for (var kind in prevKinds) {
        if (!currKinds[kind]) {
            messages.push(kindLabel(kind) + " is down")
            continue
        }
        for (var goneIface in prev) {
            if (!prev[goneIface] || prev[goneIface].kind !== kind)
                continue
            if (!current[goneIface])
                messages.push(kindLabel(kind) + " " + goneIface + " is down")
        }
    }
    return messages
}

function copyLines(items, full) {
    var valid = []
    for (var i = 0; i < items.length; i++) {
        if (items[i].valid)
            valid.push(items[i])
    }
    if (valid.length === 0)
        return ""
    if (valid.length === 1)
        return full ? valid[0].address : lastPart(valid[0].address)
    var lines = []
    for (var j = 0; j < valid.length; j++) {
        var item = valid[j]
        var name = item.displayLabel || item.label
        lines.push(name + " " + (full ? item.address : lastPart(item.address)))
    }
    return lines.join("\n")
}
