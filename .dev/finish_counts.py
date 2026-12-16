"""Update the counts of parts in the docs from dependencies.json, regenerate
the dependency graph body and fix line anchors. Run from the repo root:
python3 .dev/finish_counts.py OLD_PARTS"""
import json,re,subprocess,sys,tempfile,os
old=sys.argv[1]
d=json.load(open('SRC/LEAN/SPEC/dependencies.json'))
prim=[v for v in d.values() if v['class']=='PRIMARY']
parts=sum(len(v['wraps']) for v in prim); sec=sum(1 for v in d.values() if v['class']=='SECONDARY')
print(len(prim),'primary',sum(1 for v in prim if v['promoted']),'promoted',parts,'parts',sec,'secondary')
def sub(p,pat,new):
    s=open(p).read(); s2,k=re.subn(pat,new,s); assert k==1,(p,pat,k); open(p,'w').write(s2)
sub('PROVED.md',rf'  {old} theorems\.',f'  {parts} theorems.')
sub('SRC/LEAN/README.md',rf'cover {old} theorems\.',f'cover {parts} theorems.')
sub('SRC/LEAN/SPEC/DEPENDENCY_GRAPH.md',rf'{old} in all',f'{parts} in all')
body=os.path.join(tempfile.mkdtemp(),'body.md')
subprocess.check_call(['python3','.dev/gen_dependency_graph.py','.','SRC/LEAN/SPEC/dependencies.json',body,'SRC/LEAN/SPEC/DEPENDENCY_GRAPH.dot'])
p='SRC/LEAN/SPEC/DEPENDENCY_GRAPH.md'
s=open(p).read(); k="## Primary specs and the specs they rest on"
b=open(body).read(); assert b.startswith(k)
open(p,'w').write(s[:s.index(k)]+b)
subprocess.check_call(['python3','.dev/fix_line_anchors.py'])
