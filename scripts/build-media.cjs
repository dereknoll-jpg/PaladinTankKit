// Original tintable RGBA textures for the Paladin TankKit interface.
const fs = require('node:fs');
const path = require('node:path');
const destination = path.resolve(__dirname, '../PaladinTankKit/Media');
fs.mkdirSync(destination, { recursive: true });

const clamp = value => Math.max(0, Math.min(1, value));

function smooth(start, end, value) {
  const t = clamp((value - start) / (end - start));
  return t * t * (3 - 2 * t);
}

function texture(name, width, height, sample, color = () => [255, 255, 255]) {
  // Uncompressed BGRA, top origin, eight alpha bits. Lighting layers use white for runtime tinting.
  const bytes = Buffer.alloc(18 + width * height * 4, 255);
  bytes.fill(0, 0, 18);
  bytes[2] = 2;
  bytes.writeUInt16LE(width, 12);
  bytes.writeUInt16LE(height, 14);
  bytes[16] = 32;
  bytes[17] = 0x28;
  for (let y = 0; y < height; y++) {
    for (let x = 0; x < width; x++) {
      const sampleX = (x + 0.5) / width;
      const sampleY = (y + 0.5) / height;
      const offset = 18 + (y * width + x) * 4;
      const [red, green, blue] = color(sampleX, sampleY);
      bytes[offset] = Math.round(blue);
      bytes[offset + 1] = Math.round(green);
      bytes[offset + 2] = Math.round(red);
      bytes[offset + 3] = Math.round(clamp(sample(sampleX, sampleY)) * 255);
    }
  }
  fs.writeFileSync(path.join(destination, name + '.tga'), bytes);
}

// Distances are expressed in HUD pixels so the higher sampling density keeps the same silhouette.
function roundedDistance(x, y, half, radius) {
  const edgeX = Math.abs(x) - (half - radius);
  const edgeY = Math.abs(y) - (half - radius);
  return Math.hypot(Math.max(edgeX, 0), Math.max(edgeY, 0))
    + Math.min(Math.max(edgeX, edgeY), 0) - radius;
}

function iconDistance(x, y) {
  return roundedDistance((x - 0.5) * 20, (y - 0.5) * 20, 10, 2);
}

function face(x, y) {
  return 1 - smooth(-0.23, 0.23, iconDistance(x, y));
}

function edge(distance, inner, outer) {
  return smooth(inner - 0.22, inner + 0.22, distance)
    * (1 - smooth(outer - 0.22, outer + 0.22, distance));
}

texture('IconFace', 128, 128, face);
texture('IconRim', 128, 128, (x, y) => {
  const keyLight = 1 - 0.18 * x - 0.34 * y;
  return edge(iconDistance(x, y), -0.97, 0) * keyLight;
});
texture('MetalRim', 128, 128, (x, y) => {
  const distance = iconDistance(x, y);
  const highlight = 1 - smooth(0.12, 0.90, x * 0.28 + y * 0.72);
  const ridge = edge(distance, -0.86, 0) * (0.50 + 0.50 * highlight);
  const bevel = edge(distance, -1.42, -0.84) * (0.28 + 0.26 * highlight);
  return ridge + bevel * (1 - ridge);
});
texture('MetalInset', 128, 128, (x, y) => {
  const distance = roundedDistance((x - 0.5) * 20, (y - 0.5) * 20, 8.8, 1.35);
  const bottomLight = smooth(0.12, 0.93, x * 0.25 + y * 0.75);
  return face(x, y) * edge(distance, -0.72, 0) * (0.48 + 0.44 * bottomLight);
});
texture('IconLight', 128, 128, (x, y) => {
  const keyLight = 1 - smooth(0.04, 0.78, y * 0.74 + x * 0.26);
  return face(x, y) * keyLight * (0.72 + 0.28 * Math.sin(Math.PI * x));
});
texture('IconShade', 128, 128, (x, y) => {
  const perimeter = Math.exp(Math.min(0, iconDistance(x, y)) / 1.18);
  return face(x, y) * (perimeter * 0.72 + smooth(0.50, 1, y) * 0.13);
});
texture('IconGlow', 128, 128, (x, y) => {
  const distance = Math.max(0, roundedDistance((x - 0.5) * 44, (y - 0.5) * 44, 10, 2));
  return Math.exp(-distance / 2.65) * (1 - smooth(7, 11, distance));
});
texture('Halo', 128, 128, (x, y) => {
  const radius = Math.hypot((x - 0.5) * 2, (y - 0.5) * 2);
  return Math.exp(-radius * radius * 5.4) * (1 - smooth(0.58, 1, radius));
});

