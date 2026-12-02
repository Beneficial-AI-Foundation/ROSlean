"""Runs bench_cm over the outline zones and prints one JSON line per case and a table.

    python3 run_matrix.py <path to bench_cm> <out.jsonl>

Each case is run three times; of each median and 99th percentile the lowest is kept.
"""
import json
import subprocess
import sys

exe, out_path = sys.argv[1], sys.argv[2]
cases = []
for readings in (360, 1080):
    for zones in ('stop4', 'approach4', 'stop16', 'approach16'):
        for scan in ('clear', 'mid'):
            cases.append((readings, zones, scan, 1.2))
    for zones in ('approach4', 'approach16'):
        cases.append((readings, zones, 'clear', 2.0))

rows = []
with open(out_path, 'w') as f:
    for readings, zones, scan, horizon in cases:
        best = None
        for _ in range(3):
            out = subprocess.run(
                [exe, '--readings', str(readings), '--zones', zones, '--scan', scan,
                 '--horizon', str(horizon), '--iters', '4000', '--warmup', '1000'],
                capture_output=True, text=True).stdout.strip().splitlines()[-1]
            d = json.loads(out)
            cur = dict(lc=d['lean_cmd_ns']['p50'], ls=d['lean_scan_ns']['p50'],
                       uc=d['upstream_cmd_ns']['p50'], us=d['upstream_scan_ns']['p50'],
                       lc99=d['lean_cmd_ns']['p99'], uc99=d['upstream_cmd_ns']['p99'],
                       kind=d['lean_out_kind'], ratio=d['lean_ratio'], up=d['upstream_action'])
            if best is None:
                best = cur
            else:
                for k in ('lc', 'ls', 'uc', 'us', 'lc99', 'uc99'):
                    best[k] = min(best[k], cur[k])
        row = dict(readings=readings, zones=zones, scan=scan, horizon=horizon, **best)
        rows.append(row)
        f.write(json.dumps(row) + '\n')
        f.flush()

print('readings zones      scan  hor | lean cmd  up cmd   x   | lean scan up scan | '
      'lean p99  up p99 | kind ratio upstream')
for d in rows:
    print(f"{d['readings']:>5} {d['zones']:<10} {d['scan']:<5} {d['horizon']:.1f} | "
          f"{d['lc'] / 1000:7.1f} {d['uc'] / 1000:7.1f} {d['lc'] / d['uc']:5.1f} | "
          f"{d['ls'] / 1000:7.1f} {d['us'] / 1000:7.1f} | "
          f"{d['lc99'] / 1000:7.1f} {d['uc99'] / 1000:7.1f} | "
          f"{d['kind']} {d['ratio']:.3f} {d['up']}")
