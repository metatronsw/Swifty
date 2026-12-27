"""Kötések (thunkok) generálása egy modul szimbólumgráfjából, majd ellenőrzés a valódi swiftc-vel.
Használat: gen_thunks.py <symbols.json> <kimeneti mappa>"""
import json, re, sys, os, collections

g = json.load(open(sys.argv[1])); out = sys.argv[2]
os.makedirs(out, exist_ok=True)
syms = g['symbols']
MEMBER = {'swift.method', 'swift.type.method', 'swift.init', 'swift.property', 'swift.type.property',
          'swift.func', 'swift.var', 'swift.subscript', 'swift.func.op', 'swift.enum.case'}
protocols = {tuple(s['pathComponents']) for s in syms if s['kind']['identifier'] == 'swift.protocol'}
generic = {tuple(s['pathComponents']) for s in syms
           if s['kind']['identifier'] in ('swift.struct', 'swift.enum', 'swift.class', 'swift.typealias')
           and s.get('swiftGenerics', {}).get('parameters')}

def text(fr): return ''.join(f['spelling'] for f in fr)

def stale(s):
    """Elavult, átnevezett vagy macOS-en nem elérhető tag: nem számít bele az alapsokaságba."""
    for a in s.get('availability', []):
        if a.get('isUnconditionallyUnavailable') or a.get('isUnconditionallyDeprecated'): return True
        if a.get('domain') in ('macOS', 'swift', None) and ('deprecated' in a or 'obsoleted' in a): return True
    return False

class Skip(Exception): pass

def clean(t, owner):
    t = t.split(' = ')[0].strip()
    t = re.sub(r'@\w+(\([^)]*\))?\s*', '', t)
    if 'inout ' in t: raise Skip('inout')
    if '->' in t: raise Skip('closure')
    if t.endswith('...'): raise Skip('változó számú argumentum')
    if re.search(r'Unsafe|OpaquePointer|Unmanaged|CVarArg|CVaList|va_list', t): raise Skip('mutató')
    if re.search(r'\b(some|any)\b', t): raise Skip('some / any')
    t = t.replace('!', '?')
    t = re.sub(r'\bSelf\b', owner or 'Self', t)
    return t

def split_params(decl, keyword):
    """A paraméterlista a deklaráció szövegéből (az init és a subscript esetében a szimbólumgráf nem adja meg külön)."""
    m = re.search(r'\b' + keyword + r'[?!]?(<)?', decl)
    if not m or m.group(1): raise Skip('generikus')
    i = decl.index('(', m.end() - 1); depth = 0; start = i + 1; parts = []; j = i
    while j < len(decl):
        ch = decl[j]
        if ch in '([<': depth += 1
        elif ch in ')]' or (ch == '>' and decl[j - 1] != '-'):
            depth -= 1
            if depth == 0:
                if decl[start:j].strip(): parts.append(decl[start:j])
                break
        elif ch == ',' and depth == 1: parts.append(decl[start:j]); start = j + 1
        j += 1
    return [p.split(':', 1)[1].strip() for p in parts], decl[j + 1:]

