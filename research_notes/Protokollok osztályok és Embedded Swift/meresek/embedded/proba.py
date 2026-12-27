"""Nyelvi elemenként egy kis program fordítása Embedded módban a nyilvános Compiler Explorer szolgáltatással.
Figyelem: a probes.py programjait elküldi a godbolt.org címre. Használat: python3 proba.py [fordító ...]"""
import json, sys, time, urllib.request, concurrent.futures as cf
from probes import P
ARGS = '-swift-version 5 -enable-experimental-feature Embedded -wmo -parse-as-library -O'
PRE = '#if !hasFeature(Embedded)\n#error("nem Embedded mód")\n#endif\n'
def compile(src, compiler):
    body = {"source": src, "options": {"userArguments": ARGS, "compilerOptions": {"skipAsm": True}}, "allowStoreCodeDebug": False}
    r = urllib.request.Request(f'https://godbolt.org/api/compiler/{compiler}/compile', data=json.dumps(body).encode(),
                               headers={'Content-Type': 'application/json', 'Accept': 'application/json', 'User-Agent': 'generic-compile-check'})
    return json.load(urllib.request.urlopen(r, timeout=90))
def one(job):
    key, comp = job
    for _ in range(4):
        try: d = compile(PRE + P[key], comp); break
        except Exception as e: d = {'code': f'hiba: {e}'}; time.sleep(4)
    time.sleep(0.4)
    err = [x['text'].split('error:', 1)[1].strip() for x in d.get('stderr', []) if 'error:' in x['text']]
    return key, comp, d.get('code'), err[0][:120] if err else ''
comps = sys.argv[1:] or ['swift633', 'swift644', 'swiftdevsnapshot']
with cf.ThreadPoolExecutor(2) as ex: res = list(ex.map(one, [(k, c) for k in P for c in comps]))
print(f"{'elem':36}" + ''.join(f'{c:>18}' for c in comps))
for k in P:
    row = [r for r in res if r[0] == k]
    print(f'{k:36}' + ''.join(f"{'igen' if r[2] == 0 else 'NEM':>18}" for r in row) + '  ' + next((r[3] for r in row if r[3]), ''))
