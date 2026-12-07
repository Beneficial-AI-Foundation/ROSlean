#!/usr/bin/env python3
"""Fail if veriapps-build.toml has drifted from the Lake project it describes.

    python3 scripts/check_veriapps.py            # offline: versions, toolchain, modules, revs
    python3 scripts/check_veriapps.py --hashes   # also download each archive and check its sha256

veriapps-build.toml repeats facts that live elsewhere, and nothing else keeps them equal:

    [app] version          the version in SRC/LEAN/lakefile.toml
    [app] lean_toolchain   SRC/LEAN/lean-toolchain
    [lean] src_dir         a folder with a lakefile.toml
    [lean] modules         each is a file under src_dir (in a package required by path, or its own)
    [[source]]             one per git package of SRC/LEAN/lake-manifest.json, at the manifest's rev;
                           `file` names that rev, and `sha256` is the hash of GitHub's archive of
                           the commit (<repository>/archive/<rev>.tar.gz)

A Mathlib update changes the manifest and the toolchain; a release changes the version. Either one
leaves this file behind unless it is edited too. The release workflow runs this check with --hashes
on every tag, and without it on a pull request that touches one of the files compared here.
"""
import hashlib, json, pathlib, sys, tomllib, urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
errors = []


def err(msg):
    errors.append(msg)


build = tomllib.loads((ROOT / 'veriapps-build.toml').read_text(encoding='utf-8'))
src = ROOT / build['lean']['src_dir']
if not (src / 'lakefile.toml').is_file():
    sys.exit(f'[lean] src_dir = "{build["lean"]["src_dir"]}": no lakefile.toml there')
lakefile = tomllib.loads((src / 'lakefile.toml').read_text(encoding='utf-8'))
manifest = json.loads((src / 'lake-manifest.json').read_text(encoding='utf-8'))

# Version and toolchain.
if build['app']['version'] != lakefile['version']:
    err(f'[app] version is {build["app"]["version"]}, {src.name}/lakefile.toml has {lakefile["version"]}')
toolchain = (src / 'lean-toolchain').read_text(encoding='utf-8').strip()
if build['app']['lean_toolchain'] != toolchain:
    err(f'[app] lean_toolchain is {build["app"]["lean_toolchain"]}, lean-toolchain has {toolchain}')

# Modules: A.B is A/B.lean in the project, or in a package it requires by path.
roots = [src] + [src / p['dir'] for p in manifest['packages'] if p['type'] == 'path']
for module in build['lean']['modules']:
    rel = pathlib.Path(*module.split('.')).with_suffix('.lean')
    if not any((r / rel).is_file() for r in roots):
        err(f'[lean] modules: no file {rel} for module {module}')

# Sources: the git packages of the manifest, at its revs.
packages = {p['name']: p for p in manifest['packages'] if p['type'] == 'git'}
sources = {s['name']: s for s in build.get('source', [])}
for name in sorted(packages.keys() - sources.keys()):
    err(f'no [[source]] for the package {name} (rev {packages[name]["rev"]})')
for name in sorted(sources.keys() - packages.keys()):
    err(f'[[source]] {name} is not a git package of lake-manifest.json')
for name in sorted(packages.keys() & sources.keys()):
    pkg, s = packages[name], sources[name]
    rev = pkg['rev']
    url = pkg['url'].removesuffix('.git')
    if s['version'] != rev:
        err(f'[[source]] {name}: version {s["version"]}, the manifest has rev {rev}')
    if not s['file'].endswith(f'-{rev}.tar.gz'):
        err(f'[[source]] {name}: file {s["file"]} does not end in -{rev}.tar.gz')
    elif '--hashes' in sys.argv[1:]:
        with urllib.request.urlopen(f'{url}/archive/{rev}.tar.gz') as r:
            digest = hashlib.sha256(r.read()).hexdigest()
        if digest != s['sha256']:
            err(f'[[source]] {name}: sha256 {s["sha256"]}, the archive of {rev} has {digest}')

if errors:
    sys.exit('veriapps-build.toml has drifted:\n' + '\n'.join('  ' + e for e in errors))
print(f'veriapps-build.toml ok: version {lakefile["version"]}, {toolchain}, '
      f'{len(build["lean"]["modules"])} modules, {len(packages)} sources'
      + (' with hashes' if '--hashes' in sys.argv[1:] else ''))
