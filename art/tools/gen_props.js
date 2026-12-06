// art/props/props_prims.json (Blender props, roblox space, per prop attach point = origin) -> PropData.luau:
// every primitive becomes plain Roblox parts (no uploaded meshes): box = Block, cyl = Cylinder, ball / ellipse = Block +
// SpecialMesh Sphere, star = disc + 10 wedges, torus = ring of blocks. Rows: { shape, sx, sy, sz, x, y, z, R00..R22, r, g, b, neon, sphere }.
const fs = require("fs"), path = require("path");
const ROOT = path.join(__dirname, "..", "..");
const prims = JSON.parse(fs.readFileSync(path.join(ROOT, "art/props/props_prims.json"), "utf8"));
const rad = (d) => (d * Math.PI) / 180;
const mul = (A, B) => A.map((r, i) => [0, 1, 2].map((j) => r[0] * B[0][j] + r[1] * B[1][j] + r[2] * B[2][j]));
const mv = (A, v) => [0, 1, 2].map((i) => A[i][0] * v[0] + A[i][1] * v[1] + A[i][2] * v[2]);
const Rx = (a) => [[1, 0, 0], [0, Math.cos(a), -Math.sin(a)], [0, Math.sin(a), Math.cos(a)]];
const Ry = (a) => [[Math.cos(a), 0, Math.sin(a)], [0, 1, 0], [-Math.sin(a), 0, Math.cos(a)]];
const Rz = (a) => [[Math.cos(a), -Math.sin(a), 0], [Math.sin(a), Math.cos(a), 0], [0, 0, 1]];
const I = [[1, 0, 0], [0, 1, 0], [0, 0, 1]];
const euler = (r) => mul(Rz(rad(r[2])), mul(Ry(rad(r[1])), Rx(rad(r[0])))); // mathutils Euler "XYZ" = Rz * Ry * Rx
const add = (a, b) => a.map((x, i) => x + b[i]);
const sc = (a, s) => a.map((x) => x * s);
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const fromCols = (X, Y, Z) => [[X[0], Y[0], Z[0]], [X[1], Y[1], Z[1]], [X[2], Y[2], Z[2]]];
const AXIS = { x: I, y: Rz(Math.PI / 2), z: Ry(-Math.PI / 2) }; // part X (cylinder axis) -> roblox axis

const out = {};
let curName = "";
function row(prop, shape, size, pos, R, col, neon, sphere) {
	(out[prop] = out[prop] || []).push({ shape, size, pos, R, col, neon: !!neon, sphere: !!sphere, name: curName });
}
for (const p of prims) {
	const R = euler(p.r || [0, 0, 0]);
	curName = p.n.replace(/^[A-Za-z]+_/, "");
	if (p.k === "box") row(p.p, "Block", p.s, p.c, R, p.col, p.neon);
	else if (p.k === "cyl") row(p.p, "Cylinder", [p.h, 2 * p.rad, 2 * p.rad], p.c, mul(R, AXIS[p.axis]), p.col, p.neon);
	else if (p.k === "ball" || p.k === "ellipse") row(p.p, "Block", p.s, p.c, R, p.col, p.neon, true);
	else if (p.k === "torus") {
		const A = mul(R, AXIS[p.axis]); // ring normal = A * x
		const u = mv(A, [0, 1, 0]), v = mv(A, [0, 0, 1]), nrm = mv(A, [1, 0, 0]);
		const N = 10;
		for (let k = 0; k < N; k++) {
			const t = (2 * Math.PI * k) / N;
			const radial = add(sc(u, Math.cos(t)), sc(v, Math.sin(t)));
			const tangent = add(sc(u, -Math.sin(t)), sc(v, Math.cos(t)));
			const X = cross(radial, tangent);
			row(p.p, "Block", [2 * p.rad, 2 * p.rad, ((2 * Math.PI * p.R) / N) * 1.15], add(p.c, sc(radial, p.R)), fromCols(radial, cross(tangent, radial), tangent), p.col, false);
			void X; void nrm;
		}
	} else if (p.k === "star") {
		const ri = p.ri, ro = p.ro, h = p.h;
		row(p.p, "Cylinder", [h, 2 * ri, 2 * ri], p.c, mul(R, AXIS.z), p.col, false);
		const H = ro - ri * Math.cos(rad(36)), hw = ri * Math.sin(rad(36));
		for (let i = 0; i < 5; i++) {
			const a = Math.PI / 2 + (i * 2 * Math.PI) / 5;
			const d = [Math.cos(a), Math.sin(a), 0], q = [-Math.sin(a), Math.cos(a), 0];
			const base = sc(d, ri * Math.cos(rad(36)));
			for (const side of [1, -1]) {
				const Z = sc(q, side), Y = d, X = cross(Y, Z);
				const local = add(add(base, sc(d, H / 2)), sc(q, -side * hw / 2));
				row(p.p, "Wedge", [h, H, hw], add(p.c, mv(R, local)), mul(R, fromCols(X, Y, Z)), p.col, false);
			}
		}
	}
}
const f = (x) => (Math.abs(x) < 5e-5 ? "0" : String(Math.round(x * 10000) / 10000));
let src = "-- generated from art/doom_anims.blend (Props collection) by art/tools/gen_props.js: edit art/tools/props_build.py, not this file\n";
src += "-- prop -> parts relative to the prop's attach point: { shape, size x/y/z, pos x/y/z, R00..R22, r, g, b, neon, sphere mesh, name }\nreturn {\n";
for (const [prop, rows] of Object.entries(out)) {
	src += `\t${prop} = {\n`;
	for (const r of rows) {
		const m = r.R;
		src += `\t\t{ "${r.shape}", ${r.size.map(f).join(", ")}, ${r.pos.map(f).join(", ")}, ${[m[0][0], m[0][1], m[0][2], m[1][0], m[1][1], m[1][2], m[2][0], m[2][1], m[2][2]].map(f).join(", ")}, ${r.col.join(", ")}, ${r.neon}, ${r.sphere}, "${r.name}" },\n`;
	}
	src += "\t},\n";
}
src += "}\n";
fs.writeFileSync(path.join(ROOT, "src/ReplicatedStorage/Modules/Shared/PropData.luau"), src);
console.log(Object.entries(out).map(([k, v]) => `${k}:${v.length}`).join(" "), src.length);
