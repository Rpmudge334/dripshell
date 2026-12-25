import QtQuick
import org.kde.kwin as KWin

KWin.SceneEffect {
    id: effect

    property var recent: []     // app windows, most recently used first
    property var order: []      // frozen order while swiping repeatedly
    property int index: 0
    property int nextIndex: 0

    property bool sliding: false     // a swipe or its settling animation is on
    property bool committed: false   // fingers lifted, target is now active
    property int dir: 1              // 1 = fingers move right, -1 = left
    property real pos: 0             // 0 = old view, 1 = new view
    property real goal: 0
    property real velocity: 0
    property real stiffness: 1000   // higher = snappier; KWin's desktop slide uses 300
    property var target: null

    property var oldView: []    // windows bottom to top, before and after
    property var newView: []
    property var overlay: []    // panels and popups, which stay in place
    property bool oldFull: false
    property bool newFull: false

    readonly property var view: Component { View {} }
    delegate: view

    function here(w) {
        return w && !w.deleted
            && (w.desktops.length === 0 || w.desktops.indexOf(KWin.Workspace.currentDesktop) !== -1);
    }
    function usable(w) {
        return here(w) && w.normalWindow && !w.skipSwitcher;
    }
    function isOverlay(w) {
        return w.dock || w.popupWindow || w.notification || w.criticalNotification
            || w.onScreenDisplay || w.appletPopup;
    }
    function belongsTo(w, parent) {
        for (let i = 0; w && i < 10; ++i, w = w.transientFor)
            if (w === parent) return true;
        return false;
    }

    function begin(direction) {
        if (sliding && committed)
            finish();
        const active = KWin.Workspace.activeWindow;
        order = order.filter(usable);
        // Quick swipes keep walking the same list; after a pause, start over.
        if (!pause.running || order[index] !== active) {
            order = recent.filter(usable);
            index = order.indexOf(active);
        }
        if (order.length === 0 || (order.length === 1 && index === 0))
            return false;
        nextIndex = index < 0 ? (direction > 0 ? 0 : order.length - 1)
                              : (index + direction + order.length) % order.length;
        target = order[nextIndex];

        const all = KWin.Workspace.stackingOrder.filter(w => here(w) && !w.desktopWindow);
        overlay = all.filter(w => isOverlay(w) && !w.hidden);
        const apps = all.filter(w => !isOverlay(w));
        oldView = apps.filter(w => !w.minimized && !w.hidden);
        const raised = apps.filter(w => w === target || (!w.minimized && belongsTo(w, target)));
        newView = oldView.filter(w => raised.indexOf(w) === -1).concat(raised);
        oldFull = !!active && active.fullScreen;
        newFull = target.fullScreen;

        dir = direction;
        pos = 0; goal = 0; velocity = 0;
        committed = false;
        sliding = true;
        visible = true;
        return true;
    }

    function follow(direction, progress) {
        if (progress <= 0) return;
        if (!sliding || committed || dir !== direction) {
            if (!begin(direction)) return;
        }
        goal = progress;
    }

    function release(direction, progress) {
        if (!sliding || committed || dir !== direction) return;
        if (progress < 0.25) {   // same threshold as desktop switching
            goal = 0;
            settling = true;
            return;
        }
        commit();
    }
    property bool settling: false
    onGoalChanged: if (goal > 0) settling = false

    function commit() {
        committed = true;
        goal = 1;
        if (!usable(target)) { finish(); return; }
        index = nextIndex;
        if (target.minimized) target.minimized = false;
        KWin.Workspace.activeWindow = target;
        pause.restart();
    }

    function finish() {
        sliding = false;
        settling = false;
        visible = false;
    }

    FrameAnimation {
        running: effect.sliding
        onTriggered: {
            // Critically damped spring: quick, no bounce, no long glide
            let left = Math.min(frameTime, 0.05);
            const k = effect.stiffness, c = 2 * Math.sqrt(k);
            while (left > 0) {
                const dt = Math.min(left, 0.002);
                effect.velocity += (k * (effect.goal - effect.pos) - c * effect.velocity) * dt;
                effect.pos += effect.velocity * dt;
                left -= dt;
            }
            if ((effect.committed || effect.settling)
                    && Math.abs(effect.goal - effect.pos) < 0.002 && Math.abs(effect.velocity) < 0.1) {
                effect.pos = effect.goal;
                effect.finish();
            }
        }
    }

    Timer { id: pause; interval: 1500 }

    Connections {
        target: KWin.Workspace
        function onWindowActivated(w) {
            if (w && w.normalWindow)
                effect.recent = [w].concat(effect.recent.filter(x => x !== w));
        }
        function onWindowAdded(w) {
            if (w.normalWindow && effect.recent.indexOf(w) === -1)
                effect.recent = effect.recent.concat([w]);
        }
        function onWindowRemoved(w) {
            const without = list => list.filter(x => x !== w);
            effect.recent = without(effect.recent);
            effect.order = [];
            pause.stop();
            effect.oldView = without(effect.oldView);
            effect.newView = without(effect.newView);
            effect.overlay = without(effect.overlay);
            if (effect.sliding && effect.target === w) effect.finish();
            if (effect.target === w) effect.target = null;
        }
    }

    Component.onCompleted: {
        const all = [];
        for (const w of KWin.Workspace.stackingOrder)
            if (w.normalWindow) all.unshift(w);
        recent = all.filter(w => !w.minimized).concat(all.filter(w => w.minimized));
    }

    KWin.SwipeGestureHandler {
        id: rightSwipe
        direction: KWin.SwipeGestureHandler.Direction.Right
        fingerCount: 3
        onProgressChanged: effect.follow(1, progress)
        onActivated: { effect.follow(1, 1); effect.release(1, 1); }
        // Deferred: when fingers reverse, the other direction takes over first
        onCancelled: Qt.callLater(effect.release, 1, progress)
    }
    KWin.SwipeGestureHandler {
        id: leftSwipe
        direction: KWin.SwipeGestureHandler.Direction.Left
        fingerCount: 3
        onProgressChanged: effect.follow(-1, progress)
        onActivated: { effect.follow(-1, 1); effect.release(-1, 1); }
        onCancelled: Qt.callLater(effect.release, -1, progress)
    }
}