texture('Trail', 256, 16, (x, y) => {
  const across = (y - 0.5) * 2;
  const softTail = (1 - x) ** 3;
  const core = Math.exp(-across * across * (5 + x * 6));
  return softTail * core * (1 - smooth(0.60, 1, Math.abs(across)));
});
texture('Sweep', 128, 128, (x, y) => {
  const diagonal = x + 0.56 * y - 0.78;
  const through = Math.exp(-diagonal * diagonal * 118);
  return through * Math.sin(Math.PI * x) ** 1.25 * Math.sin(Math.PI * y) ** 1.4;
});
texture('Rail', 512, 16, (x, y) => {
  const ends = smooth(0, 0.082, x) * (1 - smooth(0.918, 1, x));
  const core = Math.sin(Math.PI * y) ** 0.65;
  return ends * core * (0.83 + 0.17 * Math.sin(Math.PI * x));
});

// Cast brass and a small enamel shield echo the Paladin TankKit mark.
function polygon(points) {
  return (x, y) => {
    let nearest = Infinity;
    let inside = false;
    for (let i = 0, j = points.length - 1; i < points.length; j = i++) {
      const [startX, startY] = points[j];
      const [endX, endY] = points[i];
      const spanX = endX - startX;
      const spanY = endY - startY;
      const projection = clamp(((x - startX) * spanX + (y - startY) * spanY)
        / (spanX * spanX + spanY * spanY));
      nearest = Math.min(nearest, Math.hypot(x - startX - projection * spanX,
        y - startY - projection * spanY));
      if ((startY > y) !== (endY > y) && x < startX + (y - startY) * spanX / spanY) {
        inside = !inside;
      }
    }
    return smooth(-0.018, 0.018, inside ? nearest : -nearest);
  };
}

function mix(base, overlay, amount) {
  return base.map((value, index) => value + (overlay[index] - value) * amount);
}

const antique = [106, 61, 25];
const brass = [205, 144, 61];
const ivory = [255, 235, 185];
const enamel = [13, 20, 32];
const enamelLight = [34, 51, 76];

const cornerPlate = polygon([
  [0.03, 0.29], [0.29, 0.03], [0.98, 0.03], [0.78, 0.17], [0.32, 0.20],
  [0.20, 0.32], [0.17, 0.78], [0.03, 0.98],
]);
const cornerRidge = polygon([
  [0.08, 0.31], [0.31, 0.08], [0.88, 0.08], [0.74, 0.13], [0.34, 0.15],
  [0.15, 0.34], [0.13, 0.74], [0.08, 0.88],
]);
const cornerRivet = polygon([
  [0.30, 0.30], [0.39, 0.25], [0.46, 0.31], [0.37, 0.41], [0.29, 0.41],
]);
texture('UnitFrameCorner', 64, 64, (x, y) => Math.max(cornerPlate(x, y), cornerRivet(x, y)), (x, y) => {
  const light = 1 - smooth(0.14, 0.96, x * 0.85 + y);
  const base = mix(antique, brass, 0.40 + 0.51 * light);
  const ridge = mix(brass, ivory, 0.34 + 0.61 * light);
  return mix(mix(base, ridge, cornerRidge(x, y)), brass, cornerRivet(x, y) * 0.74);
});


// Red sealing wax with an uneven poured edge, a raised lip, and a pressed face.
function waxEdge(x, y) {
  const u = x - 0.5;
  const v = y - 0.5;
  const angle = Math.atan2(v, u);
  const spread = 0.445 + 0.022 * Math.sin(5 * angle + 0.5)
    + 0.014 * Math.sin(9 * angle - 0.9) + 0.012 * Math.sin(3 * angle + 1.1);
  return spread - Math.hypot(u, v);
}

