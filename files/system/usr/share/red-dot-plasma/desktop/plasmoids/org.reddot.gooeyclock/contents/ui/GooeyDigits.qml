import QtQuick

// "2135" in fluid, connected pixel digits.
// A changing digit becomes drops that melt into the next one; at rest nothing is redrawn.
Item {
    id: goo

    property string time: ""
    property real unit: 20
    property color color: "white"
    property int duration: 600
    property real flow: 1           // 0 = old time, 1 = new time
    property string shown: ""       // the time flowed to
    property var moves: []          // per digit, only while flowing

    readonly property int columns: 21
    readonly property real gap: 0.22
    readonly property real melt: 0.46
    readonly property var pixels: [
        [".###.", "#...#", "#.#.#", "#...#", ".###."], [".#.", "##.", ".#.", ".#.", "###"],
        [".###.", "#...#", "..##.", ".#...", "#####"], ["####.", "....#", ".###.", "....#", "####."],
        ["..#.#", ".#..#", "#...#", ".####", "....#"], [".###.", "#....", ".###.", "....#", "####."],
        [".###.", "#....", ".###.", "#...#", ".###."], ["#####", "...#.", "..#..", ".#...", "#...."],
        [".###.", "#...#", ".###.", "#...#", ".###."], [".###.", "#...#", ".###.", "....#", ".###."]]

    width: columns * unit
    height: 5 * unit

    function starts(text) {
        const widths = Array.from(text, d => pixels[d][0].length);
        let x = (columns - widths.reduce((a, b) => a + b, 0) - 3 * gap) / 2;
        return widths.map(w => { const at = x; x += w + gap; return at; });
    }
    function cells(digit, x0) {
        const out = [];
        pixels[digit].forEach((row, y) => {
            for (let x = 0; x < row.length; ++x)
                if (row[x] === "#") out.push({ x: x0 + x, y: y });
        });
        return out;
    }
    // Every old pixel flows to a near new one. Spare pixels merge, missing ones split off.
    function pair(from, to) {
        const links = [], nFrom = from.map(() => 0), nTo = to.map(() => 0), all = [];
        from.forEach((a, i) => to.forEach((b, j) => all.push([(a.x - b.x) ** 2 + (a.y - b.y) ** 2, i, j])));
        all.sort((p, q) => p[0] - q[0]);
        const link = (i, j) => { links.push([i, j]); ++nFrom[i]; ++nTo[j]; };
        for (const [, i, j] of all) if (!nFrom[i] && !nTo[j]) link(i, j);
        for (const [, i, j] of all) if (!nFrom[i] || !nTo[j]) link(i, j);
        // Drops that share a pixel share its weight, so merging does not swell
        return links.map(([i, j]) => ({ x0: from[i].x, y0: from[i].y, w0: 1 / nFrom[i],
                                        x1: to[j].x, y1: to[j].y, w1: 1 / nTo[j] }));
    }

    onTimeChanged: {
        if (time.length !== 4) return;
        anim.stop();
        if (shown.length !== 4 || !visible) {
            shown = time; flow = 1;
            return;
        }
        const a = starts(shown), b = starts(time), list = [];
        for (let i = 0; i < 4; ++i)
            list.push({ from: a[i], to: b[i],
                        drops: shown[i] === time[i] ? null : pair(cells(shown[i], 0), cells(time[i], 0)) });
        moves = list;
        flow = 0;
        shown = time;
        anim.start();
    }
    NumberAnimation {
        id: anim
        target: goo; property: "flow"; from: 0; to: 1
        duration: goo.duration; easing.type: Easing.InOutCubic
        onFinished: { goo.moves = []; still.requestPaint(); }
    }
    onFlowChanged: still.requestPaint()
    onShownChanged: still.requestPaint()
    onColorChanged: still.requestPaint()
    onUnitChanged: still.requestPaint()

    Canvas {
        id: still
        anchors.fill: parent
        anchors.margins: -goo.unit * 0.5   // goo may bulge past the edge
        onPaint: {
            const c = getContext("2d");
            c.reset();
            if (goo.shown.length !== 4) return;
            c.scale(goo.unit, goo.unit);
            c.translate(0.5, 0.5);
            c.fillStyle = goo.color;
            const at = goo.starts(goo.shown), t = goo.flow;
            for (let i = 0; i < 4; ++i) {
                const m = goo.moves[i], x = m ? m.from + (m.to - m.from) * t : at[i];
                if (m && m.drops) {
                    c.beginPath();
                    melted(c, m.drops, x, t);
                    c.fill();
                }
                // The finished digit fades in over the goo at the very end
                c.globalAlpha = m && m.drops ? Math.max(0, (t - 0.9) / 0.1) : 1;
                if (c.globalAlpha > 0) {
                    c.beginPath();
                    trace(c, goo.pixels[goo.shown[i]], x);
                    c.fill();
                }
                c.globalAlpha = 1;
            }
        }
        // Each drop is a soft square; where their sum passes `level` is the goo's outline.
        function melted(c, drops, x0, t) {
            const N = 10, pad = 0.6, soft = 0.5, level = 0.42;
            const w = Math.round((5 + 2 * pad) * N) + 1, h = w;
            const field = new Float32Array(w * h);
            const edge = d => { const u = Math.max(0, Math.min(1, (d + soft) / (2 * soft))); return u * u * (3 - 2 * u); };
            for (const d of drops) {
                const x = d.x0 + (d.x1 - d.x0) * t + pad, y = d.y0 + (d.y1 - d.y0) * t + pad, k = d.w0 + (d.w1 - d.w0) * t;
                const i0 = Math.max(0, Math.ceil((x - soft) * N)), i1 = Math.min(w - 1, Math.floor((x + 1 + soft) * N));
                const j0 = Math.max(0, Math.ceil((y - soft) * N)), j1 = Math.min(h - 1, Math.floor((y + 1 + soft) * N));
                const across = [];
                for (let i = i0; i <= i1; ++i) across.push(edge(i / N - x) - edge(i / N - x - 1));
                for (let j = j0; j <= j1; ++j) {
                    const down = k * (edge(j / N - y) - edge(j / N - y - 1));
                    for (let i = i0; i <= i1; ++i) field[j * w + i] += down * across[i - i0];
                }
            }
            const px = i => x0 + i / N - pad, py = j => j / N - pad;
            for (let j = 0; j < h - 1; ++j) {
                let run = -1;
                for (let i = 0; i < w; ++i) {
                    const v = i < w - 1 ? [field[j * w + i], field[j * w + i + 1], field[(j + 1) * w + i + 1], field[(j + 1) * w + i]] : [0, 0, 0, 0];
                    const inside = v.filter(q => q >= level).length;
                    if (inside === 4) { if (run < 0) run = i; continue; }
                    if (run >= 0) { c.rect(px(run), py(j), (i - run) / N, 1 / N); run = -1; }
                    if (!inside) continue;
                    const corner = [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]];
                    let first = true;
                    const point = (a, b) => { if (first) c.moveTo(px(a), py(b)); else c.lineTo(px(a), py(b)); first = false; };
                    for (let q = 0; q < 4; ++q) {
                        const n = (q + 1) % 4, A = corner[q], B = corner[n];
                        if (v[q] >= level) point(A[0], A[1]);
                        if ((v[q] >= level) !== (v[n] >= level)) {
                            const f = (level - v[q]) / (v[n] - v[q]);
                            point(A[0] + (B[0] - A[0]) * f, A[1] + (B[1] - A[1]) * f);
                        }
                    }
                    c.closePath();
                }
            }
        }
        function trace(c, rows, x0) {
            const on = (x, y) => y >= 0 && y < 5 && x >= 0 && x < rows[0].length && rows[y][x] === "#";
            for (let y = 0; y < 5; ++y) for (let x = 0; x < rows[0].length; ++x) {
                const X = x0 + x;
                if (on(x, y)) {
                    // Free corners are round
                    const r = (dx, dy) => !on(x + dx, y) && !on(x, y + dy) && !on(x + dx, y + dy) ? 0.5 : 0;
                    const tl = r(-1, -1), tr = r(1, -1), br = r(1, 1), bl = r(-1, 1);
                    c.moveTo(X + tl, y);
                    c.lineTo(X + 1 - tr, y);
                    if (tr) c.arc(X + 0.5, y + 0.5, 0.5, -Math.PI / 2, 0);
                    c.lineTo(X + 1, y + 1 - br);
                    if (br) c.arc(X + 0.5, y + 0.5, 0.5, 0, Math.PI / 2);
                    c.lineTo(X + bl, y + 1);
                    if (bl) c.arc(X + 0.5, y + 0.5, 0.5, Math.PI / 2, Math.PI);
                    c.lineTo(X, y + tl);
                    if (tl) c.arc(X + 0.5, y + 0.5, 0.5, Math.PI, Math.PI * 1.5);
                    c.closePath();
                } else {
                    // An empty pixel between two lit ones: its corner fills in
                    for (const [dx, dy] of [[-1, -1], [1, -1], [1, 1], [-1, 1]]) {
                        if (!on(x + dx, y) || !on(x, y + dy)) continue;
                        const cx = X + (dx > 0 ? 1 : 0), cy = y + (dy > 0 ? 1 : 0), m = goo.melt;
                        const h = [cx - dx * m, cy], v = [cx, cy - dy * m];
                        const [p, q] = dx * dy > 0 ? [h, v] : [v, h];   // clockwise, like the pixels
                        c.moveTo(cx, cy);
                        c.lineTo(p[0], p[1]);
                        c.arcTo(cx, cy, q[0], q[1], m);
                        c.closePath();
                    }
                }
            }
        }
    }
}
