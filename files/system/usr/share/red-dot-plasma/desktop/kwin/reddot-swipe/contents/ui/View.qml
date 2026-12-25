import QtQuick
import org.kde.kwin as KWin

Item {
    id: view

    readonly property QtObject effect: KWin.SceneView.effect
    readonly property QtObject screen: KWin.SceneView.screen
    // Only the screen the app is on slides
    readonly property bool moves: !!effect.target && effect.target.output === screen
    readonly property real span: width + 45
    readonly property real pos: moves ? effect.pos : 1

    component Windows: Repeater {
        delegate: KWin.WindowThumbnail {
            required property var modelData
            client: modelData
            x: modelData.x - view.screen.geometry.x
            y: modelData.y - view.screen.geometry.y
            width: modelData.width
            height: modelData.height
        }
    }
    component Page: Item {
        property alias windows: repeater.model
        width: view.width
        height: view.height
        clip: true
        KWin.DesktopBackground {
            anchors.fill: parent
            activity: KWin.Workspace.currentActivity
            desktop: KWin.Workspace.currentDesktop
            outputName: view.screen.name
        }
        Windows { id: repeater }
    }

    Rectangle { anchors.fill: parent; color: "black" }
    Page {
        visible: view.moves
        x: Math.round(view.effect.dir * view.pos * view.span)
        windows: view.effect.oldView
    }
    Page {
        x: Math.round(view.effect.dir * (view.pos - 1) * view.span)
        windows: view.effect.newView
    }
    Item {
        anchors.fill: parent
        opacity: (view.effect.oldFull ? 0 : 1) * (1 - view.pos) + (view.effect.newFull ? 0 : 1) * view.pos
        Windows { model: view.effect.overlay }
    }
}
