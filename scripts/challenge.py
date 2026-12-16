#!/usr/bin/env python3
"""Writes the VeriApps Challenge from the main specs in SRC/LEAN/SPEC/MainSpecs.

    python3 scripts/challenge.py          # rewrite SRC/LEAN/SPEC/Challenge.lean and Challenge/
    python3 scripts/challenge.py --check  # fail if they are out of date

The Challenge is the list of claims that VeriLib checks against the proofs and
states on the certificate (https://veriapps.org). It states every main spec as
a theorem without a proof:

    /-- the description -/
    theorem X.Proved.name : X.Spec.name := sorry

A main spec is a Lean definition `X.Spec.name` preceded by a comment that starts
with `/-- MAIN SPEC:`; its proof is the theorem `X.Proved.name` under
PROOF/ROSlean/Verified/MainSpecs. There is one Challenge file per topic,
`SPEC/Challenge/<Category>/<Topic>.lean`, which imports the file of `MainSpecs`
that defines `X.Spec.name`. VeriLib takes the category and the topic from the
path and the description from the comment, and accepts the Challenge only if the
project proves a theorem of that name with that statement. `SPEC/Challenge.lean`
imports the topic files in the reading order of `SPEC/ROSleanSpec.lean`.

The Challenge files are not modules of the Lake project (`lakefile.toml` keeps
them out of the `ROSleanSpec` library): VeriLib compiles them on its own, with
`SPEC` as the source directory, so their module names start with `Challenge`.
"""
import pathlib
import re
import sys

LEAN = pathlib.Path(__file__).resolve().parent.parent / 'SRC' / 'LEAN'
SPEC = LEAN / 'SPEC'
ROOT = SPEC / 'Challenge.lean'
DIR = SPEC / 'Challenge'
MAIN = re.compile(r'/--\s*MAIN SPEC:(.*?)-/\s*def\s+(\S+)', re.S)
NAMESPACE = re.compile(r'^(namespace|end)\b[ \t]*(\S*)', re.M)


def proof_name(text, pos, name):
    """The proof of the spec `name` defined at `pos` in `text`: the spec lives in
    a namespace `X.Spec`, its proof is the theorem `X.Proved.name`."""
    stack = []
    for m in NAMESPACE.finditer(text, 0, pos):
        if m.group(1) == 'namespace':
            stack.append(m.group(2))
        elif stack and m.group(2) and stack[-1] == m.group(2):
            stack.pop()
    ns = '.'.join(stack)
    if not ns.endswith('.Spec'):
        sys.exit(f'{name}: not in a namespace ending in .Spec ({ns or "none"})')
    return f'{ns[:-len(".Spec")]}.Proved.{name}'


def files():
    """{path: text} of the whole Challenge."""
    imported = re.findall(r'^import SPEC\.MainSpecs\.(\w+)\.(\w+)$',
                          (SPEC / 'ROSleanSpec.lean').read_text(), re.M)
    on_disk = {(p.parent.name, p.stem) for p in (SPEC / 'MainSpecs').glob('*/*.lean')}
    if on_disk != set(imported):
        sys.exit(f'ROSleanSpec.lean and MainSpecs disagree: {sorted(on_disk ^ set(imported))}')
    proofs = '\n'.join(p.read_text() for p in (LEAN / 'PROOF').rglob('*.lean'))
    out = {ROOT: ''.join(f'import Challenge.{cat}.{topic}\n' for cat, topic in imported)}
    for cat, topic in imported:
        text = (SPEC / 'MainSpecs' / cat / f'{topic}.lean').read_text()
        claims = []
        for m in MAIN.finditer(text):
            english = ' '.join(m.group(1).split())
            if '/-' in english or '-/' in english:
                sys.exit(f'{m.group(2)}: a comment inside the description')
            proof = proof_name(text, m.start(), m.group(2))
            if not re.search(rf'^theorem {re.escape(proof)}\b', proofs, re.M):
                sys.exit(f'no theorem {proof} under SRC/LEAN/PROOF')
            spec = proof.replace('.Proved.', '.Spec.')
            claims.append(f'/-- {english} -/\ntheorem {proof} :\n    {spec} := sorry\n')
        if not claims:
            sys.exit(f'{cat}/{topic}.lean has no main spec')
        out[DIR / cat / f'{topic}.lean'] = (
            f'import SPEC.MainSpecs.{cat}.{topic}\n\n' + '\n'.join(claims))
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