texture('PvPWaxSeal', 128, 128, (x, y) => smooth(-0.009, 0.009, waxEdge(x, y)), (x, y) => {
  const u = x - 0.5;
  const v = y - 0.5;
  const radius = Math.hypot(u, v);
  const light = clamp(0.48 - 1.7 * v - 0.75 * u);
  const distanceFromEdge = waxEdge(x, y);
  const darkWax = [53, 8, 17];
  const redWax = [177, 38, 49];
  const waxGlint = [247, 125, 110];
  const pressedFace = mix(darkWax, redWax, 0.48 + 0.38 * light);
  const lip = smooth(0.295, 0.327, radius) * (1 - smooth(0.35, 0.395, radius));
  const groove = smooth(0.264, 0.288, radius) * (1 - smooth(0.294, 0.318, radius));
  const edgeGlint = smooth(0.009, 0.034, distanceFromEdge) * (1 - smooth(0.052, 0.108, distanceFromEdge));
  const ripple = 0.035 * Math.sin(74 * x + 11 * Math.sin(23 * y)) * Math.sin(65 * y);
  const molten = mix(pressedFace, redWax, clamp(smooth(0.31, 0.43, radius) * 0.45 + ripple));
  const inset = mix(molten, darkWax, groove * 0.55);
  const rim = mix(inset, waxGlint, lip * (0.17 + 0.49 * light));
  return mix(rim, waxGlint, edgeGlint * (0.12 + 0.42 * light));
});

const shield = polygon([
  [0.50, 0.025], [0.74, 0.079], [0.94, 0.245], [0.87, 0.59],
  [0.73, 0.79], [0.50, 0.975], [0.27, 0.79], [0.13, 0.59],
  [0.06, 0.245], [0.26, 0.079],
]);
const shieldInset = polygon([
  [0.50, 0.113], [0.71, 0.16], [0.85, 0.28], [0.785, 0.55],
  [0.67, 0.73], [0.50, 0.87], [0.33, 0.73], [0.215, 0.55],
  [0.15, 0.28], [0.29, 0.16],
]);
const hammer = polygon([
  [0.30, 0.285], [0.39, 0.205], [0.61, 0.205], [0.70, 0.285],
  [0.70, 0.44], [0.57, 0.44], [0.57, 0.68], [0.43, 0.68], [0.43, 0.44], [0.30, 0.44],
]);
texture('UnitFrameCrest', 64, 64, shield, (x, y) => {
  const highlight = 1 - smooth(0.04, 0.94, y * 0.81 + x * 0.19);
  const midtone = mix(antique, brass, 0.52 + highlight * 0.45);
  const rim = mix(midtone, ivory, highlight * 0.82);
  const darkField = mix(enamel, enamelLight, highlight * 0.68);
  return mix(mix(rim, darkField, shieldInset(x, y)), mix(brass, ivory, 0.86 - 0.49 * y), hammer(x, y));
});

// A continuous metal edge with faceted shoulders near the cast corners.
texture('UnitFrameRail', 256, 16, (x, y) => {
  const end = Math.min(x, 1 - x);
  const depth = 0.55 + 0.25 * (1 - smooth(0.06, 0.20, end));
  return smooth(0, 0.025, end) * (1 - smooth(depth - 0.13, depth + 0.14, Math.abs(2 * y - 1)));
}, (x, y) => {
  const shoulder = 1 - smooth(0.04, 0.24, Math.min(x, 1 - x));
  const ridge = Math.exp(-((y - 0.33) ** 2) / 0.018);
  return mix(mix(antique, brass, 0.46 + 0.36 * shoulder), ivory, ridge * (0.53 + 0.23 * shoulder));
});

texture('UnitFrameFill', 32, 32, () => 1, (x, y) => {
  const bevel = Math.exp(-((y - 0.11) ** 2) / 0.018);
  const light = 0.79 + 0.12 * (1 - y) + 0.08 * bevel;
  const value = 255 * light;
  return [value, value, value];
});

// Warm, nearly white mana light. The horizontal profile is uniform so a native
// status bar can resize it without stretching a visible highlight along the strip.
const manaWhite = [255, 251, 229];
const manaGold = [255, 226, 170];
const manaAmber = [215, 153, 83];
texture('ManaBurnFill', 64, 16, (x, y) => 1 - 0.50 * smooth(0.66, 1, y), (x, y) => {
  const warmth = mix(manaGold, manaAmber, smooth(0.42, 1, y));
  const core = 1 - smooth(0.16, 0.83, y);
  return mix(warmth, manaWhite, core);
});

