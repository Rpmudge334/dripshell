import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    // Follow the system's 12/24-hour setting, always with two hour digits.
    readonly property bool is12h: Qt.locale().timeFormat(Locale.ShortFormat).toLowerCase().includes("a")
    property string time: ""
    property string date: ""
    function update() {
        const d = new Date();
        const h = is12h ? (d.getHours() % 12 || 12) : d.getHours();
        time = String(h).padStart(2, "0") + String(d.getMinutes()).padStart(2, "0");
        date = d.toLocaleDateString(Qt.locale(), "ddd d MMM").toUpperCase();
    }
    Component.onCompleted: update()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.update() }

    fullRepresentation: Item {
        id: view
        implicitWidth: 480; implicitHeight: 240
        Kirigami.Theme.colorSet: Kirigami.Theme.Window
        Kirigami.Theme.inherit: false
        Accessible.role: Accessible.StaticText
        Accessible.name: root.time.slice(0, 2) + ":" + root.time.slice(2) + ", " + root.date

        readonly property real unit: Math.min(width / 22, height / 9)

        Column {
            anchors.centerIn: parent
            spacing: view.unit * 1.1
            GooeyDigits {
                anchors.horizontalCenter: parent.horizontalCenter
                unit: view.unit
                color: Kirigami.Theme.textColor
                time: root.time
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                // Letter spacing also adds a trailing gap; balance it.
                leftPadding: font.letterSpacing
                text: root.date
                color: Kirigami.Theme.textColor; opacity: 0.7
                font.family: "Space Grotesk"; font.weight: Font.Medium
                font.pixelSize: Math.round(view.unit * 0.95); font.letterSpacing: Math.round(view.unit * 0.19)
                renderType: Text.NativeRendering
            }
        }
    }
}
