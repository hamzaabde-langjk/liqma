.pragma library

// Layouts of the full-screen wallpaper / theme switcher.
//
// stateAt(style, k, u): the look of the card that is k places away from the selected one (k = 0 is the
// selected card, negative = left, positive = right). u = screen height / 1080, so everything scales.
// layout(style, d, u):  the same for a fractional distance d while the carousel is moving: the two nearest
// integer states are blended, which gives every style a smooth animation.
//
// Fields: x, y (offset from the screen centre, px), w, h (px), scale, rot (degrees around the card centre),
//         rotY (degrees around the vertical axis, the 3D look), skew (slant of the vertical edges),
//         opacity, bright (1 = full colour, lower = darker), z (stacking: higher is in front),
//         round (corner radius in px, negative = a circle)

function stateAt(style, k, u) {
    var ak = Math.abs(k)
    var sg = k < 0 ? -1 : 1
    var s = { x: 0, y: 0, w: 300 * u, h: 300 * u, scale: 1, rot: 0, rotY: 0, skew: 0, opacity: 1, bright: 1, z: -ak, round: 0 }

    if (style === "slant") {
        // like omarchy.png: a big slanted card in the middle, thin slanted strips on both sides
        var cw = 740 * u, sw = 78 * u
        s.skew = 0.06
        if (ak === 0) { s.w = cw; s.h = 475 * u }
        else {
            s.w = sw
            s.h = 432 * u
            s.x = sg * (cw / 2 + sw / 2 + (ak - 1) * sw)
            s.bright = 0.55
        }
        s.opacity = ak > 9 ? 0 : 1
        s.round = 0
    } else if (style === "fan") {
        // cards spread out along an arc, the selected one stands up in front
        var th = k * 0.19
        var R = 1050 * u
        s.w = 290 * u
        s.h = 410 * u
        s.x = R * Math.sin(th)
        s.y = R * (1 - Math.cos(th)) + 40 * u
        s.rot = th * 180 / Math.PI
        s.scale = ak === 0 ? 1.0 : 0.84
        s.bright = ak === 0 ? 1 : 0.45
        s.opacity = ak > 6 ? 0 : 1
        s.round = 20 * u
    } else if (style === "strips") {
        // one wide card, then a medium one, then thin strips
        s.h = 258 * u
        if (ak === 0) { s.w = 460 * u }
        else if (ak === 1) { s.w = 100 * u; s.x = sg * 290 * u; s.bright = 0.9 }
        else { s.w = 22 * u; s.x = sg * (361 + (ak - 2) * 32) * u; s.bright = 0.55 }
        s.opacity = ak > 9 ? 0 : 1
        s.round = 5 * u
    } else if (style === "spotlight") {
        // a row of thumbnails along the bottom, the selected one pops up; the whole screen shows the selected picture
        s.w = 240 * u
        s.h = 135 * u
        s.x = k * 262 * u
        s.y = 400 * u
        s.scale = ak === 0 ? 1.35 : 1
        s.bright = ak === 0 ? 1 : 0.55
        s.opacity = ak > 6 ? 0 : 1
        s.round = 12 * u
    } else if (style === "stack") {
        // a pile of photos: the selected one on top, the next ones peek out behind, passed ones fly away
        s.w = 640 * u
        s.h = 400 * u
        s.round = 22 * u
        if (k < 0) {
            s.x = -900 * u
            s.y = 70 * u
            s.rot = -14
            s.opacity = 0
            s.bright = 0.7
            s.z = 10 + ak
        } else {
            s.x = k * 34 * u
            s.y = -k * 24 * u
            s.rot = k * 2.6
            s.scale = 1 - 0.045 * k
            s.bright = 1 - 0.16 * k
            s.opacity = k > 5 ? 0 : 1
            s.z = -k
        }
    } else if (style === "wheel") {
        // cards on a big wheel, the selected one on the right, the others curve away up and down
        var ph = k * 0.34
        var Rw = 760 * u
        s.w = 540 * u
        s.h = 310 * u
        s.x = 200 * u - Rw * (1 - Math.cos(ph))
        s.y = Rw * Math.sin(ph)
        s.rot = ph * 180 / Math.PI * 0.6
        s.scale = 0.55 + 0.45 * Math.max(0, Math.cos(ph))
        s.bright = ak === 0 ? 1 : 0.5
        s.opacity = ak > 4 ? 0 : 1
        s.round = 26 * u
    } else if (style === "bubbles") {
        // round pictures floating on a gentle wave, the selected one is the big bubble
        var sizes = [380, 200, 175, 155, 140, 125, 115, 105, 95, 90, 85]
        var kk = Math.min(ak, 10)
        var bx = 0
        if (kk > 0) {
            bx = sizes[0] / 2 + 24 + sizes[1] / 2
            for (var i = 2; i <= kk; i++) bx += sizes[i - 1] / 2 + 22 + sizes[i] / 2
        }
        s.w = sizes[kk] * u
        s.h = sizes[kk] * u
        s.x = sg * bx * u
        s.y = Math.sin(k * 0.9) * 38 * u
        s.bright = ak === 0 ? 1 : 0.7
        s.opacity = ak > 9 ? 0 : 1
        s.round = -1
    } else {
        // "ring": a real carousel on a circle, the cards behind are smaller and darker
        var phi = k * 0.38
        var depth = (Math.cos(phi) + 1) / 2
        s.w = 430 * u
        s.h = 285 * u
        s.x = 620 * u * Math.sin(phi)
        s.y = -90 * u * (1 - depth)
        s.scale = 0.42 + 0.58 * depth
        s.rotY = -phi * 180 / Math.PI * 0.85
        s.opacity = ak > 8 ? 0 : 0.25 + 0.75 * depth
        s.bright = 0.35 + 0.65 * depth
        s.z = depth * 100
        s.round = 22 * u
    }
    return s
}

