# Mérések és mintakódok

Ezekből a programokból származnak a tanulmány saját mérései. Próbakódok, nem a Swifty első változata.

## Futtatás

```bash
./futtat.sh          # VM-sebesség, egy natív hívás ára, mintakódok (kb. 1 perc)
./futtat.sh debug    # ugyanaz a VM optimalizálás nélkül fordítva (1–2 perc)
./futtat.sh kotes    # Foundation-kötések generálása és ellenőrzése (kb. 1 perc)
```

Kell hozzá: Xcode vagy a parancssori eszközei, `python3`, az összevetéshez pedig a `lua` parancs. A fordított fájlok ideiglenes mappába kerülnek.

## Tartalom

| Mappa | Mi van benne |
|---|---|
| `vm/` | A próba-VM C-ben (`vm.c`) és Swiftben (`main.swift`), négy kézzel írt bájtkódú próbaprogram, ugyanezek Luában (`kernels.lua`) |
| `hid/` | Függvények bekötése típusos rekeszeken át, és egy hívás ára |
| `kotes/` | Kötésgenerátor a Foundation szimbólumgráfjából; a `prune.py` kiszűri, amit a `swiftc` elutasít |
| `mintak/` | A dokumentum két mintaszkriptje |

## Az oszlopok

- `native`: `swiftc -O`-val fordított Swift
- `c-goto`, `c-switch`: a C-mag kétféle utasításkiosztással
- `swift-vm`: ugyanaz a VM Swiftben, nyers mutatókkal
- `swift-naive`: enumokból és tömbökből álló Swift VM
- `plain`, `opt`: egyszerű és optimalizált bájtkód

## Korlátok

- A közölt számok Intel i5-7600 gépen, macOS 13.7.8, Swift 5.9.2 és Lua 5.5.0 mellett születtek. Ismételt futások között legfeljebb 25% volt az eltérés.
- A bájtkódot kézzel írtam, és a VM nem számolja a lépéseket.
- A generált kötéseket a `swiftc` elfogadta, de futás közben csak néhány lett kipróbálva.
