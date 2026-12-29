// Robot de pruebas: juega solo, dentro de Studio, para medir lo difícil que es un jefe o lo que pega un arma.
//
//   node tools/robot.js viuda                           pelea 3 veces con ese jefe y dice cuánto le cuesta
//   node tools/robot.js viuda --nivel novato --veces 5
//   node tools/robot.js viuda --arma ak47               con otra arma (sin decirlo, Chispa)
//   node tools/robot.js tragamares --arma ak47          la batalla del mar, llevando el timón
//   node tools/robot.js jefes --veces 2                 con todos los jefes seguidos: para ver si cada uno cuesta más
//                                                       que el anterior (con 2 veces, un cuarto de hora)
//   node tools/robot.js armas                           daño por segundo de todas las armas (minuto y medio)
//   node tools/robot.js armas --arma rifle              solo el de esa, también apuntando al punto débil
//   node tools/robot.js paseo Isla6 "-237,30 -198,128 -132,106 -92,94"
//                                                       camina por esos puntos (x,z desde el centro de la isla) y dice
//                                                       si llega: aquí, del muelle a la terraza por la escalera
//
// Los niveles son novato, medio (el que usa si no se dice) y bueno: cambian lo que tarda en reaccionar, cuántos
// avisos ve venir y lo que falla al apuntar. Nunca se cura, y no gasta vidas: el golpe que lo tumbaría cuenta como una
// caída y lo deja en pie, con la vida llena. De los secuaces aparta a los que se le echan encima y despeja a ratos;
// cuenta cuántos salieron, a cuántos venció y lo que le quitaron. Pelea sin compañía: solo verá los que salen con una
// persona.
//
// Crea un lugar aparte, con el juego tal como está ahora en el disco y el robot dentro. Se abre en Studio (con
// --abrir se abre solo), se pulsa Play y no se toca nada: lo que mide sale en la consola, en las líneas que
// empiezan por [Robot]. No entra en el juego ni en el Studio que esté conectado a Rojo.
const { spawnSync } = require("node:child_process");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");

const ROOT = path.resolve(__dirname, "..");
const PLACE = path.join(os.tmpdir(), "voyager-robot.rbxlx");
const LEVELS = ["novato", "medio", "bueno"];

function fail(text) {
  console.error(text);
  process.exit(1);
}

function config(name) {
  return fs.readFileSync(path.join(ROOT, "src/shared/Config", `${name}.luau`), "utf8");
}

// Las paradas de la ruta, con el jefe que tenga cada una.
function readStops() {
  const blocks = config("RouteConfig").split(/\r?\n\t\tId = "/).slice(1);
  return blocks.map((text) => ({
    Id: text.slice(0, text.indexOf('"')),
    Kind: text.match(/Kind = "(\w+)"/)?.[1],
    Boss: text.match(/Species = "(\w+)"[^\n]*Boss = true/)?.[1],
  }));
}

function readPoints(text) {
  const points = (text ?? "").trim().split(/\s+/).map((pair) => pair.split(",").map(Number));
  const valid = points.length > 1 && points.every((pair) => pair.length === 2 && pair.every(Number.isFinite));
  return valid ? points : null;
}

// Qué hay que hacer (lo lee el robot) y en qué parada empieza.
function makePlan(args) {
  const option = (name, fallback) => {
    const at = args.indexOf(`--${name}`);
    return at < 0 ? fallback : args.splice(at, 2)[1];
  };
  const plan = { Level: option("nivel", "medio"), Times: Number(option("veces", 3)), Weapon: option("arma") };
  const [what, where, points] = args;
  const stops = readStops();
  // El Tragamares no está en ninguna parada: espera en el mar, al salir del último puerto.
  const last = stops.filter((stop) => stop.Kind === "City").at(-1);
  last.Boss = "tragamares";
  const bosses = stops.flatMap((stop) => stop.Boss ?? []);
  const weapons = config("WeaponConfig").match(/local Order = \{([^}]*)\}/)[1].match(/\w+/g);

  if (!LEVELS.includes(plan.Level)) {
    fail(`Niveles: ${LEVELS.join(", ")}`);
  } else if (!(plan.Times >= 1)) {
    fail("--veces es un número: --veces 5");
  } else if (plan.Weapon && !weapons.includes(plan.Weapon)) {
    fail(`Armas: ${weapons.join(", ")}`);
  }
  if (what === "armas") {
    return { ...plan, Mode: "Weapons", Stop: stops.find((stop) => stop.Kind === "City").Id };
  } else if (what === "paseo") {
    const stop = stops.find((entry) => entry.Id === where);
    const path = readPoints(points);
    if (!stop || !path) {
      fail(`Así: node tools/robot.js paseo Isla6 "-237,30 -198,128 -132,106 -92,94"\nParadas: ${stops.map((entry) => entry.Id).join(", ")}`);
    }
    return { ...plan, Mode: "Walk", Stop: stop.Id, Points: path };
  } else if (what === "jefes") {
    const tour = stops.filter((stop) => stop.Boss).map((stop) => ({ Boss: stop.Boss, Stop: stop.Id }));
    return { ...plan, Mode: "Tour", Tour: tour, Stop: tour[0].Stop };
  } else if (bosses.includes(what)) {
    return { ...plan, Mode: "Boss", Boss: what, Stop: stops.find((stop) => stop.Boss === what).Id };
  }
  return fail(`¿Qué mido? Un jefe (${bosses.join(", ")}), "jefes", "armas" o "paseo". Hay ejemplos al principio de tools/robot.js`);
}

// Las rutas de default.project.json salen de su carpeta, y esta copia se guarda en otra.
function absolute(node) {
  for (const [key, value] of Object.entries(node)) {
    if (key === "$path") {
      node[key] = path.join(ROOT, value);
    } else if (value && typeof value === "object") {
      absolute(value);
    }
  }
}

function build(plan) {
  const project = JSON.parse(fs.readFileSync(path.join(ROOT, "default.project.json"), "utf8"));
  const { ServerScriptService, StarterPlayer, Workspace } = project.tree;
  absolute(project.tree);
  ServerScriptService.Robot = { $path: path.join(__dirname, "robot", "servidor.server.luau") };
  ServerScriptService.RobotPlan = { $className: "StringValue", $properties: { Value: JSON.stringify(plan) } };
  StarterPlayer.StarterPlayerScripts.Robot = { $path: path.join(__dirname, "robot", "jugador.client.luau") };
  Workspace.$attributes = { EmpezarEn: plan.Stop };

  const file = path.join(os.tmpdir(), "voyager-robot.project.json");
  fs.writeFileSync(file, JSON.stringify(project, null, 2));
  const result = spawnSync("rojo", ["build", file, "-o", PLACE], { cwd: ROOT, encoding: "utf8" });
  if (result.status !== 0) {
    fail(result.error ? 'No encuentro rojo: instálalo con "rokit install"' : result.stderr);
  }
}

const args = process.argv.slice(2);
const open = args.includes("--abrir");
build(makePlan(args.filter((arg) => arg !== "--abrir")));
if (open) {
  spawnSync(process.platform === "win32" ? "explorer" : "open", [PLACE]);
}
console.log(`${open ? "Abriendo" : "Abre en Studio"} ${PLACE}\nPulsa Play y mira la consola: el robot lo hace todo.`);