function layout(style, d, u) {
    var k = Math.floor(d)
    var f = d - k
    var a = stateAt(style, k, u)
    var b = stateAt(style, k + 1, u)
    var o = {}
    for (var key in a) o[key] = a[key] + (b[key] - a[key]) * f
    return o
}


// "grid": thumbnails in rows, the selected one grows; up / down move a whole row.
function gridState(i, pos, cols, u) {
    var cw = 300 * u, ch = 170 * u, gap = 18 * u
    var p0 = Math.floor(pos)
    var f = pos - p0
    var a = { c: p0 % cols, r: Math.floor(p0 / cols) }
    var b = { c: (p0 + 1) % cols, r: Math.floor((p0 + 1) / cols) }
    var cc = a.c + (b.c - a.c) * f
    var rr = a.r + (b.r - a.r) * f
    var dx = (i % cols) - cc
    var dy = Math.floor(i / cols) - rr
    var sel = Math.max(0, 1 - Math.sqrt(dx * dx + dy * dy))
    return {
        x: dx * (cw + gap), y: dy * (ch + gap), w: cw, h: ch,
        scale: 1 + 0.2 * sel, rot: 0, rotY: 0, skew: 0,
        opacity: Math.abs(dy) > 2.4 ? 0 : 1,
        bright: 0.55 + 0.45 * sel, z: sel * 10, round: 16 * u
    }
}

// where the title / counter / hints go, relative to the screen centre
function chrome(style, u) {
    var c = { headerY: -330 * u, nameY: 230 * u, hintY: 280 * u, accent: "#7dcfff", scrim: "#f20b0d17", showName: true, cardNames: false, bgPicture: false }
    if (style === "slant")     { c.headerY = -330 * u; c.nameY = 290 * u; c.hintY = 340 * u; c.accent = "#7aa2f7"; c.scrim = "#f01a1b26" }
    else if (style === "fan")  { c.headerY = -430 * u; c.showName = false; c.hintY = 300 * u; c.accent = "#a6e36e"; c.scrim = "#f20a0a0f"; c.cardNames = true }
    else if (style === "strips") { c.headerY = -185 * u; c.nameY = 175 * u; c.hintY = 225 * u; c.accent = "#a6e36e"; c.scrim = "#f01a1b26" }
    else if (style === "spotlight") { c.headerY = -490 * u; c.nameY = 290 * u; c.hintY = 495 * u; c.accent = "#ffd479"; c.scrim = "#66000000"; c.bgPicture = true }
    else if (style === "grid") { c.headerY = -400 * u; c.nameY = 330 * u; c.hintY = 385 * u; c.accent = "#7dcfff"; c.scrim = "#f2101420"; c.cardNames = true }
    else if (style === "stack") { c.headerY = -310 * u; c.nameY = 270 * u; c.hintY = 320 * u; c.accent = "#ff9e64"; c.scrim = "#f2140f14" }
    else if (style === "wheel") { c.headerY = -470 * u; c.nameY = 250 * u; c.hintY = 300 * u; c.accent = "#bb9af7"; c.scrim = "#f2100d1a" }
    else if (style === "bubbles") { c.headerY = -300 * u; c.nameY = 260 * u; c.hintY = 310 * u; c.accent = "#6fe3ff"; c.scrim = "#f20a1426" }
    return c
}
