"""A mérések táblázata. Bemenet: a mérőprogram és a Lua kimenete (változat, próbaprogram, másodperc, eredmény)."""
import sys, collections
best, order, results = {}, [], collections.defaultdict(set)
for line in sys.stdin:
    p = line.rstrip('\n').split('\t')
    if len(p) < 4: continue
    variant, kernel, ms = p[0], p[1], float(p[2]) * 1000
    best[variant, kernel] = min(ms, best.get((variant, kernel), 1e18))
    if variant not in order: order.append(variant)
    results[kernel].add(f'{float(p[3]):.6f}')
kernels = ['fib', 'loop', 'sieve', 'particles', 'words']
def table(title, cell):
    print('\n' + title + '\n' + ' ' * 18 + ''.join(f'{k:>11}' for k in kernels))
    for v in order:
        print(f'{v:18}' + ''.join(f'{cell(v, k) if (v, k) in best else "-":>11}' for k in kernels))
table('Futási idő, ms (a legjobb futás)', lambda v, k: f'{best[v, k]:.1f}')
if any(v == 'lua' for v in order):
    table('Sebesség a Luához képest (nagyobb = gyorsabb)', lambda v, k: f'{best["lua", k] / best[v, k]:.2f}')
print('\nMinden változat azonos eredményt adott:', 'igen' if all(len(r) == 1 for r in results.values()) else 'NEM')
