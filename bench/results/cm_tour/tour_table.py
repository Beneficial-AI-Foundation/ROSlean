import glob, re, sys, statistics as st
d = sys.argv[1]
rows = {}
for f in sorted(glob.glob(d + '/*.txt')):
    m = re.match(r'.*/(\w+)_(\d+)\.txt', f)
    t = open(f).read()
    def g(p, default=None):
        x = re.search(p, t)
        return float(x.group(1)) if x else default
    r = dict(n=int(m.group(2)), exit=g(r'^exit (\d+)', -1) if False else (re.search(r'^exit (\d+)', t, re.M) or [None, '?'])[1],
             obs=g(r'observed (\d+) s'), dist=g(r'distance driven \(ground truth\): ([\d.]+)'),
             reached=len(re.findall(r'tour: reached', t)), failed=len(re.findall(r'did not reach', t)),
             hold=g(r'zero or nothing: ([\d.]+) s'), last30=g(r'last 30 s the robot moved ([\d.]+)'),
             clear=g(r'occupied cell of the map: ([\d.]+) m'), inside=g(r'occupied cell: (\d+)'),
             lidar=g(r'smallest lidar reading of the run: ([\d.]+)'), pushed=g(r'quarter of it: (\d+)'),
             load=g(r'started .*load \{ ([\d.]+)'))
    rows.setdefault(m.group(1), []).append(r)
for v, rs in rows.items():
    rs.sort(key=lambda r: r['n'])
    print(f'\n{v}: {len(rs)} runs')
    print(' run exit obs reached failed  dist  hold last30 clear inside lidar pushed load')
    for r in rs:
        print(f"{r['n']:4} {r['exit']:>4} {r['obs']} {r['reached']:7} {r['failed']:6} {r['dist']} {r['hold']} {r['last30']} {r['clear']} {r['inside']} {r['lidar']} {r['pushed']} {r['load']}")
    ok = [r for r in rs if r['dist'] is not None]
    for k in ('reached', 'dist', 'hold', 'clear'):
        xs = sorted(r[k] for r in ok)
        print(f"  {k}: min {xs[0]} median {st.median(xs)} max {xs[-1]} mean {st.mean(xs):.2f}")
    print(f"  stood at end (last30 < 0.5 m): {sum(r['last30'] < 0.5 for r in ok)} of {len(ok)}")
