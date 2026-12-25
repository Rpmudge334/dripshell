import QtQuick
import org.kde.kirigami as Kirigami

// Same clock as the lock screen and the desktop widget (org.reddot.gooeyclock)
Column {
    id: root
    readonly property real unit: Math.round(Kirigami.Units.gridUnit * 1.35)
    readonly property bool is12h: Qt.locale().timeFormat(Locale.ShortFormat).toLowerCase().includes("a")
    property date now: new Date()
    spacing: unit * 1.1

    Accessible.role: Accessible.StaticText
    Accessible.name: Qt.formatTime(now, Qt.locale(), Locale.ShortFormat) + ", " + day.text

    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }

    GooeyDigits {
        anchors.horizontalCenter: parent.horizontalCenter
        unit: root.unit
        color: "white"
        time: {
            const h = root.is12h ? (root.now.getHours() % 12 || 12) : root.now.getHours();
            return String(h).padStart(2, "0") + String(root.now.getMinutes()).padStart(2, "0");
        }
    }
    Text {
        id: day
        anchors.horizontalCenter: parent.horizontalCenter
        leftPadding: font.letterSpacing   // balances the trailing letter gap
        text: root.now.toLocaleDateString(Qt.locale(), "ddd d MMM").toUpperCase()
        textFormat: Text.PlainText
        color: "white"; opacity: 0.85
        font.family: "Space Grotesk"; font.weight: Font.Medium
        font.pixelSize: Math.round(root.unit * 0.95); font.letterSpacing: Math.round(root.unit * 0.19)
        renderType: Text.NativeRendering
    }
}
