#!/usr/bin/env python3
"""Writes the VeriApps Challenge from the primary specs in SRC/LEAN/SPEC/SPECS_FOR_HUMANS.

    python3 scripts/challenge.py          # rewrite SRC/LEAN/SPEC/Challenge.lean and Challenge/
    python3 scripts/challenge.py --check  # fail if they are out of date

The Challenge is what VeriLib's certificate worker checks the proofs against
(local_validate, scripts/VERIAPPS-CHECK.md). It states every primary spec as a
theorem without a proof:

    /-- the description, as in specs.csv -/
    theorem X.Proved.name : X.Spec.name := sorry

one file per topic, `SPEC/Challenge/<Category>/<Topic>.lean`, which imports the
file of `SPECS_FOR_HUMANS` that defines `X.Spec.name`. The worker takes the
category and the topic from the path and the description from the comment, and
accepts the Challenge only if the project proves a theorem of that name with
that statement. `SPEC/Challenge.lean` imports the topic files in the reading
order of `SPEC/ROSleanSpec.lean`.

The Challenge files are not modules of the Lake project (`lakefile.toml` keeps
them out of the `ROSleanSpec` library): the worker compiles them on its own,
with `SPEC` as the source directory, so their module names start with
`Challenge`.
"""
import pathlib
import re
import sys

import specs_csv

SPEC = specs_csv.SPEC
ROOT = SPEC / 'Challenge.lean'
DIR = SPEC / 'Challenge'


def files():
    """{path: text} of the whole Challenge."""
    imported = re.findall(r'^import SPEC\.SPECS_FOR_HUMANS\.(\w+)\.(\w+)$',
                          (SPEC / 'ROSleanSpec.lean').read_text(), re.M)
    out = {ROOT: ''.join(f'import Challenge.{cat}.{topic}\n' for cat, topic in imported)}
    for cat, topic in imported:
        text = (SPEC / 'SPECS_FOR_HUMANS' / cat / f'{topic}.lean').read_text()
        claims = []
        for m in specs_csv.PRIMARY.finditer(text):
            english = ' '.join(m.group(1).split())
            if '/-' in english or '-/' in english:
                sys.exit(f'{m.group(2)}: a comment inside the description')
            proof = specs_csv.proof_name(text, m.start(), m.group(2))
            spec = proof.replace('.Proved.', '.Spec.')
            claims.append(f'/-- {english} -/\ntheorem {proof} :\n    {spec} := sorry\n')
        if not claims:
            sys.exit(f'{cat}/{topic}.lean has no primary spec')
        out[DIR / cat / f'{topic}.lean'] = (
            f'import SPEC.SPECS_FOR_HUMANS.{cat}.{topic}\n\n' + '\n'.join(claims))
    return out


def main():
    want = files()
    have = {p for p in [ROOT, *DIR.rglob('*')] if p.is_file()}
    if '--check' in sys.argv:
        stale = sorted(str(p.relative_to(SPEC)) for p in have ^ set(want))
        stale += sorted(str(p.relative_to(SPEC)) for p in have & set(want)
                        if p.read_text() != want[p])
        if stale:
            sys.exit(f'the Challenge is out of date ({", ".join(stale)}): '
                     'run python3 scripts/challenge.py')
        return
    for p in have - set(want):
        p.unlink()
    for p, text in want.items():
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(text)


if __name__ == '__main__':
    main()
