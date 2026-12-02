// Random inputs for the simulation behind the approach action, and what the
// function compiled into roslean_core.wasm (tools/approach_entry.cpp around
// the node's approach.hpp) returns for them. claims.sh compares the answers
// with those of the same header compiled for the host.
//
//   node claims_wasm.mjs <cases file to write> <answers file to write> [count, default 20000]
import { writeFileSync } from 'node:fs';
import createRosleanCore from '../../roslean_core.js';

const M = await createRosleanCore();
if (M._roslean_core_initialize() === 0) throw new Error('initialisation failed');

let s = 12345;
const rnd = () => { s ^= s << 13; s >>>= 0; s ^= s >>> 17; s ^= s << 5; s >>>= 0; return s / 4294967296; };
const f64 = new Float64Array(1), u64 = new BigUint64Array(f64.buffer);
const hex = (a) => Buffer.from(a.buffer, a.byteOffset, a.byteLength).toString('hex');
function put(arr) {
  const b = new Uint8Array(arr.buffer, arr.byteOffset, arr.byteLength);
  const p = M._malloc(b.length || 1);
  M.HEAPU8.set(b, p);
  return p;
}

const count = Number(process.argv[4] || 20000);
const cases = [], answers = [];
for (let c = 0; c < count; c++) {
  // An outline of 4, 8 or 16 vertices (clockwise, as float), or a circle;
  // 1 to 40 points within 1.2 m; a command with rotation, sometimes with
  // lateral velocity; min_points 1 to 3; three pairs of times.
  const circle = c % 7 === 6 ? 1 : 0;
  const nv = circle ? 0 : [4, 4, 8, 16][c % 4], np = 1 + Math.floor(rnd() * 40);
  const radius = 0.1 + rnd() * 0.3;
  const verts = new Float64Array(2 * nv), pts = new Float64Array(2 * np);
  for (let i = 0; i < nv; i++) {
    const a = Math.PI / 4 - 2 * Math.PI * i / nv;
    verts[2 * i] = Math.fround(radius * Math.cos(a));
    verts[2 * i + 1] = Math.fround(radius * Math.sin(a));
  }
  for (let i = 0; i < 2 * np; i++) pts[i] = (rnd() - 0.5) * 2.4;
  const vel = new Float64Array([(rnd() - 0.3) * 0.8, c % 5 === 0 ? (rnd() - 0.5) * 0.3 : 0, (rnd() - 0.5) * 3]);
  const minPoints = 1 + Math.floor(rnd() * 3);
  const times = new Float64Array([[1.2, 2.0, 0.7][c % 3], [0.1, 0.1, 0.05][c % 3]]);
  const vp = put(verts), pp = put(pts);
  f64[0] = M._roslean_pg_approach_claim(circle, radius, vp, nv, pp, np, vel[0], vel[1], vel[2], minPoints, times[0], times[1]);
  M._free(vp); M._free(pp);
  cases.push([circle, hex(new Float64Array([radius])), nv, np, nv ? hex(verts) : '-', hex(pts), hex(vel), minPoints, hex(times)].join(' '));
  answers.push(u64[0].toString(16));
}
writeFileSync(process.argv[2], cases.join('\n') + '\n');
writeFileSync(process.argv[3], answers.join('\n') + '\n');
