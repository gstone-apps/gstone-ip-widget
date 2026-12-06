// gStone IP Widget
import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Window {
    id: aboutWindow

    property string versionText: ""
    property string dateText: ""

    width: 420
    height: 460
    flags: Qt.Dialog
    title: "About gStone IP Widget"
    color: Kirigami.Theme.backgroundColor

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 24
        spacing: 10

        Image {
            Layout.alignment: Qt.AlignHCenter
            source: Qt.resolvedUrl("../images/gstone.svg")
            sourceSize.width: 88
            sourceSize.height: 88
            fillMode: Image.PreserveAspectFit
        }

        QQC.Label {
            Layout.alignment: Qt.AlignHCenter
            text: "gStone IP Widget"
            font.bold: true
            font.pixelSize: 22
            color: Kirigami.Theme.textColor
        }

        QQC.Label {
            Layout.alignment: Qt.AlignHCenter
            text: aboutWindow.versionText + " · " + aboutWindow.dateText
            font.pixelSize: 16
            color: Kirigami.Theme.textColor
        }

        QQC.Label {
            Layout.fillWidth: true
            text: "A gStone app. Shows this machine's IPv4 addresses in the panel."
            wrapMode: Text.Wrap
            horizontalAlignment: Text.AlignHCenter
            color: Kirigami.Theme.textColor
        }

        QQC.Label {
            Layout.alignment: Qt.AlignHCenter
            text: "<a href=\"https://ko-fi.com/fletchgstoneapps\">ko-fi.com/fletchgstoneapps</a>"
            textFormat: Text.RichText
            font.pixelSize: 16
            onLinkActivated: function (link) {
                Qt.openUrlExternally(link)
            }
            color: Kirigami.Theme.textColor

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Qt.openUrlExternally("https://ko-fi.com/fletchgstoneapps")
            }
        }

        QQC.Label {
            Layout.alignment: Qt.AlignHCenter
            text: "GPL-3.0-or-later"
            opacity: 0.75
            color: Kirigami.Theme.textColor
        }

        Item {
            Layout.fillHeight: true
        }

        QQC.Button {
            Layout.alignment: Qt.AlignHCenter
            text: "Close"
            onClicked: aboutWindow.close()
        }
    }
}