// Leading ember: tight white-hot center with a little more light behind the edge.
texture('ManaBurnTip', 64, 32, (x, y) => {
  const lean = x - 0.52;
  const rise = (y - 0.50) * 1.20;
  const radius = Math.hypot(lean * (lean < 0 ? 1.85 : 2.85), rise * 2);
  const body = Math.exp(-radius * radius * 3.8) * (1 - smooth(0.64, 1, radius));
  const core = Math.exp(-(lean * lean * 220 + rise * rise * 35));
  return body * 0.54 + core * 0.46;
}, (x, y) => {
  const radius = Math.hypot((x - 0.52) * 3.35, (y - 0.50) * 3.1);
  return mix(manaWhite, manaGold, smooth(0.13, 0.78, radius));
});


// Distinct high-contrast role symbols remain legible in the nine-pixel raid name strip.
const roleGlyphs = [
  ['RaidRoleTank', [158, 205, 251], [
    [0.50, 0.07], [0.89, 0.20], [0.86, 0.54], [0.72, 0.73], [0.50, 0.93],
    [0.28, 0.73], [0.14, 0.54], [0.11, 0.20],
  ]],
  ['RaidRoleHealer', [151, 238, 176], [
    [0.34, 0.07], [0.66, 0.07], [0.66, 0.34], [0.93, 0.34], [0.93, 0.66],
    [0.66, 0.66], [0.66, 0.93], [0.34, 0.93], [0.34, 0.66], [0.07, 0.66],
    [0.07, 0.34], [0.34, 0.34],
  ]],
  ['RaidRoleDamage', [254, 176, 152], [
    [0.90, 0.08], [0.88, 0.34], [0.59, 0.64], [0.71, 0.75], [0.57, 0.87],
    [0.43, 0.74], [0.26, 0.92], [0.10, 0.77], [0.27, 0.60], [0.14, 0.47],
    [0.27, 0.34], [0.39, 0.47], [0.67, 0.16],
  ]],
];
for (const [name, color, shape] of roleGlyphs) {
  texture(name, 32, 32, polygon(shape), (x, y) => mix(color, [255, 251, 234], 0.48 * (1 - y)));
}


// Warm metal is strongest in the grazing light at the top of a dark surface.
texture('SettingsGlaze', 128, 32, (x, y) => {
  return (0.44 + 0.39 * (1 - x)) * (1 - smooth(0, 1, y)) ** 1.7;
}, (x, y) => mix([74, 44, 31], [143, 99, 61], 0.33 * (1 - y)));
texture('AgedGoldEdge', 256, 16, (x, y) => {
  const end = Math.min(x, 1 - x);
  return (0.42 + 0.58 * smooth(0, 0.055, end)) * Math.sin(Math.PI * y) ** 0.85;
}, (x, y) => {
  const gleam = Math.exp(-((x - 0.32) ** 2) / 0.085);
  const patina = 0.035 * Math.sin(98 * x + 8 * y) * Math.sin(173 * x);
  return mix([114, 70, 43], [242, 195, 113], 0.08 + 0.73 * gleam + patina);
});

texture('SettingsSwitchTrack', 64, 32, (x, y) => {
  // The distance calculation below extends the center of the capsule horizontally.
  const edge = Math.hypot(Math.max(0, Math.abs((x - 0.5) * 32) - 9), (y - 0.5) * 14);
  return 1 - smooth(6.15, 6.85, edge);
}, (x, y) => {
  const rim = Math.hypot(Math.max(0, Math.abs((x - 0.5) * 32) - 9), (y - 0.5) * 14);
  const value = 146 + 49 * smooth(4.8, 6.8, rim) + 31 * (1 - y);
  return [value, value, value];
});

texture('SettingsSwitchKnob', 32, 32, (x, y) => {
  return 1 - smooth(0.43, 0.485, Math.hypot(x - 0.5, y - 0.5));
}, (x, y) => {
  const highlight = Math.exp(-((y - 0.19) ** 2) / 0.035);
  const value = 181 + 33 * (1 - y) + 36 * highlight;
  return [value, value, value];
});
console.log('Built high-resolution Paladin TankKit interface textures.');
