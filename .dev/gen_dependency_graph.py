import json,sys,re,pathlib,csv
root=pathlib.Path(sys.argv[1]); dep=json.load(open(sys.argv[2])); outmd=sys.argv[3]; outdot=sys.argv[4]
SPEC=root/'SRC/LEAN/SPEC'
imported=re.findall(r'^import SPEC\.SPECS_FOR_HUMANS\.(\w+)\.(\w+)$',(SPEC/'ROSleanSpec.lean').read_text(),re.M)
prim={k:v for k,v in dep.items() if v['class']=='PRIMARY'}
def last(k): return k.split('.')[-1]
def disp(k): return last(k) if k in prim else k
def md(k): return f"**`{last(k)}`**" if k in prim else f"`{k}`"
def uses_md(v):
    us=v['uses']
    if not us: return "*(no other spec)*"
    b=sorted([u for u in us if u in prim], key=last); o=sorted([u for u in us if u not in prim])
    return ", ".join(md(u) for u in b+o)
bymod={}
for k,v in prim.items(): bymod.setdefault(v['module'],[]).append(k)
lines=["## Primary specs and the specs they rest on",""]
dot=["digraph specs {","  rankdir=LR; node [shape=box, fontsize=10];"]
order=[]
for cat,f in imported:
    mod=f"SPEC.SPECS_FOR_HUMANS.{cat}.{f}"
    text=(SPEC/'SPECS_FOR_HUMANS'/cat/f'{f}.lean').read_text() if (SPEC/'SPECS_FOR_HUMANS'/cat/f'{f}.lean').exists() else ''
    names=re.findall(r'/--\s*PRIMARY SPEC:.*?-/\s*def\s+(\S+)',text,re.S)
    ks=sorted(bymod.get(mod,[]), key=lambda k: names.index(last(k)) if last(k) in names else 999)
    if not ks: continue
    lines+= [f"### {cat} / {f}",""]
    for k in ks:
        v=prim[k]; order.append(k)
        w=[x.replace('ROSlean.','',1) for x in v['wraps']]
        parts = f" (parts: {', '.join('`'+x+'`' for x in w)})" if len(w)>1 else (f" (`{w[0]}`)" if w else "")
        lines.append(f"* **`{last(k)}`**{' ⬆' if v['promoted'] else ''}{parts}")
        lines.append(f"  → {uses_md(v)}")
    lines.append("")
lines+=["## Secondary specs and what they rest on",""]
for k in sorted(k for k in dep if k not in prim):
    lines.append(f"* `{k}` → {uses_md(dep[k])}")
for k in order:
    v=prim[k]
    dot.append(f'  "{last(k)}" [style=filled, fillcolor={"lightblue" if v["promoted"] else "lightyellow"}];')
    for u in sorted(v['uses'], key=disp): dot.append(f'  "{last(k)}" -> "{disp(u)}";')
for k in sorted(k for k in dep if k not in prim):
    for u in sorted(dep[k]['uses'], key=disp): dot.append(f'  "{k}" -> "{disp(u)}";')
dot.append("}")
open(outmd,'w').write("\n".join(lines)+"\n"); open(outdot,'w').write("\n".join(dot)+"\n")
