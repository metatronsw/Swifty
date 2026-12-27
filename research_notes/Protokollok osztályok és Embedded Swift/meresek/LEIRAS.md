# A kiegészítő tanulmány mérései

| Parancs | Mit csinál | Mi kell hozzá |
| --- | --- | --- |
| `./futtat.sh` | Osztály-, protokoll- és enum-hívás, objektumfoglalás natívan, a próba-VM-ben és Luában; a mintakódok futtatása | Xcode, `lua` (elhagyható) |
| `./futtat.sh wasm` | Ugyanezek Embedded Swiftből WebAssemblyre fordítva, `any` hívás nélkül | swift.org-os Swift 6.3 a `wasmkit` paranccsal; helye a `SWIFT_BIN` változóban |
| `./futtat.sh wasm644` | Ugyanez a Swift 6.4.4-gyel, `any` hívással együtt | az előző, és hálózat: a mérőprogramot a godbolt.org fordítja le |
| `./futtat.sh embedded` | 60 kis nyelvi próba fordítása három Swift-változattal | hálózat: a próbákat a godbolt.org fordítja le |

## Mappák

- `vm/`: a próba-VM (`objvm.c`), a natív változat (`shapes.swift`), a mérőprogram (`main.swift`) és a Lua-megfelelő.
- `wasm/`: a WebAssembly-mérés és a hozzá való kis C-illesztő.
- `embedded/`: a nyelvi próbák és a futtatójuk.
- `mintak/`: a tanulmány mintakódjai; a `csapda.swift` és a `szabalyok.swift` a meglepő nyelvi szabályokat mutatja.

## Mire figyelj

- A próba-VM bájtkódja kézzel írt, fordító nincs hozzá. Az eredmény egy jó fordítóval elérhető szintet mutat.
- A `wasm32` célon az `Int` 32 bites, ezért a `loop` és a `sieve` próba ott `Int64`-et használ.
- A tanulmány ábráján a WebAssembly-sorok egy `wasm644` futásból származnak, WasmKit 0.1.6-tal. Az ismételt futások közt 5–15% eltérés volt.
- A `szabalyok.swift` kimenetében a `deinit` sorok sorrendje `-Onone` és `-O` mellett eltér. Ez a Swiftben megengedett.
