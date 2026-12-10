#!/usr/bin/env python3
"""Re-point `[`name`](path/File.lean#L123)` links in the Markdown docs at the
line where `name` is declared now. Usage: python3 .dev/fix_line_anchors.py [--check]"""
import os, re, sys
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
check = '--check' in sys.argv
pat = re.compile(r'\[`([^`\]]+)`\]\(([^)#\s]+\.lean)#L(\d+)\)')
cache = {}
def decl_line(path, name):
    if path not in cache:
        cache[path] = open(path, encoding='utf-8').read().split('\n') if os.path.exists(path) else None
    lines = cache[path]
    if lines is None: return None
    short = name.split('.')[-1]
    cands = [name, short] if short != name else [name]
    for nm in cands:
        rx = re.compile(r'^\s*(?:@\[[^\]]*\]\s*)?(?:private\s+|protected\s+|noncomputable\s+)*'
                        r'(?:theorem|def|lemma|structure|inductive|abbrev|instance)\s+(?:\w+\.)*' + re.escape(nm) + r'(?![\w\'.])')
        hits = [i + 1 for i, l in enumerate(lines) if rx.match(l)]
        if hits: return hits
    return []
changed = stale = 0
for d, _, fs in os.walk(root):
    if any(x in d for x in ('.lake', '.git', 'node_modules', '/.dev')): continue
    for f in fs:
        if not f.endswith('.md'): continue
        p = os.path.join(d, f)
        s = open(p, encoding='utf-8').read()
        def rep(m):
            global changed, stale
            name, rel, ln = m.group(1), m.group(2), int(m.group(3))
            target = os.path.normpath(os.path.join(d, rel))
            hits = decl_line(target, name)
            if not hits: 
                if hits is not None and '.' not in name[:0]:
                    stale += 1; print(f'UNRESOLVED {os.path.relpath(p, root)}: {name} in {rel}')
                return m.group(0)
            if ln in hits: return m.group(0)
            new = min(hits, key=lambda h: abs(h - ln))
            changed += 1
            return f'[`{name}`]({rel}#L{new})'
        t = pat.sub(rep, s)
        if t != s and not check: open(p, 'w', encoding='utf-8').write(t)
print(f'{changed} anchors {"would be " if check else ""}updated, {stale} unresolved')
