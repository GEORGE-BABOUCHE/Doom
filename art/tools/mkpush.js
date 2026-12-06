// Prints an execute_luau snippet that writes the given repo files into Studio (Argon is disconnected).
// usage: node art/tools/mkpush.js src/...luau [more files] > out.luau ; paste into execute_luau (Edit)
// Path mapping: src/<Service>/<a>/<b>.luau -> game.<Service>.a.b ; init.luau = its folder; .server/.client suffixes.
const fs = require("fs"), path = require("path");
const ROOT = path.join(__dirname, "..", "..");
let out = "local function put(p, cls, src)\n\tlocal cur = game\n\tfor i, n in p do\n\t\tlocal nxt = cur:FindFirstChild(n)\n\t\tif not nxt then nxt = Instance.new(if i == #p then cls else \"Folder\"); nxt.Name = n; nxt.Parent = cur end\n\t\tcur = nxt\n\tend\n\tcur.Source = src\n\treturn #src\nend\nlocal r = {}\n";
for (const f of process.argv.slice(2)) {
	const rel = path.relative(path.join(ROOT, "src"), path.resolve(ROOT, f)).split(path.sep).join("/");
	const parts = rel.replace(/\.luau$/, "").split("/");
	const last = parts[parts.length - 1];
	if (last === "init") parts.pop();
	let cls = "ModuleScript";
	const tail = parts[parts.length - 1];
	if (tail.endsWith(".server")) { cls = "Script"; parts[parts.length - 1] = tail.slice(0, -7); }
	if (tail.endsWith(".client")) { cls = "LocalScript"; parts[parts.length - 1] = tail.slice(0, -7); }
	const src = fs.readFileSync(path.resolve(ROOT, f), "utf8").replace(/\r/g, "");
	let lvl = "=";
	while (src.includes("]" + lvl + "]")) lvl += "=";
	out += `r["${parts.join("/")}"] = put({ "${parts.join('", "')}" }, "${cls}", [${lvl}[${src}]${lvl}])\n`;
}
out += "return r\n";
process.stdout.write(out);
