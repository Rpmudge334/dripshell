import QtQuick
import QtQuick.Window
import org.kde.kirigami as Kirigami

// Monochrome version of any app icon, made by the graphics chip: a white glyph on a dark disc.
// Shader sources: shaders/mono.vert and mono.frag. Rebuild with qt6-shader-baker:
// qsb --glsl "100 es,120,300 es,330" -o mono.vert.qsb mono.vert   (same for mono.frag)
Item {
    id: mono

    property var source: ""

    Kirigami.Icon {
        id: original
        width: 128
        height: 128
        source: mono.source
        animated: false
    }
    ShaderEffectSource {
        id: picture
        sourceItem: original
        hideSource: true
        visible: false
        textureSize: Qt.size(128, 128)
        smooth: true
    }
    ShaderEffect {
        anchors.fill: parent
        property var source: picture
        property real px: width * Screen.devicePixelRatio
        vertexShader: "shaders/mono.vert.qsb"
        fragmentShader: "shaders/mono.frag.qsb"
    }
}
