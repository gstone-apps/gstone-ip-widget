// gStone IP Widget
import QtQuick
import QtQuick.Controls as QQC
import org.kde.kirigami as Kirigami

Window {
    id: loginPopup

    property rect anchorRect

    width: 460
    height: Math.min(520, Math.max(160, loginColumn.implicitHeight + 36))
    flags: Qt.Dialog | Qt.WindowStaysOnTopHint
    title: "gStone IP Widget"
    color: Kirigami.Theme.backgroundColor

    function showMessage(message) {
        loginText.text = message
        var geo = anchorRect
        if (geo && geo.width > 0) {
            loginPopup.x = geo.x + Math.max(16, geo.width - loginPopup.width - 24)
            loginPopup.y = geo.y + 48
        }
        loginPopup.show()
        loginPopup.raise()
        closeTimer.restart()
    }

    Timer {
        id: closeTimer
        interval: 20000
        onTriggered: loginPopup.close()
    }

    Column {
        id: loginColumn
        x: 18
        y: 16
        width: loginPopup.width - 36
        spacing: 12

        QQC.Label {
            width: parent.width
            text: "Since last login"
            font.bold: true
            font.pixelSize: 18
            color: Kirigami.Theme.textColor
        }

        QQC.Label {
            id: loginText
            width: parent.width
            wrapMode: Text.Wrap
            font.pixelSize: 16
            color: Kirigami.Theme.textColor
        }

        QQC.Button {
            text: "OK"
            onClicked: loginPopup.close()
        }
    }
}
