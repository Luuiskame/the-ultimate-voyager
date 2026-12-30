// Junta en src/server/World/LobbyModel.rbxm lo que sacó exportar.py: los bloques (lo que choca y da sombra) y, si ya
// están subidas, las mallas. Los números de las mallas van en datos/subidas.json: { "L001": { "Mesh": 123, "Size": [x, y, z] } }.
//
//   bash correr.sh exportar.py && node montar.js
//
// Todo queda respecto al centro del lobby; lo pone en su sitio World/LobbyMap.luau.
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const { spawnSync } = require("node:child_process");

const datos = JSON.parse(fs.readFileSync(path.join(__dirname, "datos/colocacion.json"), "utf8"));
const archivoSubidas = path.join(__dirname, "datos/subidas.json");
const subidas = fs.existsSync(archivoSubidas) ? JSON.parse(fs.readFileSync(archivoSubidas, "utf8")) : {};
const SALIDA = process.env.LOBBY_SALIDA || path.resolve(__dirname, "../src/server/World/LobbyModel.rbxm");

const MATERIAL = { Slate: 800, Plaster: 2310, Wood: 512, Neon: 288, Metal: 1088, Fabric: 1312, WoodPlanks: 528, SmoothPlastic: 272, Marble: 784, LeafyGrass: 1284, Glass: 1568, Leather: 2309, Grass: 1280 };
// Lo que en Roblox no sale como en Blender (memoria: aspecto-en-roblox). "Material COLOR" o solo "Material".
const CAMBIOS = fs.existsSync(path.join(__dirname, "datos/tonos.json")) ? JSON.parse(fs.readFileSync(path.join(__dirname, "datos/tonos.json"), "utf8")) : {};
// Los bloques van un pelo más pequeños, para no asomar por la malla. Si aún no hay mallas, a su medida: se verían rendijas.
const HUECO = datos.mallas.every((m) => subidas[m.id]) ? 0.06 : 0;
const EDIFICIOS = /^(Salon|Tienda|Muelle|Tablon|titulo|Marcos|Cartel)/;
const SOMBRA = /^(Palma|Seco|Guirnaldas|Farola|Muelle|Tablon|Cartel)/; // al resto se la dan sus bloques

// CFrame = [x, y, z, r00..r22], por filas
const por = (a, b) => {
  const r = [];
  for (let i = 0; i < 3; i++) for (let j = 0; j < 3; j++) r.push([0, 1, 2].reduce((s, k) => s + a[3 + i * 3 + k] * b[3 + k * 3 + j], 0));
  const p = [0, 1, 2].map((i) => a[i] + a[3 + i * 3] * b[0] + a[4 + i * 3] * b[1] + a[5 + i * 3] * b[2]);
  return [...p, ...r];
};
const mueve = (x, y, z) => [x, y, z, 1, 0, 0, 0, 1, 0, 0, 0, 1];
const MEDIA_VUELTA = [0, 0, 0, -1, 0, 0, 0, 1, 0, 0, 0, -1];
const n = (v) => +v.toFixed(5);

