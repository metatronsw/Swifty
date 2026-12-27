# Swifty: beágyazható szkriptnyelv Swift szintaxissal

*2026. december 27-i mentés. Az elsődleges, szerkeszthető példány: [Claude Docs](https://claude.ai/artifact/UUdKMThuCSczrpNZyxCsjw)*

## Összefoglaló

A Swifty megvalósítható, és érdemes prototípussal folytatni. A nyelv a Swift valódi részhalmaza lehet, saját kis fordítóval és VM-mel.

| Téma | Eredmény |
| --- | --- |
| Szintaxis | Minden szkript érvényes Swift-fájl. Az egyezést a `swiftc`-vel közös tesztek őrzik |
| App Store | Az alkalmazással szállított szkript kis kockázatú; a letöltöttre szigorúbb szabályok élnek |
| Sebesség | Optimalizált bájtkóddal 2,7–5,1-szer gyorsabb a Lua 5.5-nél (saját mérés, négy próbaprogram) |
| Előfordított változat | Megéri: ugyanazon a VM-en 1,7–4-szeres gyorsulást adott |
| Natív hívások | A Foundation nyilvános tagjainak 81%-ához készült leforduló kötés; C-függvény ugyanígy hívható |
| TCC-szerű fordító | Megépíthető két kimenettel: bájtkód az App Store-ba, JIT gépi kód a szabad változatba |
| Gravity | Mintának jó, alapnak nem: más a szintaxisa, és futás közben kezeli a típusokat |
| Hasonló nyelvek | Legalább 11 projekt futtat Swift-kódot, de egyik sem fedi le az összes igényt |

A fő kockázat a típusellenőrző: ha eltér a Swiftétől, sérül az az ígéret, hogy minden szkript Swiftben is működik. Ezért a nyelvleírás és a prototípus legyen az első két lépés.

A protokollokról, a kompozícióról, az osztályokról és az Embedded Swiftről külön [kiegészítő tanulmány](kiegeszites.md) készült.

## Követelmények és a részhalmaz-szabály

A legfontosabb szabály egyirányú: amit a Swifty elfogad, azt a `swiftc` is lefordítja, és ugyanazt az eredményt adja. Fordítva nem kell igaznak lennie, ezért lehet a nyelv kicsi.

| Kérés | Mit jelent a tervre nézve |
| --- | --- |
| Swift-szintaxis, pontosvessző nélkül | Nincs saját nyelvtan, csak a Swift szűkítése. Új kulcsszó nem vezethető be. |
| Ami itt lefordul, Swiftben is működjön | A típusellenőrző legalább olyan szigorú, mint a `swiftc`. Minden teszt mindkét fordítón lefut. |
| Annyit tudjon, mint a Lua | Tömb, szótár, struct, enum, closure, hibakezelés, modulok; a korutin külön döntés. |
| Struct, enum, szigorú típusok; nincs öröklés és generikus típus | Típusos bájtkód, futásidejű típuscímkék nélkül. |
| Foundation és saját Swift könyvtárak hívása | Fordításkor generált kötések, futásidejű névkeresés nélkül. |
| App Store | Az App Store-változatban nincs JIT, a kód ott mindig értelmezőben fut. |
| Maximális sebesség | Előfordított, optimalizált köztes kód; a szabad változatban JIT, vagyis gépi kód. |

### Mit ad a szabály

- **Natív sebesség a kiadásban:** ugyanaz a szkriptfájl a `swiftc`-vel az alkalmazásba is belefordítható.
- **Kész eszközök:** az Xcode szerkesztője, kiegészítője és hibakeresője a szkripten is használható.
- **Nincs zsákutca:** ha a Swifty fejlesztése leállna, a szkriptek érvényes Swift-kódként megmaradnak.

Ehhez a gazdaalkalmazás saját függvényeinek valódi Swift-modulként is létezniük kell, különben a `swiftc` nem fordítja le az őket hívó szkriptet. Ezt a modult a kötésgenerátor állítja elő ugyanabból a leírásból, amelyből a kötéseket.

### Ahol egy értelmező csendben eltérhetne

Az alábbi eseteket Swift 5.9.2-vel futtattam le.

| Eset | A valódi Swift | Teendő a Swiftyben |
| --- | --- | --- |
| Függvény olvas egy globális változót a deklarációja előtt | Lefordul, és 0-t ad | Elutasítani: a Swifty itt szigorúbb |
| `a -b` szóközzel írva | Fordítási hiba | A szóközszabályt pontosan átvenni |
| `-7 / 2` és `-7 % 3` | -3 és -1 (Luában -4 és 2) | A Swift szabálya szerint |
| Egész túlcsordulás | A program leáll | A szkript áll le, a gazda hibát kap |
| Szótár bejárása | Futásonként más sorrend | A tesztek csak rendezett kimenetet hasonlítanak |
| `==` két struct között | Csak `Equatable` mellett fordul | Zárt protokoll-lista: `Equatable`, `Hashable`, `Error` és társaik |
| Struct kiírása tömbön belül | A modul nevét is kiírja | A modulnév legyen beállítható |
| `"👨‍👩‍👧".count` | 1 | A rendszer saját `String` típusát használni |

## App Store: mit enged az Apple

Egy beépített, saját értelmezőben futó szkriptnyelv bevihető az App Store-ba. A kockázatot nem a VM adja, hanem az, honnan érkezik a szkript és mire használod.

| A szkript forrása | Kockázat | Miért |
| --- | --- | --- |
| Az alkalmazással együtt szállítva, forrásként vagy bájtkódként | Kicsi | Az alkalmazással együtt átesik az ellenőrzésen |
| A felhasználó írja és látja | Kicsi | Így működik a [Codea](https://apps.apple.com/us/app/codea/id439571171) (Lua), legutóbb 2026. december 17-én frissült |
| Te töltöd le javításként | Közepes | A [fejlesztői szerződés 3.3.1(B) pontja](https://developer.apple.com/support/terms/apple-developer-program-license-agreement/#b331) feltételekkel engedi, a [2.5.2-es irányelv](https://developer.apple.com/app-store/review/guidelines/#2.5.2) szigorúbb |
| Letöltve, új funkcióval | Nagy | A 2.5.2 tiltja, és nincs benne kivétel az értelmezett kódra |
| Harmadik féltől származó szkriptek katalógusa | Nagy | A [4.7.2](https://developer.apple.com/app-store/review/guidelines/#4.7.2) szerint ezeknek natív API csak az Apple engedélyével adható |
| Teljes alkalmazások készítése és futtatása a telefonon | Nagyon nagy | Lásd a Bitrig esetét |

A besorolás saját értékelés a szabályok és az ismert esetek alapján; konkrét alkalmazásról csak az App Review dönt.

### A legközelebbi előzmény

A Bitrig saját értelmezővel futtatott Swift-kódot iPhone-on, natív hívásokkal. Az App Store-ba bekerült, de [2026 áprilisában az Apple a 2.5.2 megsértésének minősítette](https://bitrig.com/blog/meet-bitrig-remote). Ugyanez történt több más, alkalmazásokat készítő appal. Egy saját céllal rendelkező alkalmazás szkriptmotorja ennél jóval közelebb áll a Codeához.

### Szabályok a tervhez

1. A VM és a saját szkriptek a csomagban legyenek; az értelmezőt írd le az ellenőrzésnek szánt megjegyzésben.
2. A bájtkód mellett őrizd meg a forrást, hogy bármikor megmutatható legyen.
3. A natív függvények listája fordításkor rögzüljön. Szkriptből érkező név soha ne kerüljön `dlsym`, `NSClassFromString` vagy `performSelector` hívásba: [az Apple 2017-ben ezt kifogásolta](https://developer.apple.com/forums/thread/73640).
4. A távoli betöltés külön bekapcsolható rész legyen, kevesebb natív függvénnyel.
5. iOS-en JIT-tel ne számolj: [közönséges iOS-alkalmazás nem használhatja](https://developer.apple.com/forums/thread/858626). macOS-en szabad.

Hogy a saját bájtkód „értelmezett” kódnak számít-e, arról nem találtam Apple-állásfoglalást. A gyakorlat mellette szól: az Expo [Hermes-bájtkódot frissít iOS-en](https://expo.dev/changelog/sdk-55).

### Ezen a gépen iOS-kiadás nem készíthető

Ez a gép Intel i5-7600, macOS 13.7.8, Xcode 15.2. Az iOS-feltöltéshez [Xcode 26 vagy újabb kell](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds/), ahhoz pedig [legalább macOS 15.6](https://developer.apple.com/support/xcode/). 2027 áprilisától [az iOS 27 SDK lesz kötelező](https://developer.apple.com/app-store/submitting/), és az [Xcode 27 csak Apple-processzoron fut](https://developer.apple.com/documentation/xcode-release-notes/xcode-27-release-notes).

A VM és a fordító itt is fejleszthető Swift-csomagként. Az iOS-buildhez Apple-processzoros Mac vagy felhős fordítás kell, például [Xcode Cloud](https://developer.apple.com/xcode-cloud/), amelyből a tagság havi 25 órát ad.

## Hasonló nyelvek és meglévő megoldások

Az ötlet már nem új: 2025 októbere óta legalább 11 nyilvános projekt futtat Swift-kódot értelmezőben. Egyik sem egyesíti azt a négy dolgot, ami neked kell: szigorú ellenőrzés, mentett bájtkód, saját függvények típusos bekötése és széles Foundation-híd.

### Ami Swift-kódot futtat

| Megoldás | Érvényes Swift-e, amit elfogad | Foundation | Mentett bájtkód | Állapot |
| --- | --- | --- | --- | --- |
| [Paper Plane](https://github.com/guseducampos/paper-plane) | [Ez a célja](https://github.com/guseducampos/paper-plane/blob/main/Docs/SupportedSwift.md), `swiftc`-vel teszteli; ismert eltérésekkel | [Rögzített lista](https://github.com/guseducampos/paper-plane/blob/main/Docs/Pending.md) | Nem találtam | 2026 novemberében indult, egy szerző, Apache-2.0 |
| [SwiftScript](https://github.com/Cocoanetics/SwiftScript) | Nem, nincs típusellenőrzés | Kb. 220 generált híd | Nincs, a szintaxisfát járja be | 0.1.0, MIT |
| [Lantern](https://github.com/alldritt/Lantern) | Részben, kevés típuskövetkeztetéssel | Kézi regisztráció és generátor | Nincs fájlformátuma | 2026 áprilisa óta áll, MIT |
| Embedded Swift WebAssemblyre fordítva, [WasmKitben](https://github.com/swiftwasm/WasmKit) futtatva | Igen, a valódi fordító ellenőrzi | Csak egyenként importált függvényekkel | Igen | Az eszközön nem fordítható |
| [Lua](https://github.com/tomsci/LuaSwift) vagy [Luau](https://github.com/luau-lang/luau) | Nem Swift | Típusonként kézzel | Igen | Érett, MIT |

A Paper Plane áll a legközelebb. SwiftUI-képernyőkre készült, iOS 26 és macOS 26 kell hozzá, és [egyelőre nem bírál el külső módosítást](https://github.com/guseducampos/paper-plane). Saját motort javaslok, a Paper Plane felépítésének és tesztelési módszerének átvételével; az Apache-2.0 licenc ezt megengedi.

### Ami más nyelvvel ugyanezt csinálja

| Nyelv | Amit érdemes átvenni | Amitől óvakodni kell |
| --- | --- | --- |
| [Yaegi v2](https://raw.githubusercontent.com/traefik/yaegi/v2.0.2/README.md) (Go) | Alapból csak azt fogadja el, amit a `go build` is; véletlen programokkal is tesztel | Az első változat saját típusellenőrzője elcsúszott a Go nyelvtől, ezért újraírták |
| [dart\_eval](https://raw.githubusercontent.com/ethanblake4/dart_eval/HEAD/README.md) (Dart) | Bájtkódfájl, generált kötések, iOS-támogatás | [Elfogad olyan kódot is](https://raw.githubusercontent.com/ethanblake4/dart_eval/main/test/sdk_language/suite.yaml), amelyet a Dart elutasít |
| [EVM](https://raw.githubusercontent.com/andreyvit/evm/HEAD/README.md) (Go) | Címkézetlen 64 bites értékek; keret a lépésekre és a memóriára | Öthetes projekt, egy szerző |
| [Subrust](https://github.com/orbitalhigh/subrust) (Rust) | Két tesztelt törvény: amit elfogad, azt a `rustc` is lefordítja, és ugyanazt adja | Nincs benne closure és értéket hordozó enum |
| [HybridCLR](https://raw.githubusercontent.com/focus-creative-games/hybridclr/HEAD/README_EN.md) (C#) | Natív és értelmezett kód egy alkalmazásban; a gyártó szerint az 500 legnépszerűbb ingyenes iOS-játékból közel 100 használja | Az értelmezett kód [nem hibakereshető](https://www.hybridclr.cn/en/docs/basic/notsupportedfeatures) |

A kért típusrendszert (értéktípusú struct, értéket hordozó enum, teljes `switch`, null nélküli optional) két beágyazható nyelvnél találtam meg egyben: a [Cyberben](https://raw.githubusercontent.com/fubark/cyber/master/docs/docs.md) és a [Lobsterben](https://raw.githubusercontent.com/aardappel/lobster/master/docs/source/language_reference.md). Egyik sem Swift-szintaxisú.

### Ami rendszeresen elromlik

1. **A saját típusellenőrző elcsúszik az anyanyelvtől.** Ellenszer: állandó összevetés a `swiftc`-vel, az elutasított szkriptekre is.
2. **A hibás kötés csak futás közben derül ki.** A dart\_eval [így jár](https://raw.githubusercontent.com/ethanblake4/dart_eval/main/CONTRIBUTING.md). Ellenszer: a szignatúra ellenőrzése már betöltéskor.
3. **A bájtkódot ellenőrzés nélkül töltik be.** Az AngelScript [így tesz](https://www.angelcode.com/angelscript/sdk/docs/manual/doc_adv_precompile.html). Ellenszer: csak saját, aláírt csomagból érkező fájl futhat vizsgálat nélkül.
4. **A memóriamodellt utólag cserélik.** Az Umka 2.0 [szemétgyűjtőre váltott](https://github.com/vtereshkov/umka-lang/releases/tag/v2.0), mert a körkörös hivatkozások szivárogtak. Osztályok nélkül ilyen kör csak closure-ön át jöhet létre.

## Gravity és Swift: hol tér el a szintaxis

A Gravity csak hasonlít a Swiftre: 61 megvizsgált szerkezetből 18 fordul le Swiftben változtatás nélkül. Ezek közül 8 mást jelent vagy mást csinál, és ez a veszélyesebb csoport.

### Ami nem fordul le Swiftben

| Elem | Gravity | Swift és Swifty |
| --- | --- | --- |
| [Függvény](https://github.com/marcobambini/gravity/blob/fd28a73/docs/func.md) | `func sum(a, b) { return a + b; }` | `func sum(_ a: Int, _ b: Int) -> Int { return a + b }` |
| [Konstruktor](https://github.com/marcobambini/gravity/blob/fd28a73/README.md) | `func init (a = 0, b = 0, c = 0) {` | `init(_ a: Int = 0, _ b: Int = 0, _ c: Int = 0) {` |
| Állandó | `const PI = 3.14;` | `let pi = 3.14` |
| [Closure](https://github.com/marcobambini/gravity/blob/fd28a73/docs/list.md) | `numbers.map(func(num) { return num*num })` | `numbers.map { num in return num * num }` |
| [Enum](https://github.com/marcobambini/gravity/blob/fd28a73/docs/enum.md) | `enum state { nothing, active }` | `enum State { case nothing, active }` |
| [Ciklus](https://github.com/marcobambini/gravity/blob/fd28a73/docs/loop.md) | `for (var i in 0...40) { count += i; }` | `for i in 0...40 { count += i }` |
| [Feltétel](https://github.com/marcobambini/gravity/blob/fd28a73/docs/func.md) | `if (n<2) return n;` | `if n < 2 { return n }` |
| [Hiányzó érték](https://github.com/marcobambini/gravity/blob/fd28a73/docs/null.md) | `var a;` értéke `null` | `var a: Int? = nil` |
| [Kiírás](https://github.com/marcobambini/gravity/blob/fd28a73/docs/quickstart.md) | `System.print("Hello World!")` | `print("Hello World!")` |

### Ami lefordul, de mást csinál

| Kód | Gravity | Swift |
| --- | --- | --- |
| `case 3:` a végén `break` nélkül | [Továbbfut a következő ágba](https://github.com/marcobambini/gravity/blob/fd28a73/test/unittest/flow_switch.gravity) | Kilép a `switch`-ből |
| `4...0` | [Visszafelé számol](https://github.com/marcobambini/gravity/blob/fd28a73/docs/loop.md) | A program leáll |
| `names[-1]` | [Az utolsó elem](https://github.com/marcobambini/gravity/blob/fd28a73/docs/list.md) | A program leáll |
| `list[30] = 22` öt elemnél | [31 elemre nyújtja a listát](https://github.com/marcobambini/gravity/blob/fd28a73/docs/list.md) | A program leáll |
| Struct átadása függvénynek | [Nem másolódik](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_codegen.c#L1581-L1583) | Másolódik |
| `var n:Int = 100` | [A típust nem ellenőrzi](https://github.com/marcobambini/gravity/blob/fd28a73/docs/types.md) | Eltérő típusnál fordítási hiba |

A Swift oszlopot a fordító igazolta (5.9.2). A Gravity oszlop a dokumentációjából, a tesztjeiből és a forrásából származik; a Gravityt nem futtattam.

### Mintának jó, függőségnek kockázatos

Egyetlen karbantartója van, és [2021 júliusa és 2026 januárja között nem volt kiadása](https://github.com/marcobambini/gravity/releases). 2026 decemberében [két memóriahiba-bejelentés](https://github.com/marcobambini/gravity/issues/469) is nyitva áll. Közzétett sebességmérést nem találtam hozzá.

## Mi vehető át a Swift fordítóból és a Gravityből

A Swift fordítója a fejlesztői gépen készen ad ellenőrzést, tesztelést és natív fordítást, az alkalmazásba viszont nem építhető be. A Gravityből a felépítést érdemes átvenni, a kódját alig.

### Swift

| Rész | Mire használd | Korlát |
| --- | --- | --- |
| `swiftc` | Minden szkript ellenőrzése, összehasonlító teszt, natív fordítás | A fejlesztői gépen marad: [kb. 125 MB, és nem könyvtár](https://forums.swift.org/t/using-swift-as-a-embedded-scripting-language-for-a-macos-app/81132) |
| [swift-syntax](https://github.com/swiftlang/swift-syntax) | Teljes Swift-elemző a prototípushoz és a tesztekhez | Típust nem ellenőriz; kb. 14 MiB processzortípusonként (saját mérés, Xcode 15.2) |
| [Operátortábla](https://github.com/swiftlang/swift-syntax/blob/604.0.0/Sources/SwiftOperators/OperatorTable+Defaults.swift) | A pontos műveleti sorrend átvétele | Apache-2.0: a licencszöveget mellékelni kell |
| Xcode, [SourceKit-LSP](https://github.com/swiftlang/sourcekit-lsp), [swift-format](https://github.com/swiftlang/swift-format) | Kiegészítés, hibajelzés és formázás a szkripteken | A saját függvényeidhez Swift-modul kell |
| [A Swift futtatási tesztjei](https://github.com/swiftlang/swift/tree/main/test/Interpreter) | 462 fájl a saját tesztkészlet alapjának | Csak a részhalmazba eső rész használható |
| [SIL](https://github.com/swiftlang/swift/blob/main/docs/SIL/SIL.md), a fordító köztes kódja | Átfordítható lenne a VM-re, de nem javaslom | Fordítóverziónként változhat, és elveszne az eszközön szerkesztés |

### Gravity

A 28 153 sornyi forrásból kb. 6 % vehető át változtatás nélkül, 20 % átírva, 74 % sehogy (saját értékelés). Ami dinamikus értékekre, futásidejű névkeresésre és osztályokra épül, az egy típusos VM-ben fölösleges.

| Megoldás a Gravityben | Átvenni? | Miért |
| --- | --- | --- |
| [Külön fordító és VM](https://github.com/marcobambini/gravity/blob/fd28a73/docs/embedding.md) | Igen | Kiadásban elég a VM és a bájtkód |
| [Deklarációk gyűjtése külön menetben](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_semacheck1.c) | Igen | Swiftben is hívható később deklarált függvény |
| [Regiszteres bájtkód, egybevont összehasonlítás és ugrás](https://github.com/marcobambini/gravity/blob/fd28a73/ARCHITECTURE.md) | Igen, típusos utasításokkal | Kevesebb utasítás ugyanahhoz a munkához |
| Tesztek elvárt eredménnyel, véletlen bemenettel is | Igen | [2026-ban több memóriahibát így találtak](https://github.com/marcobambini/gravity/blob/fd28a73/CHANGELOG.md) |
| [16 bájtos, típuscímkés értékek](https://github.com/marcobambini/gravity/blob/fd28a73/src/shared/gravity_value.h#L213-L220) | Nem | A fordító ismeri a típust, 8 bájt elég |
| [Mezők keresése név szerint, futás közben](https://github.com/marcobambini/gravity/blob/fd28a73/src/runtime/gravity_vm.c#L455-L513) | Nem | A mező helye fordításkor ismert |
| [JSON-bájtkód, az utasítások ellenőrzése nélkül](https://github.com/marcobambini/gravity/issues/469) | Nem | Hibás fájl a memóriába írhat |
| [Sortörések figyelmen kívül hagyása](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_token.h#L100-L110) | Nem | Swiftben a sortörés jelentést hordoz |

A Gravity [MIT-licencű](https://github.com/marcobambini/gravity/blob/fd28a73/LICENSE), a JSON-elemzője [BSD](https://github.com/marcobambini/gravity/blob/fd28a73/src/utils/gravity_json.c#L1-L29). Ha kódot is átvennél, a szerzői jogi szöveget mellékelni kell.

## A Swifty nyelv

A Swifty a Swift azon része, amely egy Lua-szintű szkripthez kell: értéktípusok, gyűjtemények, closure-ök és hibakezelés. Új jelölést nem vezet be, ezért minden szkript közönséges `.swift` fájl.

### Mi van benne

| Terület | Első változat | Később | Nem lesz |
| --- | --- | --- | --- |
| Alaptípusok | `Int`, `Double`, `Bool`, `String`, `Array`, `Dictionary`, `Set`, `Optional`, tuple, tartomány | `Character`-műveletek | `class`, öröklés, `Any` |
| Saját típusok | `struct` metódussal, `init`-tel, számított tulajdonsággal; `enum` nyers vagy hordozott értékkel | `extension`, `indirect enum` | Saját protokoll, saját generikus típus |
| Vezérlés | `if`, `guard`, `switch` mintákkal, `for`, `while`, `repeat`, `defer`, címkézett `break` | `if` és `switch` kifejezésként | – |
| Függvények | Címkék, alapérték, `inout`, closure, `$0` | – | Saját operátor, makró |
| Hibakezelés | `throws`, `do` és `catch`, `try?` | – | – |
| Beépített protokollok | `Equatable`, `Hashable`, `Comparable`, `Error`, `CaseIterable`, `CustomStringConvertible` | `Codable` | – |

### Lua-megfeleltetés

| Lua | Swifty |
| --- | --- |
| Tábla listaként | `[Int]`, `append`, `map`, `filter`, `sorted` |
| Tábla szótárként | `[String: Int]`, `Set` |
| Tábla rekordként, metatábla | `struct` metódusokkal |
| Szöveggel vagy számmal jelölt állapot | `enum` és teljes `switch` |
| `nil` | `Optional`, `if let`, `guard let`, `??` |
| Több visszatérési érték | Tuple |
| `pcall`, `error` | `do` és `catch`, `throw` |
| `require` | Több fájl egy modulban |
| `load` | A gazda fordító-API-ja; szkriptből nem hívható |
| Korutin | Az első változatból kimarad, lásd az eldöntendő kérdéseket |
| Szemétgyűjtő | Referenciaszámlálás, gyűjtési szünet nélkül |

### Mintakód

Ez a szkript már ma érvényes Swift: 5.9.2-vel lefordítottam és lefuttattam.

```swift
struct Vector: Equatable {
    var x: Double
    var y: Double

    func adding(_ other: Vector) -> Vector {
        Vector(x: x + other.x, y: y + other.y)
    }
}

enum Event {
    case move(Vector)
    case damage(amount: Int, source: String)
    case quit
}

enum GameError: Error {
    case outOfBounds(Vector)
}

struct Player {
    var name: String
    var position = Vector(x: 0, y: 0)
    var health = 100
    var isAlive: Bool { health > 0 }

    mutating func apply(_ event: Event) throws {
        switch event {
        case .move(let delta):
            let next = position.adding(delta)
            guard next.x >= 0 && next.y >= 0 else { throw GameError.outOfBounds(next) }
            position = next
        case .damage(let amount, _):
            health = max(0, health - amount)
        case .quit:
            health = 0
        }
    }
}

var player = Player(name: "Anna")
let events: [Event] = [
    .move(Vector(x: 3, y: 4)),
    .damage(amount: 30, source: "csapda"),
    .move(Vector(x: -9, y: 0))
]

for event in events {
    do {
        try player.apply(event)
    } catch GameError.outOfBounds(let p) {
        print("Kilépne a pályáról: \(p.x), \(p.y)")
    } catch {
        print("Ismeretlen hiba: \(error)")
    }
}
print("\(player.name): \(player.health) élet, él: \(player.isAlive)")
```

A kimenete:

```
Kilépne a pályáról: -6.0, 4.0
Anna: 70 élet, él: true
```

### Szabályok, amelyek megtartják a részhalmazt

A Swifty néhány helyen többet utasít el, mint a `swiftc`. Ez megengedett, és kizárja a csendes eltéréseket.

1. **Függvény nem nyúlhat felső szintű `var` változóhoz.** Swift 5 módban szabad, [Swift 6 módban hiba](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0343-top-level-concurrency.md). Az állapot paraméterben vagy structban utazzon.
2. **Egész és tizedes literál nem keverhető.** Swiftben `1 / 2 * 3.0` értéke 1,5, egy egyszerű értelmezőben 0 lenne. A Swifty a `1.0 / 2.0` írásmódot kéri.
3. **Két azonos nevű függvény nem térhet el csak a típusokban.** Az ilyen túlterhelés miatt lehet a Swift típusellenőrzője [legrosszabb esetben exponenciálisan lassú](https://forums.swift.org/t/roadmap-for-improving-the-type-checker/82952).
4. **Kifejezés után új sor nem kezdődhet `(`, `[` vagy `{` jellel.** Swiftben az első kettő új utasítást kezd, a `{` viszont az előző híváshoz tapad.
5. **Az elkapott változó átfedő módosítása leállítja a szkriptet.** A Swift is ezt teszi, ezért a VM-nek is figyelnie kell.

Egy eset nem zárható ki teljesen. A `swiftc` elutasít olyan állandókból álló számítást, amely biztosan túlcsordulna, és [ez a vizsgálata verziónként bővülhet](https://github.com/swiftlang/swift/blob/main/test/SILOptimizer/diagnostic_constant_propagation.swift). A részhalmaz-ígéret ezért mindig egy konkrét Swift-verzióhoz tesztelt állítás.

### Viszonya az Embedded Swifthez

Az Embedded Swift ugyanezt az elvet követi: [szigorú részhalmaz, nem nyelvjárás](https://docs.swift.org/embedded/documentation/embedded/languagesubset). Nyelvként viszont alig kisebb, mert megtartja a generikus típusokat, a protokollokat és az osztályokat, és máig kísérleti. Példának jó, a Swifty nyelvtanát külön kell rögzíteni.

## A VM felépítése

Típusos, regiszteres bájtkódot futtató VM-et javaslok. Futás közben nem vizsgál típust, mert azt a fordító már megtette.

![Ugyanaz a szkript a VM-ben és natívan is lefut](kepek/felepites.png)

A bal oldali út teljes egészében az alkalmazásban fut, a jobb oldali a fejlesztői gépen készül el.

### Döntések

| Elem | Döntés | Miért |
| --- | --- | --- |
| Utasítás | 64 bit: 16 bites műveletkód és három 16 bites operandus | Egyetlen olvasással beolvasható, és 65 536 rekeszt címez |
| Rekesz | 64 bit, típuscímke nélkül | A típust a fordító tudja, így a másolás olcsó |
| Struct és tuple | Egymás utáni rekeszekben | Nincs memóriafoglalás, a mezők külön is optimalizálhatók |
| Enum | Egy rekesz az esetnek, utána a hordozott értékek | A `switch` ugrótáblával megoldható |
| `String` | A rendszer saját `String` típusa | A Unicode-viselkedés pontosan a Swifté |
| Tömb, szótár | Megosztott tároló, írás előtt másolva | Értékként viselkedik, mégis olcsó átadni |
| Memória | Referenciaszámlálás atomi műveletek nélkül; egy VM egyszerre egy szálon fut | Nincs gyűjtési szünet, és elmarad az atomi művelet költsége |
| Closure | Az elkapott `var` közös dobozba kerül | A Swift is így osztja meg |
| Korlátok | Keret a lépésekre, a hívásmélységre és a memóriára | A gazdaalkalmazás bármikor leállíthatja a szkriptet |

### A belső ciklus C-ben, minden más Swiftben

Kiadási buildben a C- és a Swift-változat közel egyforma gyors volt. Debug buildben viszont a Swift-változat több mint 200-szor lassabb lett, a C-változat csak 2–4-szer (saját mérés). Fejlesztés közben ez dönt.

A leggyorsabb utasításkiosztáshoz is C-réteg kell, mert a Swiftben [a garantált tail call még csak javaslat](https://forums.swift.org/t/91738). A Swiftben írt [WasmKit](https://katei.dev/blog/2026/09/18/wasmkit-0-4-0/) ugyanígy vékony C-réteget használ.

Tiszta Swiftben is megírható a mag, de csak nyers mutatókkal. A kézenfekvő, enumokból és tömbökből álló megoldás a Luánál is lassabb volt.

## Előfordított változat: a VM-re optimalizált köztes kód

Az előfordított változatot érdemes megépíteni, és ez legyen a kiadott szkriptek alapformája. Az optimalizált kód ugyanazon a VM-en 1,7–4-szer gyorsabban futott az egyszerűnél (saját mérés, négy próbaprogram).

A gyorsulást az optimalizálás adja, nem maga a fájl. [A Lua kézikönyve szerint](https://www.lua.org/manual/5.4/luac.html) az előfordítás csak a betöltést rövidíti, a futást nem.

### Három futtatási mód, egy fordítóval

|  | Forrásból | Előfordított fájl | Natívan, `swiftc`-vel |
| --- | --- | --- | --- |
| Mikor | Szerkesztés közben | Kiadott, de cserélhető szkript | Véglegesnek szánt szkript |
| Optimalizálás | Csak a gyors lépések | Minden lépés | A Swift saját optimalizálója |
| Indításkor | Teljes fordítás | Fejléc-ellenőrzés és kötés | Nincs teendő |
| Szerkesztés után | Azonnal fut | Újra kell fordítani | Új alkalmazás-build kell |
| Szerkeszthető az eszközön | Igen | Igen, ha a fordító is az alkalmazásban van | Nem |
| Hibakeresés | Pontos sorok és változók | A beépített függvények elmosódnak | Xcode |
| App Store | A szkript forrása dönt | Ugyanaz; a forrást is őrizd meg | Közönséges alkalmazáskód |

Az újrafordítás automatikus lehet: ha a forrás ellenőrző összege eltér, a betöltő magától újrafordít. A fájl így mindig csak a forrás gyorsítótára, sosem a mesterpéldány.

A fordítási idő kicsi. A Lua egy 18 001 soros próbafájlt 9,2 ms alatt fordított le, a kész bájtkódot 1,3 ms alatt töltötte be (saját mérés). A Swifty típust is ellenőriz, ezért lassabb lesz: a Paper Plane szerzője [500 sorra 3,2 ms-ot mért](https://github.com/guseducampos/paper-plane/blob/main/Benchmarks/Benchmarks.md) egy M1 Prón.

### Mely optimalizálások, milyen sorrendben

|  | Lépés | Mért hatás más rendszerekben |
| --- | --- | --- |
| 1 | Regiszteres kód, a fölösleges mozgatások kiszűrése | [1,15–1,48-szoros gyorsulás](https://mural.maynoothuniversity.ie/10185/1/KC-Virtual-2008.pdf) (Java) |
| 2 | Típusos utasítások; hívás és mező fordításkor feloldva | [3,7-szeres](https://speakerdeck.com/tmikov2023/optimizing-with-static-hermes-chain-react-2024) (Hermes, gyártói adat) |
| 3 | Olcsó referenciaszámlálás | [25 %-kal rövidebb futás](https://iacoma.cs.uiuc.edu/iacoma-papers/pact18.pdf) (Swift) |
| 4 | Kis függvények beépítése, majd a structok szétbontása regiszterekre | [1,67-szeres, majd 1,75-szörös](https://speakerdeck.com/tmikov2023/optimizing-with-static-hermes-chain-react-2024) (Hermes, gyártói adat) |
| 5 | Állandó operandus, egybevont összehasonlítás és ugrás | [10–50 % az összehasonlításokon](https://luau.org/news/2022-08-29-luau-recap-august-2022/) (Luau, gyártói adat) |
| 6 | Gyorsabb utasításkiosztás tail callal | [3–5 %](https://docs.python.org/3/whatsnew/3.14.html) (Python 3.14) |

A 4. lépés miatt érdemes külön fordítani: a saját mérésben is a structokkal dolgozó program gyorsult a legtöbbet. Ehhez típusos köztes kód kell az első naptól, mert egy egymenetes fordítóba ez utólag nem fér bele.

### A fájl szerkezete

- **Fejléc:** formátumverzió, fordítóverzió, a forrás és a natív függvénylista ellenőrző összege. Hasonló a [Hermes formátuma](https://raw.githubusercontent.com/facebook/hermes/static_h/include/hermes/BCGen/HBC/BytecodeFileFormat.h).
- **Natív importok:** modul, név és szignatúra, mint a [WebAssemblyben](https://webassembly.github.io/spec/core/binary/modules.html). Eltérő szignatúra betöltési hibát ad, nem későbbi összeomlást.
- **Sortábla:** külön, leválasztható rész. Érdemes megtartani, hogy a hibaüzenet a forrássorra mutasson.
- **Bizalom:** vizsgálat nélkül csak az aláírt alkalmazáscsomag fájlja töltődik be. Máshonnan forrást fogadj el, vagy kérj aláírást.

### Ha csak a sebesség számít

A natív fordítás adja a legtöbbet: a saját mérésben 4,5–14-szer gyorsabb volt az optimalizált VM-kódnál. Az előfordított fájl ott a jó eszköz, ahol a szkriptnek kiadás után is cserélhetőnek kell maradnia.

## TCC-szerű beágyazható fordító és a várható munka

Egy kicsi, függőség nélküli könyvtár memóriából, ezredmásodpercek alatt fordíthat, és azonnal futtathat. Az App Store-változatban a kimenete bájtkód, mert iOS-en futás közben készült gépi kód nem futhat. A szabad változatban ugyanez a fordító gépi kódot is készít.

|  | TinyCC | Swifty-fordító |
| --- | --- | --- |
| Működés | [Egy menet, szintaxisfa nélkül](https://github.com/TinyCC/tinycc/blob/mob/tcc-doc.texi) | Négy lépés: elemzés, deklarációk és méretek, típusellenőrzés, kódkiadás |
| Kimenet | Gépi kód | Bájtkód a VM-nek, a szabad változatban gépi kód is |
| Használat | [`tcc_compile_string`, `tcc_add_symbol`, `tcc_run`](https://github.com/TinyCC/tinycc/blob/mob/libtcc.h) | Ugyanez a három lépés: fordítás, kötés, futtatás |
| Licenc | [LGPL 2.1](https://github.com/TinyCC/tinycc/blob/mob/COPYING), statikusan beépítve nehézkes | Saját kód |

Egyetlen menet azért nem elég, mert Swiftben a függvény a deklarációja előtt is hívható. A literál és a closure típusa pedig a környezetétől függ. A négy lépés így is egyszerű marad, mert a Swift típuskövetkeztetése [nem lép ki az adott utasításból](https://github.com/swiftlang/swift/blob/main/docs/TypeChecker.md).

A TCC-ből tehát az ötlet vehető át, a kód nem. A legközelebbi élő példa a [Lobster](https://aardappel.github.io/lobster/implementation.html): asztali gépen libtcc-vel fordít menet közben, iOS-re viszont C++ kódot kell belőle készíteni.

### Tervezett beágyazási felület

Ez még csak vázlat: a motor nem létezik, de a gazdaalkalmazásban nagyjából ennyi kódot jelentene.

```swift
let engine = Swifty()
engine.register("spawn(name:level:)", spawn)

// Szerkesztés közben: forrásból, azonnal
let program = try engine.compile(source, name: "jatek.swift")
try program.run()

// Kiadáshoz: optimalizált fájl mentése, később betöltése
try program.save(to: fileURL)
try engine.load(fileURL).run()
```

### JIT mód a szabad változathoz

A Swiftynek két futtatási módja lesz: VM az App Store-ba, JIT a szabadon terjesztett változatba. Ott a felhasználók saját szkriptjei gépi kódként futnak. A `swiftc` erre nem elég, mert a felhasználó gépén nincs ott.

|  | VM | JIT |
| --- | --- | --- |
| Hol fut | Mindenhol, iOS-en [csak ez lehet](https://developer.apple.com/forums/thread/858626) | A szabad változatban, macOS-en |
| Közös rész | Elemző, típusellenőrző, típusos köztes kód, futásidejű könyvtár, natív kötések | Ugyanaz |
| Saját rész | Bájtkód és értelmező | Fordítás a köztes kódból gépi kódra |
| Mikor indul | Azonnal, minden függvénynél | Függvényenként; amit nem tud lefordítani, azt a VM futtatja |

A gépi kódot az MIT-licencű [MIR](https://github.com/vnmakarov/mir) könyvtárral készíteném, nem saját generátorral. Intel és Apple-processzorhoz is ad kódot. A szerzője mérésében a kódja a `gcc -O2` sebességének 81–92%-át éri el, a TCC-é 40–46%-át. A Lobster nevű nyelv [MIR-illesztője](https://github.com/aardappel/lobster/blob/master/dev/src/mirbind.cpp) mindössze 232 sor.

macOS-en a JIT-hez az [`allow-jit` jogosultság](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.security.cs.allow-jit) kell, ha az alkalmazás a Hardened Runtime-ot használja. Az Apple szerint a [Mac App Store sem korlátozza](https://developer.apple.com/forums/thread/764282) a JIT-et, így később az is szóba jöhet.

A felhasználói szkript idegen kód, ezért a gépi kódban is maradnak védelmek:

- **Ellenőrzések:** a tömbhatár, a túlcsordulás és a hívásmélység vizsgálata nem hagyható el a sebesség kedvéért.
- **Leállíthatóság:** a ciklusok és a hívások figyelik a leállítási jelzést, különben egy végtelen ciklus lefagyasztja az alkalmazást.
- **Jogok:** a szkript csak az engedélyezett natív függvényeket hívhatja. A fájl- és hálózatelérés külön engedélyhez kötött.
- **Megosztás:** a szkriptek forrásként terjednek, gépi kódként soha. A gépi kód mindig a felhasználó gépén készül.

### Mit érhet el a szkript

A rendszerkönyvtárak hívható részét a kötésgenerátor automatikusan beköti, az alkalmazás fordításakor. A szkript ebből csak azt látja, amit az alkalmazás engedélyez. A tiltott név már fordítási hiba, a VM-ben és a JIT-ben egyformán.

| Csoport | Példa | Alapállapot |
| --- | --- | --- |
| Számítás, szöveg, dátum | `sqrt`, `Date`, `components(separatedBy:)` | Engedélyezve |
| Fájlok | `FileManager`, `String(contentsOfFile:)` | Tiltva; az alkalmazás egy-egy mappára engedélyezheti |
| Hálózat, folyamatindítás | `URLSession`, `Process` | Tiltva, külön engedélyhez kötve |
| Nyers memória, futásidejű névkeresés | `UnsafePointer`, `dlsym`, `NSClassFromString` | Mindig tiltva |
| Még be nem sorolt függvény | Új rendszerverzió újdonsága | Tiltva, amíg valaki be nem sorolja |

A mappára szűkített fájlkezelés nem a nyers `FileManager`, hanem ellenőrző közvetítő: feloldja a `..` részeket és a szimbolikus hivatkozásokat, és csak utána dönt. Ugyanez a szűrés kell minden olyan függvényhez, amely útvonalat vagy URL-t kap.

### Mennyi munka

| Rész | Kódsorok hasonló projektekben |
| --- | --- |
| Lexer | 670–1 300 |
| Elemző és szintaxisfa | 3 700–4 000 |
| Típusellenőrző | 2 650–10 350 |
| Optimalizáló | 430–4 300 |
| Bájtkód-generátor | 1 250–2 200 |
| VM és memóriakezelés | 4 150–11 550 |
| Beépített könyvtár | 1 200–7 850 |
| Gazda-API | 720–2 050 |
| Tesztek | 3 100–18 400 |

A sorokat a Lua, a Gravity, az Umka, a Lobster, a Wren, a chibicc és a QBE nyilvános forrásában számoltam meg. Ebből a saját becslésem:

- **Prototípus:** 6 000–8 000 sor.
- **Első teljes változat:** 15 000–25 000 sor, és mellette 5 000–15 000 sor teszt.
- **Összehasonlításul:** az ugyancsak típusos és beágyazható [Umka](https://github.com/vtereshkov/umka-lang) 18 443 sor, és három év telt el az első committól az 1.0-ig.

Claude-dal építve a prototípus kódjának megírása nagyjából negyedóra. A fordítás, a tesztelés és a javítás köreivel együtt néhány órára számíts, mert a tempót a `swiftc`-vel való összevetés adja.

A legnagyobb bizonytalanság a típusellenőrző: ehhez van a legkevesebb átvehető kód, és itt dől el a részhalmaz-ígéret.

## Natív híd

A Foundation és a saját Swift-könyvtáraid hívhatók a szkriptből, de csak előre lefordított kötéseken át. Swiftben futás közben [nincs név szerinti függvényhívás](https://forums.swift.org/t/81646), ezért minden elérhető függvényhez kell egy kis burkoló az alkalmazásban. Így működik a [Bitrig](https://bitrig.com/blog/swift-interpreter) és a [SwiftScript](https://www.cocoanetics.com/2026/05/an-interpreter-for-swift/) is.

Ez a naplófeldolgozó szkript a Foundation `Date` típusát és `components(separatedBy:)` függvényét használja. Swiftként már ma is lefordul és lefut:

```swift
import Foundation

struct LogEntry {
    let date: Date
    let level: String
    let message: String
}

func parse(_ line: String) -> LogEntry? {
    let parts = line.components(separatedBy: ";")
    guard parts.count == 3, let seconds = Double(parts[0]) else { return nil }
    return LogEntry(date: Date(timeIntervalSince1970: seconds), level: parts[1], message: parts[2])
}

let lines = ["0;INFO;indul", "86400;HIBA;nincs hálózat", "rossz sor", "90000;HIBA;időtúllépés"]
let entries = lines.compactMap(parse)

var counts: [String: Int] = [:]
for entry in entries {
    counts[entry.level, default: 0] += 1
}

let errors = entries.filter { $0.level == "HIBA" }.sorted { $0.date < $1.date }
if let first = errors.first {
    let hours = first.date.timeIntervalSince1970 / 3600
    print("Első hiba: \(first.message), \(hours) óra")
}
for level in counts.keys.sorted() {
    print("\(level): \(counts[level] ?? 0)")
}
```

A kimenete:

```
Első hiba: nincs hálózat, 24.0 óra
HIBA: 2
INFO: 1
```

### Hogyan kötsz be egy függvényt

| Mit kötsz be | Hogyan | Egy hívás ára |
| --- | --- | --- |
| Foundation vagy más keretrendszer | Egy generátor az SDK gépi leírásából írja meg a kötéseket | 3–6 ns |
| Saját típus minden tagja | Makró vagy build-bővítmény a saját forráskódodból | Mint az előző sorban |
| Egyetlen saját függvény | Egy sor a gazdaalkalmazásban | kb. 70 ns |
| C-függvény | A Swift fordító Swift-függvényként importálja, onnantól a fenti utak érvényesek | Az úttól függ |

Saját mérés; egy közvetlen Swift-hívás 1 ns. Ilyen olcsó csak akkor marad, ha a kötés a VM típusos rekeszeiből olvas: címkézett értékek tömbjén át 255 ns volt.

Az egysoros bekötés a gazdaalkalmazásban, kipróbált kóddal:

```swift
func spawn(name: String, level: Int) -> Int { name.count * level }

let host = ScriptHost()

// Saját Swift-függvény
host.register("spawn(name:level:)", spawn)

// Foundation
host.register("Date.init(timeIntervalSince1970:)",
              Date.init(timeIntervalSince1970:))

// C-függvény
host.register("hypot") { (x: Double, y: Double) in hypot(x, y) }
```

### Mennyi érhető el a Foundationből

A próbagenerátorom 10 231 nyilvános, nem elavult tagból 8 270-hez (81%) készített olyan kötést, amelyet a fordító elfogadott. Egy külön megírt második generátor ugyanilyen arányt adott. Futás közben csak néhányat próbáltam ki, és a darabszám szépít is: a SwiftScriptben [a kötések 54%-a egyszerű állandó volt](https://github.com/Cocoanetics/SwiftScript/issues/7).

| Ami nem megy magától | Megoldás |
| --- | --- |
| Generikus függvények, köztük a `JSONEncoder.encode` | Kötés előre megadott típusokra; a `Codable`-höz kézzel írt illesztő |
| Closure-t váró függvények | Függvénytípusonként egy illesztő, amely visszahív a VM-be |
| `async` függvények, például a `URLSession` egy része | A VM felfüggesztése, majd folytatása |
| Változó argumentumszámú C-függvények, például a `printf` | [A Swift ezeket nem importálja](https://github.com/swiftlang/swift/blob/main/docs/HowSwiftImportsCAPIs.md), rövid burkoló kell hozzájuk |

Első készletnek a `String`, `Date`, `Calendar`, `URL`, `FileManager` és a formázók ajánlottak. Ezek closure és `async` nélkül is nagyrészt elérhetők.

### Méret

A teljes készlet 0,9 MB gépi kód. A Swift azonban [a nem használt nyilvános kódot is megtartja](https://forums.swift.org/t/why-public-symbols-are-always-no-dead-strip/47264): egy csak `URL`-t és `Date`-et használó próbaalkalmazás 766 KB lett, a nem hivatalos `-internalize-at-link` kapcsolóval 188 KB.

A kötéseket ezért témánként külön modulba tenném. A gazdaalkalmazás így azt is modulonként szabályozhatja, melyik szkript mihez fér hozzá.

## Teljesítmény

A Swifty optimalizált kóddal várhatóan gyorsabb lesz a Luánál, a natív Swiftet viszont nem éri utol. Négy próbaprogramot mértem a javasolt VM kis, kézzel írt változatán.

![Az optimalizált VM 2,7–5,1-szer gyorsabb a Luánál, a natív Swift 14–69-szer](kepek/sebesseg.png)

Az optimalizálás nélküli bájtkód a Lua sebességének 1–1,9-szeresét érte el. Négyből három programnál az előny nagyobb részét az optimalizáló adta, nem maga a VM.

### Mit jelent ez a gyakorlatban

- **Játéklogika:** 1000 részecske egy lépése 0,017 ms volt optimalizált kóddal. Ez egy 60 Hz-es képkocka idejének ezredrésze.
- **Szótár:** itt nincs előny. Szöveges kulcsoknál már a natív Swift `Dictionary` is kb. 20%-kal lassabb volt a Lua táblájánál.
- **Nehéz számítás:** képfeldolgozást vagy fizikát natív Swift-függvényben érdemes hagyni, és a szkriptből hívni.

### Mennyire megbízható ez a becslés

A mért bájtkódot kézzel írtam, tehát azt mutatja, mit érhet el egy jó fordító. Az ismételt futások között legfeljebb 25% volt az eltérés. Lépésszámláló nem volt benne: a WasmKitben ez [7%-ot vitt el, `switch`-alapú kiosztásnál 20%-ot](https://github.com/swiftwasm/WasmKit/pull/504).

iPhone-on és Apple-processzoros Macen nem mértem. Az irányt megerősíti a szintén típusos daslang: értelmezője a [szerző mérésében](https://github.com/borisbat/dasProfile) egy M1 Maxon átlagosan 4,7-szer gyorsabb volt a Lua 5.5.1-nél.

## Ütemterv, kockázatok, eldöntendő kérdések

Először a nyelvleírást és a prototípust érdemes elkészíteni, mert ott dől el, tartható-e a részhalmaz-ígéret. A második lépés végén parancssorból futtatható Swiftyt és példaszkripteket kapsz.

![A második lépés a prototípus; minden lépés végén mérhető kapu dönt](kepek/utemterv.png)

Amíg egy kapu nem teljesül, a következő lépés nem indul. Az első négy lépés ezen a gépen is elvégezhető.

**A JIT külön ág:** a 4. lépés után indulhat, és nem függ az iOS-kiadástól. Akkor kész, ha minden teszt ugyanazt adja a VM-ben és a JIT-ben, és négyből három próbaprogram legalább háromszor gyorsabb az optimalizált bájtkódnál. A háromszoros érték kitűzött cél, nem mérés.

### Kockázatok

| Kockázat | Ellenszer | Hol derül ki |
| --- | --- | --- |
| A Swifty mást fogad el vagy mást számol, mint a `swiftc`. Egy 2025-ös vizsgálat [magában a Swift fordítóban is 13 hibát talált](https://kyledewey.github.io/icst25.pdf) | Szűk nyelv; véletlenszerűen előállított programok futtatása mindkét fordítón | 2. kapu |
| A Paper Plane vagy más projekt közben eléri ugyanezt | A prototípus után újra megnézni, érdemes-e folytatni | 2. kapu |
| A natív kötések megnövelik az alkalmazást | Csak a szkriptek által használt függvények kötése kerüljön be | 3. kapu |
| Az optimalizáló megváltoztatja a program eredményét | Minden teszt fusson optimalizálva és anélkül is | 4. kapu |
| Az Apple a szkriptet tiltott letöltött kódnak tekinti | Az első kiadás csak beépített szkriptet futtasson, letöltés nélkül | 5. kapu |
| Egy új Swift-verzió másképp fordít | A tesztkészlet minden új Swift-verzióval lefut | Folyamatosan |

### Eldöntendő kérdések

| Kérdés | Javaslatom | Indok |
| --- | --- | --- |
| Saját motor készüljön, vagy a Paper Plane-re épüljön? | Saját motor | A Paper Plane iOS 26-ot kér, és a szerzője dönt az irányáról |
| Lehet-e C-ben a VM belső ciklusa? | Igen, kb. 1000–2000 sor | Tiszta Swiftben a Debug build használhatatlanul lassú |
| Elérhet-e egy függvény felső szintű `var` változót? | Nem | Swift 6 módban hiba; engedni csak a [`MainActor` alapbeállítással](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0466-control-default-actor-isolation.md) lehetne |
| Kell-e korutin? | Az első változatban nem | A VM két utasítás között felfüggeszthető, de ugyanaz a szkript natívan csak `async` kóddal vagy külön szálon várhatna |
| Mi a legrégebbi támogatott rendszer? | macOS 13, iOS 16, Swift 5.9 | Így ezen a gépen is fejleszthető |
| Mi legyen a nyilvános név? | Ne Swifty | A nevet [egy Swift-fejlesztőeszköz](https://apps.apple.com/us/app/swifty-compiler-swift-ide/id1544749600) már használja, a „Swift” pedig [az Apple védjegye](https://www.apple.com/legal/intellectual-property/trademark/appletmlist.html) |

## Források és a mérések korlátai

A tények mellett közvetlen hivatkozás áll. Itt a legfontosabb kiindulópontok vannak témánként, 2026. december 27-i állapot szerint.

- **Apple:** [App Review-irányelvek](https://developer.apple.com/app-store/review/guidelines/), [fejlesztői szerződés](https://developer.apple.com/support/terms/apple-developer-program-license-agreement/#b331), [SDK-követelmények](https://developer.apple.com/app-store/submitting/)
- **Swift:** [a típusellenőrző működése](https://github.com/swiftlang/swift/blob/main/docs/TypeChecker.md), [C-függvények importálása](https://github.com/swiftlang/swift/blob/main/docs/HowSwiftImportsCAPIs.md), [az Embedded Swift részhalmaza](https://docs.swift.org/embedded/documentation/embedded/languagesubset)
- **Gravity:** [a forrás a vizsgált állapotban](https://github.com/marcobambini/gravity/tree/fd28a73)
- **VM-tervezés:** [a Lua 5.0 felépítése](https://www.lua.org/doc/jucs05.pdf), [WasmKit 0.4.0](https://katei.dev/blog/2026/09/18/wasmkit-0-4-0/), [a Hermes optimalizálásai](https://speakerdeck.com/tmikov2023/optimizing-with-static-hermes-chain-react-2024)
- **Hasonló projektek:** [Paper Plane](https://github.com/guseducampos/paper-plane), [SwiftScript](https://github.com/Cocoanetics/SwiftScript), [Subrust](https://github.com/orbitalhigh/subrust), [Yaegi](https://github.com/traefik/yaegi)

A kilenc részletes, angol nyelvű jegyzet a projektmappa `research_notes` könyvtárában van. Mellettük a `meresek` mappa `futtat.sh` parancsa megismétli a saját méréseket.

### Amit nem ellenőriztem

- Minden saját futtatás Swift 5.9.2-vel, Intel gépen készült. Swift 6-on és Apple-processzoron nem próbáltam ki semmit.
- iPhone-on nem mértem, és App Store-beküldés sem történt.
- A Gravityt és a hasonló projekteket nem futtattam; a róluk szóló állítások a dokumentációjukból és a forrásukból származnak.
- A generált Foundation-kötések többségét csak lefordítottam, nem futtattam.
