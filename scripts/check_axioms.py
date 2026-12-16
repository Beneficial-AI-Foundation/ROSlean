#!/usr/bin/env python3
"""Fail unless the proof of every spec, main or other, uses only the standard axioms propext,
Classical.choice and Quot.sound, or an axiom that allowed-axioms.txt lists for it.

    cd SRC/LEAN && python3 ../../scripts/check_axioms.py

Run it from SRC/LEAN, the Lake project, after `lake build` there: it calls `lake env lean`. The
specs and the names of their proofs come from SPEC/dependencies.json, which scripts/SpecGraph.lean
writes from the compiled proofs; run that first (CI fails if the committed file is out of date).

allowed-axioms.txt (optional, next to this script; ROSlean has none): one line per exception,
"<full proof name> <axiom pattern>", e.g. "ROSlean.Mux.Proved.x *._native.bv_decide.ax_*". The
pattern is matched with fnmatch. Every listed exception must be disclosed in the spec's English and
its category README. Anything else (sorryAx, another axiom) fails."""
import fnmatch, json, os, re, subprocess, sys, tempfile

STANDARD = {'propext', 'Classical.choice', 'Quot.sound'}
if len(sys.argv) > 1:
    sys.exit(__doc__)

allowed = {}                                    # proof name -> [axiom patterns]
allow_file = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'allowed-axioms.txt')
if os.path.exists(allow_file):
    for line in open(allow_file, encoding='utf-8'):
        parts = line.split('#', 1)[0].split()
        if len(parts) == 2:
            allowed.setdefault(parts[0], []).append(parts[1])
        elif parts:
            sys.exit(f'{allow_file}: expected "<proof name> <axiom pattern>": {line.strip()}')

with open('SPEC/dependencies.json', encoding='utf-8') as f:
    specs = json.load(f)
unproved = [s for s, v in specs.items() if not v['proof']]
if unproved or not specs:
    sys.exit(f'SPEC/dependencies.json: specs without a proof: {unproved or "no specs at all"}')
full = [v['proof'] for v in specs.values()]

src = 'import PROOF.ROSlean\n' + ''.join(f'#print axioms {n}\n' for n in full)
with tempfile.NamedTemporaryFile('w', suffix='.lean', delete=False, encoding='utf-8') as f:
    f.write(src)
try:
    r = subprocess.run(['lake', 'env', 'lean', f.name], capture_output=True, text=True)
finally:
    os.unlink(f.name)
out = r.stdout + r.stderr
if r.returncode != 0:
    sys.exit('lean failed (an unknown name? run from SRC/LEAN after lake build):\n' + out)
# One result per #print axioms, in order: "... depends on axioms: [a, b]" (the list may wrap)
# or "... does not depend on any axioms".
found = re.findall(r'depends on axioms: \[([^\]]*)\]|does not depend on any axioms', out)
if len(found) != len(full):
    sys.exit(f'expected {len(full)} results, got {len(found)}:\n' + out)
failed, trusted = [], []
for name, axioms in zip(full, found):
    used = {a.strip() for a in axioms.split(',') if a.strip()} - STANDARD
    ok = {a for a in used if any(fnmatch.fnmatchcase(a, p) for p in allowed.get(name, []))}
    if ok:
        trusted.append(f'{name}: {len(ok)} listed axiom(s), e.g. {sorted(ok)[0]}')
    if used - ok:
        failed.append(f'{name}: {sorted(used - ok)}')
for n in sorted(set(allowed) - set(full)):
    print(f'note: allowed-axioms.txt lists {n}, which is not the proof of a spec')
if failed:
    sys.exit('non-standard axioms (sorryAx means a sorry):\n' + '\n'.join(failed))
for t in trusted:
    print('trusted (listed in allowed-axioms.txt):', t)
print(f'axioms ok: {len(full)} specs ({sum(v["class"] == "MAIN" for v in specs.values())} main)' + (f', {len(trusted)} with listed exceptions' if trusted else ''))
