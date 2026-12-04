#!/usr/bin/env python3
"""Writes specs.csv from the primary specs in SRC/LEAN/SPEC/SPECS_FOR_HUMANS.

    python3 scripts/specs_csv.py          # rewrite specs.csv
    python3 scripts/specs_csv.py --check  # fail if specs.csv is out of date

Every primary spec is a Lean definition preceded by a comment that starts with
`/-- PRIMARY SPEC:`. The table has four columns:

    A  the category (the folder: Security, Privacy, Stability, Correctness)
    B  the topic (the file name, in plain English)
    C  the description of the spec (the text of the comment)
    D  the Lean name of the spec

A category and a topic each get a row of their own, above the specs they hold.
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


def english(file_name):
    """`CollisionMonitorBadInput` -> `Collision monitor bad input`."""
    words = re.findall(r'[A-Z][a-z0-9]*', file_name)
    return ' '.join(words).capitalize()


def rows():
    imported = re.findall(r'^import SPEC\.SPECS_FOR_HUMANS\.(\w+)\.(\w+)$',
                          (SPEC / 'ROSleanSpec.lean').read_text(), re.M)
    on_disk = {(p.parent.name, p.stem) for p in (SPEC / 'SPECS_FOR_HUMANS').glob('*/*.lean')}
    if on_disk != set(imported):
        sys.exit(f'ROSleanSpec.lean and SPECS_FOR_HUMANS disagree: {sorted(on_disk ^ set(imported))}')
    out = []
    for cat in CATEGORIES:
        out.append([cat, '', '', ''])
        files = [f for c, f in imported if c == cat]
        if not files:
            out.append(['', '', '(no specs in this category)', ''])
        for f in files:
            out.append(['', english(f), '', ''])
            text = (SPEC / 'SPECS_FOR_HUMANS' / cat / f'{f}.lean').read_text()
            for doc, name in PRIMARY.findall(text):
                out.append(['', '', ' '.join(doc.split()), name])
    return out


def main():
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