def thunk(s, n):
    k = s['kind']['identifier']; path = s['pathComponents']; title = path[-1]
    decl = text(s.get('declarationFragments', []))
    owner = '.'.join(path[:-1])
    gen = s.get('swiftGenerics', {})
    if gen.get('parameters'): raise Skip('generikus')
    if gen.get('constraints'): raise Skip('generikus')
    for d in range(1, len(path)):
        if tuple(path[:d]) in generic: raise Skip('generikus típus')
        if tuple(path[:d]) in protocols: raise Skip('protokollkövetelmény')
    if re.search(r'\basync\b', decl): raise Skip('async')
    if re.search(r'\b(some|any)\b', decl): raise Skip('some / any')
    tr = 'try ' if re.search(r'\b(re)?throws\b', decl) else ''
    static = bool(re.search(r'\b(static|class)\s+(func|var|let|subscript)\b', decl))
    mutating = bool(re.search(r'\bmutating\b', decl))
    sig = s.get('functionSignature', {})
    params = []
    if k in ('swift.method', 'swift.type.method', 'swift.init', 'swift.func', 'swift.func.op', 'swift.subscript'):
        for p in sig.get('parameters', []):
            t = text(p['declarationFragments'])
            params.append(clean(t.split(': ', 1)[1] if ': ' in t else t, owner))
        ret = clean(text(sig.get('returns', [])) or '()', owner)
    if k in ('swift.init', 'swift.subscript') and not params:
        ts, rest = split_params(decl, 'init' if k == 'swift.init' else 'subscript')
        params = [clean(t, owner) for t in ts]
        if k == 'swift.subscript': ret = clean(re.sub(r'\s*\{.*$', '', rest.split('->', 1)[1]), owner)
    if k == 'swift.init':
        ret = owner + ('?' if re.search(r'\binit[?!]', decl) else '')
    if k in ('swift.property', 'swift.type.property', 'swift.var'):
        m = re.search(r'\b(?:var|let)\s+[^:]+:\s*(.+?)(\s*\{.*)?$', decl, re.S)
        if not m: raise Skip('nem értelmezhető')
        ret = clean(m.group(1), owner)
    base = 0
    def args(start):
        return [f'f.a({start + i}, ({t}).self)' for i, t in enumerate(params)]
    if k == 'swift.enum.case':
        name = title.split('(')[0]
        if '(' in title: raise Skip('enum eset hozzárendelt értékkel')
        return f'func t{n}(_ f: F) throws {{ let r: {owner} = {owner}.{name}; f.r(r) }}'
    if k in ('swift.property', 'swift.type.property', 'swift.var'):
        recv = title if k == 'swift.var' else (f'{owner}.{title}' if static or k == 'swift.type.property' else f'f.a(0, {owner}.self).{title}')
        return f'func t{n}(_ f: F) throws {{ let r: {ret} = {tr}{recv}; f.r(r) }}'
    if k == 'swift.func.op':
        op = title.split('(')[0]
        if op in ('...', '..<', '~='): raise Skip('tartományoperátor')
        a = args(0)
        if op.endswith('=') and op not in ('==', '!=', '<=', '>=', '===', '!=='): raise Skip('inout')
        if len(a) == 2: return f'func t{n}(_ f: F) throws {{ let r: {ret} = {a[0]} {op} {a[1]}; f.r(r) }}'
        if len(a) == 1: return f'func t{n}(_ f: F) throws {{ let r: {ret} = {op}{a[0]}; f.r(r) }}'
        raise Skip('operátor')
    labels = re.search(r'\((.*)\)$', title)
    labels = [l for l in labels.group(1).split(':') if l != ''] if labels else []
    if len(labels) != len(params): raise Skip('nem értelmezhető')
    inst = not static and k in ('swift.method', 'swift.subscript')
    a = args(1 if inst else 0)
    call = ', '.join((v if l == '_' else f'{l}: {v}') for l, v in zip(labels, a))
    name = title.split('(')[0]
    if k == 'swift.init': expr = f'{owner}({call})'
    elif k == 'swift.func': expr = f'{name}({call})'
    elif k == 'swift.subscript':
        expr = f'{owner}[{call}]' if static else f'f.a(0, {owner}.self)[{call}]'
    elif static or k == 'swift.type.method': expr = f'{owner}.{name}({call})'
    elif mutating:
        return f'func t{n}(_ f: F) throws {{ var s = f.a(0, {owner}.self); let r: {ret} = {tr}s.{name}({call}); f.w(0, s); f.r(r) }}'
    else: expr = f'f.a(0, {owner}.self).{name}({call})'
    return f'func t{n}(_ f: F) throws {{ let r: {ret} = {tr}{expr}; f.r(r) }}'

RUNTIME = '''import Foundation
public final class NativeBox<T> { public var v: T; init(_ v: T) { self.v = v } }
/// A VM hívási ablaka: 8 bájtos rekeszek; az egyszerű értékek helyben, a többi dobozolva.
public struct F {
    let p: UnsafeMutableRawPointer
    @inline(never) func a<T>(_ i: Int, _ t: T.Type) -> T {
        if _isPOD(T.self) && MemoryLayout<T>.size <= 8 { return p.load(fromByteOffset: i &* 8, as: T.self) }
        return Unmanaged<NativeBox<T>>.fromOpaque(p.load(fromByteOffset: i &* 8, as: UnsafeRawPointer.self)).takeUnretainedValue().v
    }
    @inline(never) func w<T>(_ i: Int, _ v: T) {
        if _isPOD(T.self) && MemoryLayout<T>.size <= 8 { p.storeBytes(of: v, toByteOffset: i &* 8, as: T.self) }
        else { p.storeBytes(of: UnsafeRawPointer(Unmanaged.passRetained(NativeBox(v)).toOpaque()), toByteOffset: i &* 8, as: UnsafeRawPointer.self) }
    }
    @inline(__always) func r<T>(_ v: T) { w(0, v) }
}
'''
open(f'{out}/Runtime.swift', 'w').write(RUNTIME)
total = 0; skipped = collections.Counter(); made = []; synth = 0
for s in syms:
    if s['kind']['identifier'] not in MEMBER or stale(s): continue
    if '::SYNTHESIZED::' in s['identifier']['precise']: synth += 1; continue   # protokollból örökölt másolatok
    total += 1
    try: made.append((s, thunk(s, len(made))))
    except Skip as e: skipped[str(e)] += 1
CH = 700
for c in range(0, len(made), CH):
    with open(f'{out}/T{c // CH:02d}.swift', 'w') as fh:
        fh.write('import Foundation\n')
        for _, t in made[c:c + CH]: fh.write(t + '\n')
json.dump({'total': total, 'made': [(s['kind']['identifier'], s['pathComponents'], s['identifier']['precise']) for s, _ in made],
           'chunk': CH, 'skipped': skipped}, open(f'{out}/meta.json', 'w'))
print('protokollból örökölt másolatok, nem számolom:', synth)
print('nyilvános, nem elavult tag:', total, '| generált kötés:', len(made), f'({100 * len(made) / total:.1f} %)')
for k, v in skipped.most_common(): print(f'  kihagyva, {k}: {v}')
