"""A bench.swift lefordítása WebAssemblyre a Swift 6.4.4-gyel, a godbolt.org szolgáltatáson (a forrást elküldi oda).
Erre az `any P` mérése miatt van szükség: a 6.3 Embedded módja még nem tudja. Kimenet: bench644.s"""
import json, os, re, urllib.request
here = os.path.dirname(os.path.abspath(__file__))
read = lambda p: open(os.path.join(here, p)).read()
src = (read('../vm/shapes.swift').replace('import Darwin\n', '') + read('bench.swift')).replace('\\t', '_')
args = ('-target wasm32-unknown-none-wasm -swift-version 5 -enable-experimental-feature Embedded -enable-experimental-feature Extern '
        '-Xfrontend -disable-stack-protector -wmo -parse-as-library -O')
filters = dict.fromkeys(('binary', 'commentOnly', 'demangle', 'directives', 'labels', 'libraryCode', 'trim', 'intel', 'execute'), False)
body = {"source": src, "options": {"userArguments": args, "filters": filters}, "allowStoreCodeDebug": False}
req = urllib.request.Request('https://godbolt.org/api/compiler/swift644/compile', data=json.dumps(body).encode(),
                             headers={'Content-Type': 'application/json', 'Accept': 'application/json', 'User-Agent': 'generic-compile-check'})
d = json.load(urllib.request.urlopen(req, timeout=60))
if d['code'] != 0: raise SystemExit('\n'.join(x['text'] for x in d['stderr']))
# A helyi, régebbi assembler nem fogad el idézőjeles és $ jellel kezdődő neveket, ezért átnevezzük őket.
s, names = '\n'.join(x['text'] for x in d['asm']) + '\n', {}
s = re.sub(r'"(\.L[^"\n]*)"', lambda m: names.setdefault(m.group(1), f'.LSTRL_{len(names)}'), s)
for k, v in names.items(): s = re.sub(r'(?<![\w"])' + re.escape(k) + r'(?=[:,\s@])', v, s)
s = re.sub(r'\$(e|s)(?=[0-9A-Za-z_])', r'SWM_\1', s)
open('bench644.s', 'w').write('\n'.join(l for l in s.split('\n') if '.no_dead_strip' not in l))
