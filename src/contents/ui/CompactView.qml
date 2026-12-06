// gStone IP Widget
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

Item {
    id: compactRoot

    property var shownRows: []
    property int textSize: 16
    property bool useIcons: true
    signal copyRequested()

    readonly property bool horizontal: Plasmoid.formFactor !== PlasmaCore.Types.Vertical
    readonly property int fontPx: {
        var wanted = textSize
        var space = horizontal ? compactRoot.height : compactRoot.width
        if (space < 8)
            return wanted
        return Math.max(10, Math.min(wanted, Math.floor(space * 0.62)))
    }
    // Size hints must not depend on the widget's current width or height.
    // The panel was keeping a square because that dependency collapsed to zero.
    readonly property int contentWidth: {
        var rows = shownRows || []
        var count = rows.length
        var icons = (useIcons && count > 0) ? count * (textSize + 6 + Kirigami.Units.smallSpacing) : 0
        var between = Math.max(0, count - 1) * Kirigami.Units.mediumSpacing
        return Math.ceil(textMetrics.advanceWidth + icons + between + Kirigami.Units.mediumSpacing * 2)
    }
    readonly property int contentHeight: textSize + Kirigami.Units.smallSpacing * 2 + 8

    TextMetrics {
        id: textMetrics
        font.pixelSize: compactRoot.textSize
        font.bold: true
        text: {
            var rows = compactRoot.shownRows || []
            if (rows.length === 0)
                return "No IP"
            var parts = []
            for (var i = 0; i < rows.length; i++) {
                var item = rows[i]
                var bit = item.shownText || ""
                if (!compactRoot.useIcons && item.displayLabel)
                    bit = item.displayLabel + " " + bit
                parts.push(bit)
            }
            return parts.join(" ")
        }
    }

    implicitWidth: contentWidth
    implicitHeight: contentHeight
    Layout.minimumWidth: contentWidth
    Layout.preferredWidth: contentWidth
    Layout.minimumHeight: contentHeight
    Layout.preferredHeight: contentHeight
    Layout.fillHeight: true

    Row {
        id: row
        visible: compactRoot.horizontal
        anchors.verticalCenter: parent.verticalCenter
        spacing: Kirigami.Units.mediumSpacing

        Repeater {
            model: compactRoot.shownRows
            delegate: connectionRow
        }

        PlasmaComponents.Label {
            visible: compactRoot.shownRows.length === 0
            text: "No IP"
            font.pixelSize: compactRoot.fontPx
            font.bold: true
            color: Kirigami.Theme.textColor
        }
    }

    Column {
        id: column
        visible: !compactRoot.horizontal
        spacing: Kirigami.Units.smallSpacing

        Repeater {
            model: compactRoot.shownRows
            delegate: connectionRow
        }

        PlasmaComponents.Label {
            visible: compactRoot.shownRows.length === 0
            text: "No IP"
            font.pixelSize: compactRoot.fontPx
            font.bold: true
            color: Kirigami.Theme.textColor
        }
    }

    Component {
        id: connectionRow

        Row {
            spacing: Kirigami.Units.smallSpacing

            Kirigami.Icon {
                visible: compactRoot.useIcons
                source: modelData.icon
                width: compactRoot.fontPx + 6
                height: compactRoot.fontPx + 6
                implicitWidth: compactRoot.fontPx + 6
                implicitHeight: compactRoot.fontPx + 6
            }

            PlasmaComponents.Label {
                visible: !compactRoot.useIcons
                text: modelData.displayLabel
                font.pixelSize: compactRoot.fontPx
                font.bold: true
                color: Kirigami.Theme.textColor
            }

            PlasmaComponents.Label {
                text: modelData.shownText
                font.pixelSize: compactRoot.fontPx
                font.bold: true
                color: Kirigami.Theme.textColor
            }
        }
    }

    TapHandler {
        acceptedButtons: Qt.LeftButton
        cursorShape: Qt.PointingHandCursor
        onTapped: compactRoot.copyRequested()
    }
}
