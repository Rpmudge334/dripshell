import QtQuick
import QtQuick.Window
import "dotglyphs.js" as Dots

// Section logo made of round dots on a 13x13 grid. The grid step is a whole number of
// screen pixels, so every dot and gap has the same size.
Item {
    id: glyph

    property string name: ""
    property real size: 45
    property color ink: "white"
    property color accent: "#D71921"
    readonly property var rows: Dots.rows(name)
    readonly property real dpr: Screen.devicePixelRatio > 0 ? Screen.devicePixelRatio : 1
    readonly property real cell: Math.max(2, Math.round(size * dpr / 13)) / dpr

    width: cell * 13
    height: width

    Repeater {
        model: 169
        Rectangle {
            required property int index
            readonly property string dot: glyph.rows[Math.floor(index / 13)].charAt(index % 13)
            visible: dot !== "."
            width: glyph.cell * 0.74
            height: width
            radius: width / 2
            antialiasing: true
            x: (index % 13 + 0.13) * glyph.cell
            y: (Math.floor(index / 13) + 0.13) * glyph.cell
            color: dot === "r" ? Qt.lighter(glyph.accent, 1.2) : glyph.ink
        }
    }
}
