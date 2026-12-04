import QtQuick
import qs as Shell

// Swimming fish. Every fish is in one of three modes:
//   0 school : inside the right sidebar (positions are local to the panel)
//   1 free   : swimming over the whole screen (screen positions)
//   2 drag   : held by the mouse (screen positions)
// Grab a fish and pull it out of the sidebar and it keeps swimming on the desktop; drop it on the
// sidebar (or on the right screen edge) and it joins the school again.
Item {
    id: root
    visible: false
    width: 0
    height: 0

    // panel (right sidebar) geometry and the screen
    property real w: 340
    property real h: 900
    property int count: 6
    property bool active: false
    property real pointerX: -1000          // pointer inside the panel (panel coordinates)
    property real pointerY: -1000
    property real screenW: 1920
    property real screenH: 1080
    property real panelOriginX: 1580       // where the panel's top-left corner is on the screen
    property real panelOriginY: 0
    property bool panelOpen: false
    property real topInset: 0
    property real bottomInset: 0

    readonly property real leftLimit: 62
    readonly property real topLimit: 110

    property var fish: []
    property real level: 0
    property bool anyOut: false            // some fish is free or held
    property int dragIndex: -1
    readonly property bool dragging: dragIndex >= 0
    property real dragX: 0
    property real dragY: 0

    signal wantSidebar()

    // for the water shader (school fish, panel coordinates)
    // fa = x, y, tilt, length   fb = tail phase, species, depth, facing
    property vector4d fa0: Qt.vector4d(-900, -900, 0, 10)
    property vector4d fb0: Qt.vector4d(0, 0, 1, 1)
    property vector4d fa1: Qt.vector4d(-900, -900, 0, 10)
    property vector4d fb1: Qt.vector4d(0, 0, 1, 1)
    property vector4d fa2: Qt.vector4d(-900, -900, 0, 10)
    property vector4d fb2: Qt.vector4d(0, 0, 1, 1)
    property vector4d fa3: Qt.vector4d(-900, -900, 0, 10)
    property vector4d fb3: Qt.vector4d(0, 0, 1, 1)
    property vector4d fa4: Qt.vector4d(-900, -900, 0, 10)
    property vector4d fb4: Qt.vector4d(0, 0, 1, 1)
    property vector4d fa5: Qt.vector4d(-900, -900, 0, 10)
    property vector4d fb5: Qt.vector4d(0, 0, 1, 1)
    property vector4d fa6: Qt.vector4d(-900, -900, 0, 10)
    property vector4d fb6: Qt.vector4d(0, 0, 1, 1)
    property vector4d fa7: Qt.vector4d(-900, -900, 0, 10)
    property vector4d fb7: Qt.vector4d(0, 0, 1, 1)

    // for the fish layers (free and held fish, screen coordinates)
    property vector4d ga0: Qt.vector4d(-900, -900, 0, 10)
    property vector4d gb0: Qt.vector4d(0, 0, 1, 1)
    property vector4d ga1: Qt.vector4d(-900, -900, 0, 10)
    property vector4d gb1: Qt.vector4d(0, 0, 1, 1)
    property vector4d ga2: Qt.vector4d(-900, -900, 0, 10)
    property vector4d gb2: Qt.vector4d(0, 0, 1, 1)
    property vector4d ga3: Qt.vector4d(-900, -900, 0, 10)
    property vector4d gb3: Qt.vector4d(0, 0, 1, 1)
    property vector4d ga4: Qt.vector4d(-900, -900, 0, 10)
    property vector4d gb4: Qt.vector4d(0, 0, 1, 1)
    property vector4d ga5: Qt.vector4d(-900, -900, 0, 10)
    property vector4d gb5: Qt.vector4d(0, 0, 1, 1)
    property vector4d ga6: Qt.vector4d(-900, -900, 0, 10)
    property vector4d gb6: Qt.vector4d(0, 0, 1, 1)
    property vector4d ga7: Qt.vector4d(-900, -900, 0, 10)
    property vector4d gb7: Qt.vector4d(0, 0, 1, 1)

    // hit boxes: x, y, length, mode (0 school, 1 free, 2 held, -1 hidden), screen coordinates
    property vector4d sa0: Qt.vector4d(-900, -900, 0, -1)
    property vector4d sa1: Qt.vector4d(-900, -900, 0, -1)
    property vector4d sa2: Qt.vector4d(-900, -900, 0, -1)
    property vector4d sa3: Qt.vector4d(-900, -900, 0, -1)
    property vector4d sa4: Qt.vector4d(-900, -900, 0, -1)
    property vector4d sa5: Qt.vector4d(-900, -900, 0, -1)
    property vector4d sa6: Qt.vector4d(-900, -900, 0, -1)
    property vector4d sa7: Qt.vector4d(-900, -900, 0, -1)

    function rnd(a, b) { return a + Math.random() * (b - a) }

    function init() {
        var arr = []
        var n = Math.max(1, count)
        for (var i = 0; i < 8; i++) {
            var fr = n > 1 ? Math.min(1, i / (n - 1)) : 1       // 0 = far, 1 = near
            arr.push({
                mode: 0,
                x: rnd(leftLimit + 20, Math.max(leftLimit + 40, w - 30)),
                y: rnd(topLimit, Math.max(topLimit + 40, h - 80)),
                gx: 0, gy: 0,
                vx: 0, vy: 0,
                dir: Math.random() < 0.5 ? -1 : 1,
                wa: rnd(-0.5, 0.5),
                t: rnd(0.5, 4),
                size: 44 + 50 * fr + rnd(0, 8),
                speed: 24 + 34 * fr + rnd(0, 10),
                depth: 0.35 + 0.65 * fr,
                species: i % 5,
                phase: rnd(0, 6.28),
                facing: 1,
                tilt: 0
            })
            arr[i].vx = arr[i].dir * arr[i].speed
            arr[i].facing = arr[i].dir
        }
        fish = arr
        dragIndex = -1
        anyOut = false
    }

    // ---------- grabbing ----------
    function inPanel(sx, sy) {
        if (sx >= screenW - 70) return true                     // the right screen edge counts too
        return panelOpen && sx >= panelOriginX + 8 && sy >= panelOriginY && sy <= panelOriginY + h
    }

    function beginDrag(i, sx, sy) {
        var f = fish[i]
        if (f.mode === 0) {
            f.gx = panelOriginX + f.x
            f.gy = panelOriginY + f.y
        }
        f.mode = 2
        f.vx = 0
        f.vy = 0
        dragIndex = i
        dragX = sx
        dragY = sy
        anyOut = true
    }

    function dragTo(i, sx, sy) {
        dragX = sx
        dragY = sy
        if (sx > screenW - 90 && !panelOpen) wantSidebar()      // open the sidebar so there is somewhere to drop it
    }

    function endDrag(i, sx, sy) {
        var f = fish[i]
        dragIndex = -1
        if (inPanel(sx, sy)) {
            f.mode = 0
            f.x = Math.max(leftLimit, Math.min(w - 30, f.gx - panelOriginX))
            f.y = Math.max(topLimit, Math.min(h - 70, f.gy - panelOriginY))
            f.vx *= 0.3
            f.vy *= 0.3
            f.t = rnd(0.5, 2)
            f.dir = f.vx >= 0 ? 1 : -1
        } else {
            f.mode = 1
            f.dir = f.vx >= 0 ? 1 : -1
            f.wa = rnd(-0.4, 0.4)
            f.t = rnd(1, 3)
        }
    }

    // ---------- simulation ----------
    function animate(f, dt, tf) {
        f.facing += (tf - f.facing) * Math.min(1, dt * 4.5)
        var tilt = Math.atan2(f.vy, Math.max(Math.abs(f.vx), 12)) * tf
        f.tilt += (Math.max(-0.55, Math.min(0.55, tilt)) - f.tilt) * Math.min(1, dt * 6)
        var spd = Math.sqrt(f.vx * f.vx + f.vy * f.vy)
        f.phase += dt * (5 + Math.min(1.6, spd / 45) * 9)
    }

    function step(dt) {
        var boost = 1.0 + level * 1.4
        for (var i = 0; i < 8; i++) {
            var f = fish[i]

            if (f.mode === 2) {                                  // held: follows the pointer on a spring
                f.vx += ((dragX - f.gx) * 70 - f.vx * 12) * dt
                f.vy += ((dragY - f.gy) * 70 - f.vy * 12) * dt
                f.gx += f.vx * dt
                f.gy += f.vy * dt
                var th = Math.abs(f.vx) > 30 ? (f.vx > 0 ? 1 : -1) : (f.facing >= 0 ? 1 : -1)
                f.facing += (th - f.facing) * Math.min(1, dt * 6)
                var tl = Math.atan2(f.vy, Math.max(Math.abs(f.vx), 40)) * th
                f.tilt += (Math.max(-0.9, Math.min(0.9, tl)) - f.tilt) * Math.min(1, dt * 8)
                f.phase += dt * 22                                // it struggles
                continue
            }

            f.t -= dt
            if (f.t <= 0) {
                f.t = f.mode === 1 ? rnd(3, 7) : rnd(2.5, 6)
                f.wa = rnd(-0.7, 0.7)
                if (Math.random() < 0.28) f.dir = -f.dir
            }

            if (f.mode === 1) {                                  // free: wanders over the whole screen
                var minX = 30, maxX = screenW - 30
                var minY = topInset + 40, maxY = screenH - bottomInset - 40
                if (f.gx < minX) f.dir = 1
                else if (f.gx > maxX) f.dir = -1
                if (f.gy < minY) f.wa = Math.abs(f.wa)
                else if (f.gy > maxY) f.wa = -Math.abs(f.wa)
                var sp2 = f.speed * 1.6 * boost
                var a2 = Math.min(1, dt * 1.5)
                f.vx += (f.dir * Math.cos(f.wa) * sp2 - f.vx) * a2
                f.vy += (Math.sin(f.wa) * sp2 * 0.65 - f.vy) * a2
                f.gx = Math.max(minX - 20, Math.min(maxX + 20, f.gx + f.vx * dt))
                f.gy = Math.max(minY - 20, Math.min(maxY + 20, f.gy + f.vy * dt))
                animate(f, dt, f.vx >= 0 ? 1 : -1)
                continue
            }

            // school (inside the sidebar)
            var margin = f.size * 0.35
            if (f.x < leftLimit + margin) f.dir = 1
            else if (f.x > w - 12 - margin) f.dir = -1
            if (f.y < topLimit) f.wa = Math.abs(f.wa)
            else if (f.y > h - 50) f.wa = -Math.abs(f.wa)

            var sp = f.speed * boost
            var dvx = f.dir * Math.cos(f.wa) * sp
            var dvy = Math.sin(f.wa) * sp * 0.65

            // shy of the pointer, but a pointer right on the fish is a hand: it can be caught
            var dx = f.x - pointerX
            var dy = f.y - pointerY
            var d = Math.sqrt(dx * dx + dy * dy)
            if (d < 110 && d > f.size * 0.35) {
                var k = 1 - d / 110
                dvx += dx / d * 110 * k
                dvy += dy / d * 80 * k
            }

            // school with the same species that are still inside
            var cx = 0, cy = 0, n = 0
            for (var j = 0; j < 8; j++) {
                if (j === i || fish[j].mode !== 0 || fish[j].species !== f.species) continue
                var ddx = fish[j].x - f.x
                var ddy = fish[j].y - f.y
                if (ddx * ddx + ddy * ddy < 220 * 220) { cx += ddx; cy += ddy; n++ }
            }
            if (n > 0) { dvx += cx / n * 0.25; dvy += cy / n * 0.25 }

            var a = Math.min(1, dt * 1.8)
            f.vx += (dvx - f.vx) * a
            f.vy += (dvy - f.vy) * a
            f.x = Math.max(leftLimit - 30, Math.min(w + 30, f.x + f.vx * dt))
            f.y = Math.max(topLimit - 30, Math.min(h - 10, f.y + f.vy * dt))
            animate(f, dt, f.vx >= 0 ? 1 : -1)
        }
    }

    function pack() {
        var any = false
        for (var i = 0; i < 8; i++) {
            var f = fish[i]
            var show = i < count
            if (show && f.mode === 0) {
                root["fa" + i] = Qt.vector4d(f.x, f.y, f.tilt, f.size)
                root["fb" + i] = Qt.vector4d(f.phase, f.species, f.depth, f.facing)
            } else {
                root["fa" + i] = Qt.vector4d(-900, -900, 0, 10)
            }
            if (show && f.mode !== 0) {
                any = true
                root["ga" + i] = Qt.vector4d(f.gx, f.gy, f.tilt, f.size * 1.15)
                root["gb" + i] = Qt.vector4d(f.phase, f.species, 1.0, f.facing)
                root["sa" + i] = Qt.vector4d(f.gx, f.gy, f.size * 1.15, f.mode)
            } else {
                root["ga" + i] = Qt.vector4d(-900, -900, 0, 10)
                root["sa" + i] = show ? Qt.vector4d(panelOriginX + f.x, panelOriginY + f.y, f.size, 0) : Qt.vector4d(-900, -900, 0, -1)
            }
        }
        if (anyOut !== any) anyOut = any
    }

    onCountChanged: { init(); pack() }
    Component.onCompleted: { init(); pack() }

    FrameAnimation {
        running: root.active && root.count > 0
        onTriggered: {
            root.step(Math.min(frameTime, 0.05))
            root.pack()
        }
    }

    // loud music = faster fish
    Timer {
        interval: 120
        running: root.active && root.count > 0
        repeat: true
        onTriggered: {
            var v = Shell.Cava.values
            var s = 0
            for (var i = 0; i < v.length; i++) s += v[i]
            var avg = v.length > 0 ? s / v.length : 0
            root.level += (Math.min(1, avg * 2.5) - root.level) * 0.4
        }
    }
}
