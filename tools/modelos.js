// Lleva al juego lo que se modela en blender/taller (armas, skins, auras, golpes y números), sin subir nada a
// Roblox.
//
//   1. blender/taller/hacer.sh     Blender escribe modelos.json: sólidos convexos, con sus planos
//   2. node tools/modelos.js       crea un lugar aparte con esos datos. Se abre en Studio (con --abrir se abre solo) y, sin dar
//                                  a Play, se ejecuta en la barra de comandos:   require(game.ServerStorage.Hacer)()
//                                  Corta y une bloques hasta tener cada modelo. Luego, guardar el lugar (Ctrl+S)
//   3. node tools/modelos.js guardar     los saca de ese archivo y los deja en assets/<grupo>/<nombre>.rbxm
//
// Para rehacer solo algunos, sus nombres o su grupo:   node tools/modelos.js espada Auras
// La geometría va entera dentro de cada archivo, como en el hacha.
const { spawnSync } = require("node:child_process");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");

const ROOT = path.resolve(__dirname, "..");
const LUGAR = path.join(os.tmpdir(), "voyager-modelos.rbxlx");
const VACIO = "yuZpQdnvvUBOTYh1jqZ2cA=="; // así llama Studio a un dato vacío

function fallo(texto) {
  console.error(texto);
  process.exit(1);
}

function rojo(proyecto, salida) {
  const archivo = path.join(os.tmpdir(), "voyager-modelos.project.json");
  fs.writeFileSync(archivo, JSON.stringify(proyecto));
  const resultado = spawnSync("rojo", ["build", archivo, "-o", salida], { cwd: ROOT, encoding: "utf8" });
  if (resultado.status !== 0) {
    fallo(resultado.error ? 'No encuentro rojo: instálalo con "rokit install"' : resultado.stderr);
  }
}

function crear(pedidos) {
  const todos = JSON.parse(fs.readFileSync(path.join(ROOT, "blender/taller/modelos.json"), "utf8"));
  const datos = Object.fromEntries(Object.entries(todos).filter(([clave]) => !pedidos.length || clave.split("/").some((parte) => pedidos.includes(parte))));
  const cuantos = Object.keys(datos).length;
  if (!cuantos) {
    fallo(`No hay ninguno que se llame así. Los que hay: ${Object.keys(todos).join(", ")}`);
  }
  const lista = path.join(os.tmpdir(), "voyager-modelos.json");
  fs.writeFileSync(lista, JSON.stringify(datos));
  rojo({
    name: "voyager-modelos",
    tree: {
      $className: "DataModel",
      ServerStorage: { Hacer: { $path: path.join(__dirname, "modelos.luau") }, Lista: { $path: lista } },
    },
  }, LUGAR);
  console.log(`${cuantos} modelos. Abre ${LUGAR}, ejecuta require(game.ServerStorage.Hacer)() en la barra de comandos y guarda.`);
}

// Los objetos que cuelgan directamente de lo que empieza en `desde`: [{ inicio, fin }]
function hijos(xml, desde) {
  const marcas = /<Item |<\/Item>/g;
  marcas.lastIndex = desde;
  const lista = [];
  for (let hondo = 0, inicio = 0, marca = marcas.exec(xml); marca; marca = marcas.exec(xml)) {
    if (marca[0] === "</Item>") {
      hondo -= 1;
      if (hondo < 0) {
        break;
      } else if (hondo === 0) {
        lista.push({ inicio, fin: marcas.lastIndex });
      }
    } else {
      if (hondo === 0) {
        inicio = marca.index;
      }
      hondo += 1;
    }
  }
  return lista;
}

function guardar() {
  const xml = fs.readFileSync(LUGAR, "utf8");
  const nombreDe = (texto) => texto.match(/<string name="Name">([^<]*)<\/string>/)?.[1];
  const grupos = [...xml.matchAll(/<string name="Name">MODELOS_(\w+)<\/string>/g)];
  if (!grupos.length) {
    fallo("Ahí no hay modelos: ejecuta antes require(game.ServerStorage.Hacer)() y guarda el lugar.");
  }
  const compartidos = new Map([...xml.matchAll(/<SharedString md5="([^"]+)">([^<]*)<\/SharedString>/g)].map((trozo) => [trozo[1], trozo[0]]));
  for (const grupo of grupos) {
    const carpeta = path.join(ROOT, "assets", grupo[1]);
    fs.mkdirSync(carpeta, { recursive: true });
    for (const { inicio, fin } of hijos(xml, xml.indexOf("</Properties>", grupo.index))) {
      // ChildData2 son los bloques de antes de cortar: solo sirven para separar la pieza en Studio y ocupan la mitad.
      const modelo = xml.slice(inicio, fin).replace(/(<SharedString name="ChildData2">)[^<]*/g, `$1${VACIO}`);
      const usados = new Set([...modelo.matchAll(/<(?:SharedString|NetAssetRef) name="[^"]+">([^<]*)</g)].map((trozo) => trozo[1]));
      const suelto = path.join(os.tmpdir(), "voyager-modelo.rbxmx");
      const guardados = [...usados].map((clave) => compartidos.get(clave) ?? "").join("\n");
      fs.writeFileSync(suelto, `<roblox version="4">\n${modelo}\n<SharedStrings>\n${guardados}\n</SharedStrings>\n</roblox>`);
      const salida = path.join(carpeta, `${nombreDe(modelo)}.rbxm`);
      rojo({ name: nombreDe(modelo), tree: { $path: suelto } }, salida);
      console.log(`${path.relative(ROOT, salida)}  ${(fs.statSync(salida).size / 1024).toFixed(1)} KB`);
    }
  }
}

const args = process.argv.slice(2);
if (args[0] === "guardar") {
  guardar();
} else {
  crear(args.filter((arg) => arg !== "--abrir"));
  if (args.includes("--abrir")) {
    spawnSync(process.platform === "win32" ? "explorer" : "open", [LUGAR]);
  }
}
