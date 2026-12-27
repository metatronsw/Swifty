#!/bin/zsh
# A tanulmány saját méréseinek megismétlése. A fordított fájlok ideiglenes mappába kerülnek.
#   ./futtat.sh          VM-sebesség, híd, mintakódok (kb. 1 perc)
#   ./futtat.sh debug    ugyanaz a VM optimalizálás nélkül fordítva (1–2 perc)
#   ./futtat.sh kotes    Foundation-kötések generálása és ellenőrzése a swiftc-vel (kb. 1 perc)
set -e
here=${0:a:h}
tmp=$(mktemp -d)
cd "$tmp"
case ${1:-gyors} in
gyors)
  clang -O2 -c "$here/vm/vm.c" -o vm.o &
  swiftc -O -parse-as-library -emit-module -module-name HostLib -emit-object "$here/hid/HostLib.swift" -o HostLib.o &
  wait
  swiftc -O -import-objc-header "$here/vm/vm.h" "$here/vm/main.swift" vm.o -o vm &
  swiftc -O -I . "$here/hid/main.swift" HostLib.o -o hid &
  for m in jatekos naplo; do swiftc -O "$here/mintak/$m.swift" -o $m & done
  wait
  ./vm > eredmeny.txt
  if command -v lua > /dev/null; then lua "$here/vm/kernels.lua" >> eredmeny.txt; else echo "A lua parancs nincs telepítve, az összevetés kimarad."; fi
  python3 -I "$here/vm/osszesit.py" < eredmeny.txt
  echo "\nEgy natív hívás ára"; ./hid
  for m in jatekos naplo; do echo "\nmintak/$m.swift kimenete"; ./$m; done
  ;;
debug)
  clang -O0 -c "$here/vm/vm.c" -o vm.o
  sed 's/^let reps = .*/let reps = 2/' "$here/vm/main.swift" > main.swift
  swiftc -Onone -import-objc-header "$here/vm/vm.h" main.swift vm.o -o vm
  for k in fib sieve particles; do ./vm $k > $k.txt & done
  wait
  cat fib.txt sieve.txt particles.txt | python3 -I "$here/vm/osszesit.py"
  ;;
kotes)
  xcrun swift-symbolgraph-extract -module-name Foundation -target x86_64-apple-macosx13.0 -sdk "$(xcrun --show-sdk-path)" -output-dir . -minimum-access-level public
  python3 -I "$here/kotes/gen_thunks.py" Foundation.symbols.json "$tmp/thunks"
  cd thunks
  printf '%s\n' T*.swift | sed 's/\.swift$//' | xargs -P 3 -n 1 sh -c 'swiftc -typecheck -parse-as-library -target x86_64-apple-macosx14.0 Runtime.swift "$0.swift" > "$0.err" 2>&1 || true'
  python3 -I "$here/kotes/prune.py"
  ;;
esac
echo "\nIdeiglenes fájlok: $tmp"
