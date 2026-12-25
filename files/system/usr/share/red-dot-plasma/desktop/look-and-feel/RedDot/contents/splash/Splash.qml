// Login splash (after sign-in): same look as the boot splash in system/plymouth,
// wordmark in the middle, three dots pulsing under it (the last one red), and a thin
// line that fills as Plasma starts up.
import QtQuick

Rectangle {
    id: root
    color: "black"

    property int stage   // set by ksplashqml: 1..6

    onStageChanged: {
        if (stage == 2) fadeIn.start()
        else if (stage >= 5) fadeOut.start()
    }

    Item {
        id: content
        anchors.fill: parent
        opacity: 0

        Image {
            id: logo
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -20
            source: "images/wordmark.png"
            smooth: true
        }

        Row {
            id: dots
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: logo.bottom
            anchors.topMargin: 40
            spacing: 14
            Repeater {
                model: 3
                Image {
                    source: index == 2 ? "images/dot-red.png" : "images/dot-white.png"
                    opacity: 0.18
                    SequentialAnimation on opacity {
                        loops: Animation.Infinite
                        PauseAnimation { duration: index * 240 }
                        NumberAnimation { from: 0.18; to: 1; duration: 300; easing.type: Easing.OutSine }
                        NumberAnimation { from: 1; to: 0.18; duration: 300; easing.type: Easing.InSine }
                        PauseAnimation { duration: 600 - index * 240 }
                    }
                }
            }
        }

        // progress line, centred under the dots
        Rectangle {
            id: track
            width: 180; height: 2
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: dots.bottom
            anchors.topMargin: 36
            color: "#1f1f1f"
            Rectangle {
                height: parent.height
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width * Math.min(root.stage, 6) / 6
                color: "white"
                Behavior on width { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
            }
        }
    }

    OpacityAnimator { id: fadeIn;  target: content; from: 0; to: 1; duration: 500; easing.type: Easing.InOutQuad }
    OpacityAnimator { id: fadeOut; target: content; from: 1; to: 0; duration: 400; easing.type: Easing.InOutQuad }
}
