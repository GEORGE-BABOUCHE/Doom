// Converts art/anim_export.json (written by r6lib.export in Blender) into one ModuleScript per clip:
// src/ReplicatedStorage/Modules/Shared/AnimData/<Clip>.luau. Usage: node gen_animdata.js [clipName ...] (default: all).
// Encoding: each frame of a joint = 7 numbers (x, y, z, qx, qy, qz, qw), 2 chars each of a 64-symbol alphabet (12 bits,
// offset 2048): positions round(v * 500) (+-4 studs), quaternion parts round(v * 2000). Joints at rest all clip are left out.
const fs = require("fs");
const path = require("path");
const ROOT = path.join(__dirname, "..", "..");
const OUT = path.join(ROOT, "src/ReplicatedStorage/Modules/Shared/AnimData");
const ABC = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_";

function enc(v, i) {
	const n = Math.round(v * (i % 7 < 3 ? 500 : 2000)) + 2048;
	if (n < 0 || n >= 4096) throw new Error("value out of range: " + v);
	return ABC[(n >> 6) & 63] + ABC[n & 63];
}
function isRest(arr) {
	for (let i = 0; i < arr.length; i += 7) {
		if (Math.abs(arr[i]) > 1e-3 || Math.abs(arr[i + 1]) > 1e-3 || Math.abs(arr[i + 2]) > 1e-3) return false;
		if (Math.abs(arr[i + 3]) > 1e-3 || Math.abs(arr[i + 4]) > 1e-3 || Math.abs(arr[i + 5]) > 1e-3) return false;
	}
	return true;
}

const data = JSON.parse(fs.readFileSync(path.join(ROOT, "art/anim_export.json"), "utf8"));
const only = process.argv.slice(2);
fs.mkdirSync(OUT, { recursive: true });
for (const [name, clip] of Object.entries(data)) {
	if (only.length && !only.includes(name)) continue;
	const lines = [];
	for (const [joint, arr] of Object.entries(clip.j)) {
		if (isRest(arr)) continue;
		lines.push(`\t\t["${joint}"] = "${arr.map((v, i) => enc(v, i)).join("")}",`);
	}
	const extra = clip.meta ? Object.entries(clip.meta).map(([k, v]) => `${k} = ${JSON.stringify(v)}, `).join("") : "";
	const src = `-- generated from art/doom_anims.blend (action "${name}") by art/tools/gen_animdata.js: edit the Blender action, not this file\nreturn {\n\tfps = ${clip.fps}, n = ${clip.n}, loop = ${clip.loop}, ${extra}\n\tj = {\n${lines.join("\n")}\n\t},\n}\n`;
	fs.writeFileSync(path.join(OUT, name + ".luau"), src);
	console.log(name, src.length);
}
