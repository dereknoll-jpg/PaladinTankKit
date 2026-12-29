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
      const [red, green, blue, alpha] = color(sampleX, sampleY);
      bytes[offset] = Math.round(blue);
      bytes[offset + 1] = Math.round(green);
      bytes[offset + 2] = Math.round(red);
      bytes[offset + 3] = Math.round(clamp(alpha ?? sample(sampleX, sampleY)) * 255);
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
// Cut metal surrounds a recessed socket. The center is completely open.
function actionBevel(x, y, inset) {
  const across = Math.abs(x - 0.5) * 64;
  const down = Math.abs(y - 0.5) * 64;
  return Math.max(across - (32 - inset), down - (32 - inset),
    (across + down - (60 - inset * 1.4)) / Math.SQRT2);
}
texture('ActionButtonRim', 128, 128, (x, y) => {
  const outer = 1 - smooth(-.35,.35,actionBevel(x,y,.3));
  const inner = smooth(-.35,.35,actionBevel(x,y,4.9));
  return outer * inner;
}, (x, y) => {
  const depth = -actionBevel(x,y,.3);
  const brass = Math.exp(-((depth-1.48)**2)/.64);
  const steel = Math.exp(-((depth-3.55)**2)/1.2);
  const shoulder = Math.max(Math.exp(-((x-.075)**2+(y-.075)**2)/.006),
    .55*Math.exp(-((x-.075)**2+(y-.925)**2)/.006));
  const rake = .70 + .26*(1-x)*.80 + .17*(1-y);
  const grain = .96 + .04*Math.sin((x-y)*192);
  const gilt = (brass*rake + .23*shoulder*brass)*grain;
  return [19+162*gilt+49*steel,23+122*gilt+52*steel,31+71*gilt+61*steel];
});
texture('ActionButtonSocket', 64, 64,
  (x,y) => 1 - smooth(-.35,.35,actionBevel(x,y,.5)),
  (x,y) => {
    const depth = -actionBevel(x,y,.5);
    const rim = Math.exp(-((depth-1.6)**2)/1.05);
    const shoulder = .64+.36*(1-y);
    const lacquer = 1-smooth(.04,.89,Math.hypot((x-.3)*.9,(y-.17)*1.3));
    return [12+104*rim*shoulder+12*lacquer,17+75*rim*shoulder+14*lacquer,23+43*rim*shoulder+19*lacquer];
  });
// A narrow chamfer highlight. The protected spell picture and all text stay clear.
texture('ActionButtonLight',128,128,(x,y) => {
  const depth=-actionBevel(x,y,.3);
  const edgeLight=Math.exp(-((depth-1.45)**2)/.74);
  const directional=.15+.68*(1-smooth(.10,.95,x*.52+y*.48));
  return edgeLight*directional;
},()=>[255,227,162]);

function xpEdge(x,y) {
  const end=Math.max(0,16-Math.min(x,1-x)*128);
  return 16-Math.hypot(end,(y-.5)*32);
}
function xpOutline(x,y) { return smooth(-.6,.6,xpEdge(x,y)); }
function xpChannel(x,y) { return smooth(3.4,4.55,xpEdge(x,y)); }
function xpMetal(y, top, base, bottom) {
  return mix(mix(base,top,1-smooth(.18,.53,y)),bottom,smooth(.54,.86,y));
}
texture('ExperienceTrack', 128, 32, xpOutline, (x,y) => {
  const reflection=Math.exp(-((y-.36)**2)/.034)+.11*Math.sin(y*145);
  return [10+17*reflection,10+16*reflection,13+16*reflection];
});
texture('ExperienceFill',128,32,xpChannel,(x,y)=>{
  const gold=xpMetal(y,[255,244,155],[217,179,52],[130,91,20]);
  const glint=Math.exp(-((y-.246)**2)/.0018);
  return mix(gold,[255,255,207],.62*glint);
});
texture('RestedExperienceFill',128,32,(x,y)=>.70*xpChannel(x,y),(x,y)=>
  xpMetal(y,[179,151,92],[110,87,48],[59,43,29]));
