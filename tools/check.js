// Busca errores en el código sin abrir Studio: tipos, avisos y formato. Tarda unos segundos.
//
//   node tools/check.js          todo
//   node tools/check.js --hook   solo errores de tipos, y si hay alguno impide el Play. Lo lanza Claude Code
//                                por su cuenta (.claude/settings.json)
//
// Los tipos los mira luau-lsp, el que trae la extensión "Luau Language Server" de VS Code. Si no está instalada,
// esa parte se salta y lo dice. Si marca como error algo muy nuevo de Roblox que sí existe, abre VS Code (así
// se pone al día) o escribe ahí `:: any`.
const { spawnSync } = require("node:child_process");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");

const ROOT = path.resolve(__dirname, "..");
const HOOK = process.argv.includes("--hook");
const MAX_SHOWN = 30;

function run(program, args) {
  const result = spawnSync(program, args, { cwd: ROOT, encoding: "utf8", maxBuffer: 1 << 26 });
  return { ok: result.status === 0, missing: Boolean(result.error), text: `${result.stdout ?? ""}${result.stderr ?? ""}` };
}

function list(folder) {
  return fs.existsSync(folder) ? fs.readdirSync(folder) : [];
}

function findLuauLsp() {
  const extensions = path.join(os.homedir(), ".vscode", "extensions");
  const newest = list(extensions)
    .filter((name) => name.startsWith("johnnymorganz.luau-lsp-"))
    .sort((a, b) => a.localeCompare(b, undefined, { numeric: true }))
    .at(-1);
  const binary = newest && path.join(extensions, newest, "bin", process.platform === "win32" ? "server.exe" : "server");
  // Qué clases y propiedades existen en Roblox: la extensión lo descarga y lo mantiene al día.
  const settings = {
    win32: process.env.APPDATA ?? "",
    darwin: path.join(os.homedir(), "Library", "Application Support"),
  }[process.platform];
  const storage = path.join(
    settings ?? path.join(os.homedir(), ".config"),
    "Code/User/globalStorage/johnnymorganz.luau-lsp",
  );
  const types = list(storage).filter((name) => /^globalTypes\..*\.d\.luau$/.test(name));
  const definitions = types.find((name) => name.includes("PluginSecurity")) ?? types[0];
  if (!binary || !fs.existsSync(binary) || !definitions) {
    return null;
  }
  return { binary, definitions: path.join(storage, definitions) };
}

// Lista de problemas ("archivo:línea  mensaje"), o null si no se pudo mirar.
function checkTypes() {
  const lsp = findLuauLsp();
  // Con su número de proceso: así se puede pasar en dos copias del proyecto a la vez.
  const sourcemap = path.join(os.tmpdir(), `the-ultimate-voyager-sourcemap-${process.pid}.json`);
  if (!lsp || !run("rojo", ["sourcemap", "default.project.json", "--include-non-scripts", "-o", sourcemap]).ok) {
    return null;
  }
  const { text } = run(lsp.binary, [
    "analyze",
    `--definitions=${lsp.definitions}`,
    `--sourcemap=${sourcemap}`,
    "--formatter=plain",
    "src",
  ]);
  fs.rmSync(sourcemap, { force: true });
  const problems = [];
  for (const line of text.split(/\r?\n/)) {
    const found = line.match(/^(.+?\.luau)(?: \[.*?\])?:(\d+):[\d-]+: \(\w+\) (\w+): (.*)$/);
    if (found) {
      const file = path.relative(ROOT, path.resolve(ROOT, found[1])).replaceAll("\\", "/");
      problems.push({ kind: found[3], text: `${file}:${found[2]}  ${found[3]}: ${found[4]}` });
    } else if (problems.length > 0 && line.trim() && !/^\[(INFO|WARN)\]/.test(line)) {
      problems.at(-1).text += `\n    ${line.trim()}`;
    }
  }
  return problems;
}

function show(problems) {
  const shown = problems.slice(0, MAX_SHOWN).map((problem) => problem.text);
  const rest = problems.length - shown.length;
  return shown.join("\n") + (rest > 0 ? `\n... y ${rest} más` : "");
}

function hook() {
  let call = {};
  try {
    call = JSON.parse(fs.readFileSync(0, "utf8"));
  } catch {
    // Lanzado a mano: se revisa igual.
  }
  if (call.tool_input?.is_start === false) {
    return 0; // parar la partida siempre se puede
  }
  const errors = (checkTypes() ?? []).filter((problem) => /^(Type|Syntax)Error$/.test(problem.kind));
  if (errors.length === 0) {
    return 0;
  }
  console.error(`Hay ${errors.length} error(es) de tipos en src: arréglalos antes de dar a Play.\n${show(errors)}`);
  return 2;
}

function all() {
  let failed = false;
  const report = (name, ok, detail) => {
    failed ||= !ok;
    console.log(ok ? `✓ ${name}` : `✗ ${name}\n${detail}`);
  };
  const types = checkTypes();
  if (types) {
    report("Tipos", types.length === 0, show(types));
  } else {
    console.log('- Tipos: sin revisar. Hacen falta rojo y la extensión "Luau Language Server" de VS Code');
  }
  for (const [name, program, args] of [
    ["Avisos (selene)", "selene", ["src"]],
    ["Formato (stylua; se arregla con: stylua src)", "stylua", ["--check", "src"]],
  ]) {
    const { ok, missing, text } = run(program, args);
    report(name, ok, missing ? `no encuentro ${program}: instala las herramientas con "rokit install"` : text.trim());
  }
  return failed ? 1 : 0;
}

process.exitCode = HOOK ? hook() : all();