// Dos cajas de distinto color con una cara en el mismo plano parpadean: se pelean por dibujarse. La más pequeña crece un pelo.
const PELO = 0.05;
function separa(cajas) {
  const eje = (c, k) => [c.cf[3 + k], c.cf[6 + k], c.cf[9 + k]];
  const punto = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
  let movidas = 0;
  for (let vuelta = 0; vuelta < 6; vuelta++) {
    let cambios = 0;
    for (let i = 0; i < cajas.length; i++) for (let j = i + 1; j < cajas.length; j++) {
      const a = cajas[i], b = cajas[j];
      if (a.color === b.color && a.material === b.material) continue;
      const d = [0, 1, 2].map((k) => b.cf[k] - a.cf[k]);
      if (Math.hypot(...d) > (Math.hypot(...a.medida) + Math.hypot(...b.medida)) / 2) continue;
      for (let k = 0; k < 3; k++) {
        const fuera = eje(a, k), m = [0, 1, 2].find((q) => Math.abs(punto(fuera, eje(b, q))) > 0.9999);
        if (m === undefined) continue;
        for (const s of [1, -1]) {
          if (Math.abs(s * a.medida[k] / 2 - punto(d, fuera) - s * b.medida[m] / 2) > PELO / 2) continue;
          const pisan = [0, 1, 2].filter((q) => q !== k).every((q) => {
            const u = eje(a, q), p = punto(d, u), r = [0, 1, 2].reduce((t, w) => t + Math.abs(punto(u, eje(b, w))) * b.medida[w] / 2, 0);
            return Math.min(a.medida[q] / 2, p + r) - Math.max(-a.medida[q] / 2, p - r) > 0.05;
          });
          if (!pisan) continue;
          const cara = (c, n) => c.medida.reduce((x, y) => x * y) / c.medida[n];
          const [c, n] = cara(a, k) < cara(b, m) ? [a, k] : [b, m];
          c.medida[n] += PELO;
          for (let q = 0; q < 3; q++) c.cf[q] += fuera[q] * s * PELO / 2;
          cambios++;
        }
      }
    }
    movidas += cambios;
    if (!cambios) break;
  }
  return movidas;
}

let ref = 0;
function pieza(clase, nombre, cf, medida, material, color, extra) {
  const cambio = CAMBIOS[`${material} ${color}`] ?? CAMBIOS[material] ?? {};
  const tono = parseInt(cambio.Color ?? color, 16) + 0xff000000;
  const ejes = ["X", "Y", "Z", "R00", "R01", "R02", "R10", "R11", "R12", "R20", "R21", "R22"];
  const props = {
    Name: ["string", nombre], Anchored: ["bool", true], CanTouch: ["bool", false],
    CFrame: ["CoordinateFrame", ejes.map((e, i) => `<${e}>${n(cf[i])}</${e}>`).join("")],
    size: ["Vector3", ["X", "Y", "Z"].map((e, i) => `<${e}>${n(medida[i])}</${e}>`).join("")],
    Color3uint8: ["Color3uint8", tono], Material: ["token", MATERIAL[cambio.Material ?? material]],
    TopSurface: ["token", 0], BottomSurface: ["token", 0], ...extra,
  };
  if (clase === "MeshPart") { delete props.TopSurface; delete props.BottomSurface; }
  const texto = Object.entries(props).map(([k, [t, v]]) => `<${t} name="${k}">${v}</${t}>`).join("");
  return `<Item class="${clase}" referent="R${ref++}"><Properties>${texto}</Properties></Item>`;
}
const grupo = (clase, nombre, hijos) => `<Item class="${clase}" referent="R${ref++}"><Properties><string name="Name">${nombre}</string></Properties>${hijos.join("\n")}</Item>`;

const barrote = (d) => d.material === "Metal" && d.tipo === "caja" && Math.min(...d.medida) < 0.2 && d.modulo !== "Guirnaldas"; // los de los faroles: ni se notan
const separadas = HUECO ? 0 : separa([
  ...datos.choques.filter((b) => b.material !== "TEJADO" && b.material !== "Glass"),
  ...datos.detalles.filter((d) => d.tipo === "caja" && d.material !== "Glass" && !barrote(d)),
]);

const bloques = [];
for (const b of datos.choques) {
  if (b.material === "TEJADO") {
    const [w, h, d] = b.medida;
    for (const giro of [mueve(0, 0, 0), MEDIA_VUELTA]) bloques.push(pieza("WedgePart", b.modulo, por(por(b.cf, giro), mueve(0, (h - 0.4) / 2, -d / 4)), [w, h - 0.4, d / 2], "Slate", b.color, {}));
  } else {
    const vidrio = b.material === "Glass";
    bloques.push(pieza("Part", b.modulo, b.cf, b.medida.map((v) => Math.max(v - HUECO * 2, 0.05)), b.material, b.color, { shape: ["token", 1], Transparency: ["float", vidrio ? 1 : 0] }));
  }
}

