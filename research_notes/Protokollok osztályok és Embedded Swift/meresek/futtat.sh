#!/bin/zsh
# A kiegészítő tanulmány méréseinek megismétlése. A fordított fájlok ideiglenes mappába kerülnek.
#   ./futtat.sh            osztály-, protokoll- és enum-hívás, objektumfoglalás; mintakódok (kb. 1 perc)
#   ./futtat.sh wasm       ugyanez Embedded Swiftből WebAssemblyre fordítva (kb. 20 mp); kell hozzá egy swift.org-os
#                          eszközlánc Embedded könyvtárral és wasmkit paranccsal: SWIFT_BIN=/…/usr/bin ./futtat.sh wasm
#   ./futtat.sh wasm644    ugyanez a Swift 6.4.4-gyel, `any` hívással együtt; a fordítást a godbolt.org végzi
#   ./futtat.sh embedded   nyelvi elemek próbája a godbolt.org fordítóival (kb. 4 perc, hálózat kell hozzá)
set -e
here=${0:a:h}; tmp=$(mktemp -d); cd "$tmp"
case ${1:-gyors} in
gyors)
  clang -O2 -c "$here/vm/objvm.c" -o objvm.o
  swiftc -O -wmo -import-objc-header "$here/vm/objvm.h" "$here/vm/main.swift" "$here/vm/shapes.swift" objvm.o -o obj &
  for m in protokoll osztaly generikus csapda szabalyok; do swiftc -O "$here/mintak/$m.swift" -o $m 2> /dev/null & done
  wait
  echo "Idő egy hívásra, illetve egy fa-csomópontra (változat, próba, ns, eredmény)"
  ./obj
  if command -v lua > /dev/null; then lua "$here/vm/objects.lua"; fi
  for m in protokoll osztaly generikus csapda szabalyok; do echo "\nmintak/$m.swift kimenete"; ./$m; done
  ;;
wasm)
  B=${SWIFT_BIN:-$HOME/X-Code/RunTime/Swift/6.3/usr/bin}
  $B/clang --target=wasm32 -O2 -ffreestanding -fno-builtin -mbulk-memory -c "$here/wasm/rt.c" -o rt.o
  $B/swiftc -module-cache-path ./mc -target wasm32-unknown-none-wasm -swift-version 5 -enable-experimental-feature Embedded \
    -enable-experimental-feature Extern -Xfrontend -disable-stack-protector ${=SWIFT_FLAGS--D NINCS_ANY} -wmo -parse-as-library -O \
    -c "$here/vm/shapes.swift" "$here/wasm/bench.swift" -o bench.o
  $B/wasm-ld rt.o bench.o -o bench.wasm --no-entry --export=_start --stack-first -z stack-size=1048576 --gc-sections --strip-all
  ls -l bench.wasm; $B/wasmkit --version
  echo "Oszlopok: változat, próba, idő (fib–particles: ms × 100, a többi: ns × 100), eredmény"
  $B/wasmkit run bench.wasm
  ;;
wasm644)
  B=${SWIFT_BIN:-$HOME/X-Code/RunTime/Swift/6.3/usr/bin}
  python3 "$here/wasm/ujabb_fordito.py"
  $B/clang --target=wasm32 -O2 -ffreestanding -fno-builtin -mbulk-memory -c "$here/wasm/rt.c" -o rt.o
  $B/clang --target=wasm32 -c bench644.s -o bench.o
  $B/wasm-ld rt.o bench.o -o bench.wasm --no-entry --export=_start --stack-first -z stack-size=1048576 --gc-sections --strip-all
  echo "Oszlopok: változat, próba, idő (fib–particles: ms × 100, a többi: ns × 100), eredmény"
  $B/wasmkit run bench.wasm
  ;;
embedded) python3 "$here/embedded/proba.py" ;;
esac
echo "\nIdeiglenes fájlok: $tmp"
