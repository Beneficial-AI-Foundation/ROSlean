#!/usr/bin/env python3
"""Remove a SUPPORTING spec that the spec graph reports as unused:
its `def` (with docstring) under SPEC/OtherSpecs/Supporting and its wrapper theorem
under PROOF/ROSlean/Verified/OtherSpecs/Supporting. The library theorem stays.

Usage (from SRC/LEAN): python3 ../../.dev/remove_secondary.py NAME [NAME...]
"""
import re, sys, glob
for name in sys.argv[1:]:
    done = [False, False]
    for p in glob.glob('SPEC/OtherSpecs/Supporting/**/*.lean', recursive=True):
        s = open(p).read()
        m = re.search(r'\ndef ' + re.escape(name) + r' : Prop :=', s)
        if not m:
            continue
        a = s.rfind('\n/-- SUPPORTING SPEC', 0, m.start() + 1)
        # end: next blank line followed by a docstring, `end`, or section comment
        e = re.search(r'\n\n(?=/--|end |/-!|namespace )', s[m.end():])
        b = m.end() + e.start() + 1
        s = s[:a + 1] + s[b + 1:]
        open(p, 'w').write(s); done[0] = True
    for p in glob.glob('PROOF/ROSlean/Verified/OtherSpecs/Supporting/**/*.lean', recursive=True):
        s = open(p).read()
        m = re.search(r'theorem \S*\.Proved\.' + re.escape(name) + r' :\n.*?\n\n', s, re.S)
        if not m:
            m = re.search(r'theorem \S*\.Proved\.' + re.escape(name) + r' :\n.*\Z', s, re.S)
        if m and '.Spec.' + name + ' :=' in m.group(0):
            s = s[:m.start()] + s[m.end():]
            open(p, 'w').write(s.rstrip('\n') + '\n'); done[1] = True
    print(name, 'def removed' if done[0] else 'DEF NOT FOUND', '/', 'wrapper removed' if done[1] else 'WRAPPER NOT FOUND')
