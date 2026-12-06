// Draws the arrow to the next step, Media/Arrow.svg (the source, to look at) and Media/Arrow.tga (64 x 64, 32-bit,
// pointing up; the game turns it). WoW reads no SVG, so the same shape is drawn here pixel by pixel with soft edges
// (distance to the shape, 4 x 4 samples a pixel). Run: node tools/icon.js
// The addon's icon, Media/Icon.tga, is made by ZodUI's tools/icons.py.
const fs = require("fs");
const path = require("path");

const S = 64; // the TGA's size; the SVG uses the same units
const hex = (c) => "#" + c.map((v) => v.toString(16).padStart(2, "0")).join("");

// --- the pixels
function segDist(px, py, ax, ay, bx, by) {
    const dx = bx - ax, dy = by - ay;
    const t = Math.max(0, Math.min(1, ((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy)));
    return { d: Math.hypot(px - (ax + t * dx), py - (ay + t * dy)), t };
}
const N = 4;
const head = Buffer.alloc(18);
head[2] = 2; // uncompressed true colour
head.writeUInt16LE(S, 12);
head.writeUInt16LE(S, 14);
head[16] = 32;
head[17] = 8; // 8 bits of alpha, bottom-left origin

const media = path.join(__dirname, "..", "Media");
fs.mkdirSync(media, { recursive: true });

// --- the arrow: a gold arrowhead pointing up, with a dark edge so it reads on snow and on grass alike.
const HEAD = [[32, 5], [56, 55], [32, 42], [8, 55]];
function inPoly(x, y, poly) {
    let inside = false;
    for (let i = 0, j = poly.length - 1; i < poly.length; j = i++) {
        const [xi, yi] = poly[i], [xj, yj] = poly[j];
        if ((yi > y) !== (yj > y) && x < ((xj - xi) * (y - yi)) / (yj - yi) + xi) inside = !inside;
    }
    return inside;
}
function edgeDist(x, y, poly) {
    let best = Infinity;
    for (let i = 0, j = poly.length - 1; i < poly.length; j = i++) {
        best = Math.min(best, segDist(x, y, poly[j][0], poly[j][1], poly[i][0], poly[i][1]).d);
    }
    return best;
}
const GOLD = [255, 209, 0], DEEP = [214, 150, 0], EDGE = [40, 26, 10];
function arrowAt(x, y) {
    const inside = inPoly(x, y, HEAD), d = edgeDist(x, y, HEAD);
    if (!inside && d > 1.6) return null;
    if (d <= 1.6) return EDGE;
    return x < 32 ? GOLD : DEEP; // two faces, lit from the left
}
const ap = Buffer.alloc(S * S * 4);
for (let y = 0; y < S; y++) {
    for (let x = 0; x < S; x++) {
        let r = 0, g = 0, b = 0, a = 0;
        for (let sy = 0; sy < N; sy++) for (let sx = 0; sx < N; sx++) {
            const c = arrowAt(x + (sx + 0.5) / N, y + (sy + 0.5) / N);
            if (c) { r += c[0]; g += c[1]; b += c[2]; a++; }
        }
        const o = ((S - 1 - y) * S + x) * 4;
        ap[o] = a ? Math.round(b / a) : 0; ap[o + 1] = a ? Math.round(g / a) : 0; ap[o + 2] = a ? Math.round(r / a) : 0;
        ap[o + 3] = Math.round(255 * a / (N * N));
    }
}
const hp = HEAD.map(([x, y]) => x + "," + y).join(" ");
fs.writeFileSync(path.join(media, "Arrow.svg"), `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${S} ${S}" width="${S}" height="${S}">
  <polygon points="${hp}" fill="${hex(GOLD)}" stroke="${hex(EDGE)}" stroke-width="3" stroke-linejoin="round"/>
  <polygon points="32,5 56,55 32,42" fill="${hex(DEEP)}"/>
</svg>
`);
fs.writeFileSync(path.join(media, "Arrow.tga"), Buffer.concat([head, ap]));
console.log("wrote Media/Arrow.svg and Media/Arrow.tga (" + S + " x " + S + ")");
