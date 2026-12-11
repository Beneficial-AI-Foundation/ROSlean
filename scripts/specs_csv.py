#!/usr/bin/env python3
"""Writes specs.csv from the primary specs in SRC/LEAN/SPEC/SPECS_FOR_HUMANS.

    python3 scripts/specs_csv.py          # rewrite specs.csv
    python3 scripts/specs_csv.py --check  # fail if specs.csv is out of date
    python3 scripts/specs_csv.py --further FILE  # write the further specs to FILE

The further specs (SRC/LEAN/SPEC/FURTHER_SPECS, comments that start with
`/-- FURTHER SPEC:`) are proved but are not in specs.csv. `--further` writes
them as a table of the same form, so that scripts/check_axioms.py can check
their proofs too; specs.csv itself is left alone.

Every primary spec is a Lean definition preceded by a comment that starts with
`/-- PRIMARY SPEC:`. The table has a header row and four columns, in the format
VeriLib reads for the certificate's "What's verified" section:

    A  the category (the folder: Security, Privacy, Stability, Correctness)
    B  the topic (the file name, in plain English)
    C  the description of the spec (the text of the comment)
    D  the full Lean name of the spec's proof: spec `X.Spec.name` is proved by
       the theorem `X.Proved.name` in PROOF/ROSlean/Verified

A category and a topic each get a row of their own, above the specs they hold.
A category without specs gets its row only.
Files are listed in the order in which SRC/LEAN/SPEC/ROSleanSpec.lean imports
them, and specs in the order in which they stand in their file.
"""
import csv
import io
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SPEC = ROOT / 'SRC' / 'LEAN' / 'SPEC'
CATEGORIES = ['Security', 'Privacy', 'Stability', 'Correctness']
PRIMARY = re.compile(r'/--\s*PRIMARY SPEC:(.*?)-/\s*def\s+(\S+)', re.S)
FURTHER = re.compile(r'/--\s*FURTHER SPEC:(.*?)-/\s*def\s+(\S+)', re.S)
NAMESPACE = re.compile(r'^(namespace|end)\b[ \t]*(\S*)', re.M)
HEADER = ['Folder', 'Topic', 'Specification description', 'Lean name']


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


def english(file_name):
    """`CollisionMonitorBadInput` -> `Collision monitor bad input`."""
    words = re.findall(r'[A-Z][a-z0-9]*', file_name)
    return ' '.join(words).capitalize()


def rows(folder='SPECS_FOR_HUMANS', marker=PRIMARY):
    imported = re.findall(rf'^import SPEC\.{folder}\.(\w+)\.(\w+)$',
                          (SPEC / 'ROSleanSpec.lean').read_text(), re.M)
    on_disk = {(p.parent.name, p.stem) for p in (SPEC / folder).glob('*/*.lean')}
    if on_disk != set(imported):
        sys.exit(f'ROSleanSpec.lean and {folder} disagree: {sorted(on_disk ^ set(imported))}')
    proofs = '\n'.join(p.read_text() for p in (SPEC.parent / 'PROOF').rglob('*.lean'))
    out = [HEADER]
    for cat in CATEGORIES:
        out.append([cat, '', '', ''])
        files = [f for c, f in imported if c == cat]
        for f in files:
            out.append(['', english(f), '', ''])
            text = (SPEC / folder / cat / f'{f}.lean').read_text()
            for m in marker.finditer(text):
                proof = proof_name(text, m.start(), m.group(2))
                if not re.search(rf'^theorem {re.escape(proof)}\b', proofs, re.M):
                    sys.exit(f'no theorem {proof} under SRC/LEAN/PROOF')
                out.append(['', '', ' '.join(m.group(1).split()), proof])
    return out


def main():
    if '--further' in sys.argv:
        with open(sys.argv[sys.argv.index('--further') + 1], 'w', newline='') as f:
            csv.writer(f, lineterminator='\n').writerows(rows('FURTHER_SPECS', FURTHER))
        return
    buf = io.StringIO()
    csv.writer(buf, lineterminator='\n').writerows(rows())
    target = ROOT / 'specs.csv'
    if '--check' in sys.argv:
        if not target.exists() or target.read_text() != buf.getvalue():
            sys.exit('specs.csv is out of date: run python3 scripts/specs_csv.py')
        return
    target.write_text(buf.getvalue())


if __name__ == '__main__':
    main()