const modulos = [];
let piezas = 0, faltan = new Set();
for (const copia of datos.copias) {
  const hijos = [];
  for (const malla of datos.mallas.filter((m) => m.modulo === copia.modulo)) {
    const subida = subidas[malla.id];
    if (!subida) { faltan.add(malla.id); continue; }
    const e = copia.escala, plana = Math.abs(e[0] - e[1]) > 1e-3 || Math.abs(e[0] - e[2]) > 1e-3;
    const cf = por(copia.cf, mueve(...malla.centro.map((v, i) => v * e[i])));
    hijos.push(pieza("MeshPart", malla.id, cf, malla.medida.map((v, i) => v * e[i]), malla.material, malla.color, {
      MeshId: ["Content", `<url>rbxassetid://${subida.Mesh}</url>`],
      InitialSize: ["Vector3", ["X", "Y", "Z"].map((k, i) => `<${k}>${subida.Size[i]}</${k}>`).join("")],
      CanCollide: ["bool", false], CanQuery: ["bool", false],
      CastShadow: ["bool", SOMBRA.test(copia.modulo) && malla.material !== "Neon"],
      CollisionFidelity: ["token", 2], RenderFidelity: ["token", EDIFICIOS.test(copia.modulo) ? 1 : 0],
      DoubleSided: ["bool", malla.material === "LeafyGrass"],
      Transparency: ["float", malla.material === "Glass" ? 0.8 : 0],
    }));
  }
  piezas += hijos.length;
  if (hijos.length) modulos.push(grupo("Model", copia.modulo, hijos));
}

// Sin todas las mallas, el lobby se completa con piezas de Roblox, y las plantas las pone Kit (LobbyMap).
const detalles = [], plantas = [];
if (faltan.size) {
  for (const d of datos.detalles) {
    if (barrote(d)) continue;
    const extra = { CanCollide: ["bool", false], CanQuery: ["bool", false], CastShadow: ["bool", d.medida.reduce((a, b) => a * b) > 60 && d.material !== "Neon"] };
    const clase = d.tipo === "cuna" ? "WedgePart" : "Part";
    if (clase === "Part") extra.shape = ["token", d.tipo === "cilindro" ? 2 : 1];
    detalles.push(pieza(clase, d.modulo, d.cf, d.medida, d.material === "LeafyGrass" ? "Grass" : d.material, d.color, extra));
  }
  for (const c of datos.copias) {
    const planta = c.modulo.match(/^(Palma|Pita|Seco|Maceta|Jard)/)?.[1];
    if (planta) plantas.push(pieza("Part", planta, c.cf, [1, 1, 1], "Grass", "2F5E43", { Transparency: ["float", 1], CanCollide: ["bool", false] }));
  }
}

const trabajo = fs.mkdtempSync(path.join(os.tmpdir(), "voyager-lobby-"));
fs.writeFileSync(path.join(trabajo, "m.rbxmx"), `<roblox version="4">\n${grupo("Folder", "LobbyModel", [grupo("Folder", "Bloques", bloques), grupo("Folder", "Mallas", modulos), grupo("Folder", "Detalles", detalles), grupo("Folder", "Plantas", plantas)])}\n</roblox>`);
fs.writeFileSync(path.join(trabajo, "m.project.json"), JSON.stringify({ name: "LobbyModel", tree: { $path: "m.rbxmx" } }));
const rojo = spawnSync("rojo", ["build", path.join(trabajo, "m.project.json"), "-o", SALIDA], { cwd: path.resolve(__dirname, ".."), encoding: "utf8" });
fs.rmSync(trabajo, { recursive: true });
if (rojo.status !== 0) { console.error(rojo.stderr || rojo.error); process.exit(1); }
console.log(`${bloques.length} bloques y ${piezas} mallas en ${modulos.length} módulos; ${Math.round(fs.statSync(SALIDA).size / 1024)} KB.${faltan.size ? ` Sin subir: ${faltan.size} mallas; en su lugar, ${detalles.length} piezas y ${plantas.length} plantas. Caras separadas para que no parpadeen: ${separadas}.` : ""}`);