function xpRivet(x,y) {
  return Math.hypot(Math.min(x,1-x)*128-8.4,(y-.5)*32);
}
texture('ExperienceBezel',128,32,(x,y)=>{
  const rim=1-smooth(3.5,4.5,xpEdge(x,y));
  const rivet=1-smooth(3.7,4.6,xpRivet(x,y));
  return xpOutline(x,y)*Math.max(rim,rivet);
},(x,y)=>{
  const depth=xpEdge(x,y);
  const lip=Math.exp(-((depth-1.28)**2)/.58)*(.81+.19*(1-y));
  const bevel=Math.exp(-((depth-2.86)**2)/.48);
  const metal=mix(mix([22,20,24],[103,78,53],.63*bevel),[193,157,103],.82*lip);
  const stud=Math.hypot(Math.min(x,1-x)*128-8.1,(y-.5)*32+.7);
  const seat=1-smooth(3.1,4.4,xpRivet(x,y));
  const head=1-smooth(1.58,3.00,stud);
  return mix(mix(metal,[13,11,14],seat*.88),[242,198,116],head*.95);
});
texture('ExperienceDivider',8,32,(x,y)=>.34*xpChannel(.5,y),
  (x,y)=>x<.5 ? [20,16,15] : [190,151,82]);

function polygonDistance(x, y, polygon) {
  let inside = false;
  let distance = Infinity;
  for (let i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
    const [ax, ay] = polygon[j];
    const [bx, by] = polygon[i];
    const dx = bx - ax, dy = by - ay;
    const t = clamp(((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy));
    distance = Math.min(distance, Math.hypot(x - ax - t * dx, y - ay - t * dy));
    if ((ay > y) !== (by > y) && x < ax + (y - ay) * dx / dy) inside = !inside;
  }
  return inside ? -distance : distance;
}
// The straight tongue seats against the console while the outer bevel follows
// the stepped silhouette of a forged shoulder plate.
const endcapShape = [[.024,.40],[.13,.23],[.29,.12],[.73,.12],[.83,.20],[.99,.20],
  [.99,.83],[.83,.83],[.72,.90],[.29,.90],[.13,.81],[.024,.63]];
texture('ActionBarEndcap', 256, 256, (x, y) => 1 - smooth(-.008, .008, polygonDistance(x,y,endcapShape)), (x, y) => {
  const depth = -polygonDistance(x,y,endcapShape);
  const sweep = .57 + .43 * (1 - .45*x - .55*y);
  const lip = Math.exp(-((depth - .015) ** 2) / .000075) * sweep;
  const ridge = Math.exp(-((depth - .048) ** 2) / .00029);
  const groove = Math.exp(-((depth - .087) ** 2) / .00010);
  const shoulder = Math.exp(-((x-.21-.20*y)**2)/.0024) * (1-smooth(.64,.79,y));
  const collar = Math.exp(-((depth-.105)**2)/.00010)*(.56-.24*y);
  const recess = smooth(.09,.20,depth);
  const layer = Math.exp(-((depth-.136)**2)/.000046)*(.48+.52*y);
  const rivetCenters=[[.17,.37],[.17,.68],[.74,.27],[.74,.75]];
  const rivetWell = Math.min(...rivetCenters.map(([cx,cy]) => Math.hypot(x-cx,y-cy)));
  const rivetPoint = Math.min(...rivetCenters.map(([cx,cy]) => Math.hypot(x-cx+.007,y-cy+.009)));
  const rivet = (1-smooth(.010,.023,rivetPoint))*.76 + (1-smooth(.006,.012,rivetWell))*.20;
  const well = (1-smooth(.025,.035,rivetWell))*(1-rivet);
  const grain = 4 * (.5 + .5 * Math.sin((x*1.2-y)*98 + Math.sin(y*76)));
  const enamel = (1-smooth(.18,.58,Math.hypot(x-.29,y-.31)))*(1-recess);
  return [32+173*lip+68*ridge-11*groove+104*collar+22*recess+138*rivet-17*well+37*layer+grain+32*shoulder+8*enamel,
    24+132*lip+52*ridge-10*groove+81*collar+102*rivet-13*well+24*layer+grain+16*shoulder+6*enamel,
    27+72*lip+30*ridge-12*groove+44*collar+52*rivet-16*well+13*layer+grain+7*shoulder+5*enamel];
});
// The sword shares the actual TankKit badge, including its silhouette and gold
// reflections. Only the interior occupied by the hammer and its glow is painted.
const badge = fs.readFileSync(path.join(destination,'SettingsBadge.tga'));
const badgeSize = badge.readUInt16LE(12);
function sampleBadge(x,y) {
  const sx=Math.max(0,Math.min(badgeSize-1,x*badgeSize-.5));
  const sy=Math.max(0,Math.min(badgeSize-1,y*badgeSize-.5));
  const left=Math.floor(sx),top=Math.floor(sy);
  const right=Math.min(left+1,badgeSize-1),bottom=Math.min(top+1,badgeSize-1);
  return [2,1,0,3].map(channel=>{
    const pixel=(col,row)=>badge[18+(row*badgeSize+col)*4+channel];
    const upper=pixel(left,top)+(pixel(right,top)-pixel(left,top))*(sx-left);
    const lower=pixel(left,bottom)+(pixel(right,bottom)-pixel(left,bottom))*(sx-left);
    return upper+(lower-upper)*(sy-top);
  });
}
const hammerAndGlow = [[.244,.233],[.427,.219],[.538,.219],[.586,.187],[.626,.158],
  [.673,.178],[.702,.224],[.751,.271],[.754,.423],[.626,.451],[.563,.50],
  [.574,.749],[.5,.808],[.427,.755],[.437,.493],[.375,.451],[.247,.432]];
const swordBlade = [[.50,.194],[.560,.322],[.536,.565],[.464,.565],[.440,.322]];
const swordGuard = [[.313,.516],[.415,.535],[.50,.565],[.585,.535],[.687,.516],
  [.668,.579],[.560,.611],[.440,.611],[.332,.579]];
const swordGrip = [[.454,.577],[.546,.577],[.532,.724],[.468,.724]];
const swordPommel = [[.50,.691],[.556,.740],[.525,.791],[.475,.791],[.444,.740]];
const coverage=(x,y,shape)=>1-smooth(-.004,.006,polygonDistance(x,y,shape));
texture('ActionBarSword',256,256,null,(x,y)=>{
  const original=sampleBadge(x,y);
  const replace=1-smooth(-.005,.026,polygonDistance(x,y,hammerAndGlow));
  const brush=.06*Math.sin(x*97+y*119)+.04*Math.sin(x*187-y*173);
  const light=Math.exp(-((x-.44)**2+(y-.33)**2)/.075);
  const enamel=mix([18,24,36],[45,55,75],clamp(.21+.65*light+brush));
  enamel.push(255*Math.pow(clamp((enamel[0]-26)/116),.72));
  let color=mix(original,enamel,replace);
  const polish=(metal,area)=>{
    color=mix(color,[...metal,255],area);
  };
  const bladeDepth=-polygonDistance(x,y,swordBlade);
  const facet=smooth(.496,.503,x);
  const cuttingEdge=Math.exp(-((bladeDepth-.006)**2)/.000041);
  const shine=Math.exp(-((y-.32+(x-.5)*1.5)**2)/.0045);
  const spine=Math.exp(-((x-.497)**2)/.000028);
  const gold=mix([255,222,133],[175,104,34],.77*facet+.14*y);
  polish(mix(gold,[255,252,213],clamp(.68*cuttingEdge+.38*shine+.53*spine)),coverage(x,y,swordBlade));
  const guardLight=Math.exp(-((y-.544-.15*(.19-Math.abs(x-.5)))**2)/.00021);
  const guard=mix([150,80,25],[255,240,171],clamp(.4+.60*guardLight));
  polish(guard,coverage(x,y,swordGuard));
  const wrap=.5+.5*Math.sin(2*Math.PI*(y*35+x*5));
  polish(mix([101,56,25],[232,172,73],.23+.60*wrap),coverage(x,y,swordGrip));
  const pommelLight=Math.exp(-((y-.732+(x-.5)*.32)**2)/.00025);
  polish(mix([161,89,27],[255,234,156],.47+.51*pommelLight),coverage(x,y,swordPommel));
  const flareX=Math.abs(x-.536),flareY=Math.abs(y-.319);
  const glint=Math.exp(-flareX/.020-flareY/.0034)+Math.exp(-flareX/.0034-flareY/.031);
  polish([255,246,191],clamp(glint*.58));
  color[3]/=255;
  return color;
});

// Shared palette for the console and the unit-frame plates.
function armorPanel(x,y,width,height,bevel) {
  const across=Math.min(x,1-x)*width;
  const down=Math.min(y,1-y)*height;
  return Math.min(across,down,(across+down-bevel)/Math.SQRT2);
}
function panelMetal(depth,y,red) {
  const shine=Math.exp(-((depth-1.8)**2)/1.4)*(.75+.25*(1-y));
  const inner=Math.exp(-((depth-5.25)**2)/1.7);
  const shadow=Math.exp(-((depth-7.6)**2)/3.4);
  const brushed=Math.sin(y*245)*1.35;
  return [23+132*shine+44*inner-10*shadow+29*red+brushed,
    23+89*shine+27*inner-9*shadow+3*red+brushed,
    29+44*shine+13*inner-9*shadow+4*red+brushed];
}
function consoleMetal(depth,y) {
  const enamel=(1-smooth(.03,.28,Math.abs(.66-y)))*smooth(8,16,depth)*.58;
  const ledge=Math.exp(-((y-.83)**2)/.00055)*smooth(6,12,depth);
  return panelMetal(depth,y,enamel).map((channel,index)=>channel+ledge*[39,22,9][index]);
}
texture('ActionConsolePlate',256,128,
  (x,y) => .96*smooth(-.86,.86,armorPanel(x,y,256,128,19)),
  (x,y) => consoleMetal(armorPanel(x,y,256,128,19),y));
function shoulderDepth(x,y) {
  const inset=.70*(1-smooth(.37,.63,y));
  const chamfer=.16*(1-smooth(0,.075,Math.min(y,1-y)));
  return Math.min((x-inset-chamfer)*64,Math.min(y,1-y)*128);
}
texture('ActionConsoleContour',64,128,
  (x,y)=>.96*smooth(-.82,.82,shoulderDepth(x,y)),
  (x,y)=>consoleMetal(shoulderDepth(x,y),y));
function unitChassisDepth(x,y) { return armorPanel(x,y,256,64,13); }
function unitChassisOpacity(x,y) {
  const depth=unitChassisDepth(x,y);
  const rim=1-smooth(6.1,8.25,depth);
  // Carry the dark metal behind the inner edge of each shoulder so it
  // overlaps the card body. The rails across the health and mana stay thin.
  const sideBacking=1-smooth(11.5,14,Math.min(x,1-x)*256);
  return smooth(-.72,.72,depth)*Math.max(rim,sideBacking);
}
texture('UnitArmorChassis',256,64,unitChassisOpacity,(x,y)=>{
  const depth=unitChassisDepth(x,y);
  const across=Math.min(x,1-x)*256;
  const down=Math.min(y,1-y)*64;
  const brightLip=Math.exp(-((depth-1.45)**2)/.66)*(.86+.14*(1-y));
  const insetLedge=Math.exp(-((depth-5.2)**2)/1.2);
  const seam=Math.exp(-((depth-3.25)**2)/.65);
  const flare=Math.exp(-((across-13)**2)/85)*Math.exp(-((down-3)**2)/14);
  const warmth=.13+.35*Math.exp(-((y-.84)**2)/.038);
  const base=consoleMetal(depth,y);
  const brushed=Math.sin(x*281+y*154)*1.35;
  const plate=mix(base.map(channel=>channel+brushed-9*seam),[83,50,34],warmth*insetLedge);
  const rim=mix(plate,[231,183,108],brightLip*.76+flare*.17);
  const well=Math.hypot(across-15,down-4.3);
  const stud=Math.hypot(across-14.65,down-3.85);
  const recess=(1-smooth(1.45,2.43,well));
  return mix(mix(rim,[19,17,21],recess*.94),[239,199,129],1-smooth(.50,1.44,stud));
});
texture('UnitRaidTargetEdge',256,64,unitChassisOpacity,(x,y)=>{
  const depth=unitChassisDepth(x,y);
  const lip=Math.exp(-((depth-1.87)**2)/2.7);
  const ledge=Math.exp(-((depth-5.12)**2)/.88);
  const glint=.68+.32*(1-y);
  const base=mix([39,27,18],[154,106,38],.85*ledge);
  return mix(base,[255,227,121],lip*glint);
});
texture('UnitArmorNameplate', 128, 32, () => 1, (x,y) => {
  const upper=Math.exp(-((y-.072)**2)/.0041);
  const lower=Math.exp(-((y-.921)**2)/.0046);
  const groove=Math.exp(-((y-.20)**2)/.0024);
  const enamel=Math.exp(-((y-.66)**2)/.105)*(.74+.26*Math.cos((x-.50)*Math.PI));
  const brushed=Math.sin(y*123+x*217)*1.3;
  return [20+78*upper+64*lower-10*groove+22*enamel+brushed,
    20+59*upper+44*lower-9*groove+6*enamel+brushed,
    26+38*upper+22*lower-9*groove+4*enamel+brushed];
});
const claspShape = [[.5,.035],[.94,.26],[.85,.69],[.5,.965],[.15,.69],[.06,.26]];
texture('UnitArmorClasp',64,64,(x,y)=>1-smooth(-.018,.018,polygonDistance(x,y,claspShape)),(x,y)=>{
  const depth=-polygonDistance(x,y,claspShape);
  const lip=Math.exp(-((depth-.045)**2)/.0011);
  const inner=Math.exp(-((depth-.115)**2)/.0010);
  const gloss=Math.exp(-((y-.27)**2)/.020)*(.65+.35*(1-x));
  const face=mix([23,19,26],[88,36,39],.3+.70*gloss);
  const frame=mix(mix(face,[119,78,43],inner*.72),[244,194,112],lip*(.67+.33*gloss));
  const center=Math.abs(x-.5)+.77*Math.abs(y-.46);
  return mix(frame,[245,205,134],1-smooth(.084,.128,center));
});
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
