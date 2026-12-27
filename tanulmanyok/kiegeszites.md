# Swifty: protokollok, osztályok és teljes Embedded Swift

*2026. december 27-i mentés. Az elsődleges, szerkeszthető példány: [Claude Docs](https://claude.ai/artifact/883MDws2EB1VjX2PUy7LXh)*

Az [alaptanulmány](alaptanulmany.md) egy Lua-szintű Swiftyt ír le, saját protokollok és osztályok nélkül. Itt az áll, mi kell ahhoz, hogy a nyelv ezeket és az Embedded Swift teljes készletét is tudja.

## Összefoglaló

A protokollok, a kompozíció és az osztályok beférnek a Swiftybe, és a sebességelőny is megmarad. A teljes Embedded Swiftet viszont nem érdemes saját fordítóval megírni: az a hivatalos `swiftc` dolga maradjon.

| Kérés | Eredmény |
| --- | --- |
| Protokollok és kompozíció | Igen, elsőként. Egy hívásfajtával bővül a VM |
| Osztályok | Igen: egyszeres öröklés, `override`, `deinit`, `weak`. Natív osztályból csak kijelölt esetben |
| Generikus kód | Függvények és típusok igen, társított típusok egyelőre nem |
| Teljes Embedded Swift | Csak a `swiftc` és WebAssembly útján, később, külön kiegészítésként |
| Sebesség | Egy osztályhívás a próba-VM-ben 2,4-szer gyorsabb, mint a Luában (saját mérés, Intel Mac) |
| Többletmunka | 5–9 ezer sor a 6–8 ezer soros prototípushoz (becslés) |

Javaslatom: a prototípus maradjon a kis nyelvnél, de az objektumok helyét már most készítsük elő benne. A protokollok és az osztályok a következő két lépésben jöjjenek.

## Mi a teljes Embedded Swift

Az Embedded Swift szinte a teljes Swift nyelv, csak a futtatókörnyezete kicsi. A fordítónak ugyanazt kell tudnia, ezért saját fordítóval a „teljes készlet” nem egyszerűbb cél, mint maga a Swift.

A legfrissebb kiadás a [6.4.4](https://github.com/swiftlang/swift/releases), a mód itt is [kísérleti kapcsoló](https://docs.swift.org/embedded/documentation/embedded/introduction). Az alábbi elemek nagy részét 60 kis programmal ki is próbáltam a 6.3.3-as, a 6.4.4-es és egy fejlesztői fordítóval.

| Elem | Swift 6.4.4 | Swift 6.5 (készül) |
| --- | --- | --- |
| Protokoll, `any P`, `P & Q`, átalakítás konkrét típusra | Megy (minden protokollra [6.4 óta](https://swift.org/blog/embedded-swift-improvements-coming-in-swift-6.4/)) | Megy |
| Osztály, öröklés, `override`, `deinit` | Megy | Megy |
| `weak`, `unowned` | Fordítási hiba | [64 biten megy](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/weak-unowned.swift) |
| Generikus függvény és típus, társított típus | Megy, mindig a konkrét típusra fordítva | Megy |
| `throws`, `defer`, `~Copyable`, `Span`, mutatók | Megy | Megy |
| `async`, `Task`, `actor` | [Részben, kísérletileg](https://docs.swift.org/embedded/documentation/embedded/status) | Részben, kísérletileg |
| Key path | Hiba a próbáimban | [Megy](https://github.com/swiftlang/swift/blob/release/6.5.x/CHANGELOG.md) |
| Átalakítás protokollra (`as? any P`), generikus metódus `any P` értéken | [Szándékosan nincs](https://docs.swift.org/embedded/documentation/embedded/existentials) | Szándékosan nincs |
| `Mirror`, `Codable`, `Regex` | Nincs | Nincs |
| Struct vagy tömb kiírása `print`-tel | Nincs | Nincs |
| `import Foundation` | Nincs | [Forrásból építhető](https://github.com/swiftlang/swift-foundation/blob/release/6.5.x/Package.swift), [`JSONEncoder` nélkül](https://github.com/swiftlang/swift-foundation/blob/release/6.5.x/Sources/FoundationEssentials/JSON/JSONEncoder.swift) |

### Miért ne ez a mód legyen a mérce

A kérésed két része itt ütközik: a Swifty fő előnye a natív Foundation, az Embedded mód viszont nem látja az Apple Foundation-jét. A 6.5-höz készülő változat is külön másolat, amelynek a `Date` típusa nem azonos a gazdaalkalmazáséval.

Ezért a „teljes Embedded Swift” itt a **nyelvi elemeit** jelenti, és a mérce a rendes Swift marad. A Swifty így többet is tudhat: kiírhat tömböt, használhat `weak` hivatkozást és Foundationt.

## Protokollok és kompozíció

A protokollokat és a kompozíciót érdemes elsőként felvenni: sokat adnak, és a VM-ben csak egy új hívásfajtát igényelnek. A kompozíció kétféle, és mindkettő kell: protokollok összefűzése (`Drawable & Damageable`), illetve egy típus felépítése más típusokból.

Ez a minta mindkettőt használja. Swift 5.9.2-vel és 6.3-mal, Swift 6 módban is lefut:

```swift
protocol Drawable {
    func draw() -> String
}

protocol Damageable {
    var health: Int { get set }
    mutating func takeDamage(_ amount: Int)
}

extension Damageable {
    mutating func takeDamage(_ amount: Int) {
        health = max(0, health - amount)
    }
}

// Protokollok kompozíciója
typealias Enemy = Drawable & Damageable

struct Goblin: Enemy {
    var health = 40
    func draw() -> String { "goblin \(health)" }
}

// Típusok kompozíciója: a sárkánynak van páncélja
struct Armor {
    var strength: Int
    func reduce(_ amount: Int) -> Int { max(0, amount - strength) }
}

struct Dragon: Enemy {
    var health = 200
    var armor = Armor(strength: 20)
    func draw() -> String { "sárkány \(health)" }
    mutating func takeDamage(_ amount: Int) {
        health = max(0, health - armor.reduce(amount))
    }
}

var enemies: [any Enemy] = [Goblin(), Dragon()]
for i in enemies.indices {
    enemies[i].takeDamage(30)
}
for enemy in enemies {
    print(enemy.draw())
}
```

A kimenete:

```
goblin 10
sárkány 190
```

### Működés a VM-ben

- **Metódustábla:** a fordító minden típus–protokoll párhoz készít egy táblát, amely megmondja, melyik követelményt melyik függvény teljesíti.
- **`any P` érték:** két rekesz, az egyik az érték, a másik a tábla címe. Egy rekesznél nagyobb struct külön memóriába kerül, és másoláskor megtartja az értékszemantikáját.
- **`P & Q` érték:** ugyanez, protokollonként egy táblával.
- **Ismert típus:** ha a fordító látja a konkrét típust, közvetlen hívást ír, tábla nélkül.

### Szabályok, amelyeket pontosan követni kell

Mindegyiket kis programmal ellenőriztem. A meglepőbbeknél a szabály betartása mellett figyelmeztetést is adnék.

| Helyzet | Mit csinál a Swift |
| --- | --- |
| A metódus csak a protokoll bővítményében szerepel, követelményként nem | `any P` értéken mindig a bővítmény változata fut, akkor is, ha a típusnak van sajátja |
| Az ősosztály az alapértelmezett megvalósítást örökli, az alosztály sajátot ír | Protokollon át az alapértelmezett fut, közvetlenül hívva az alosztályé |
| Struct `any P` változóban, másolás után módosítva | Csak a másolat változik; osztálynál mindkettő |
| Több azonos nevű függvény illik a hívásra | A konkrét típusú nyer, `any P` értéknél viszont az `any` változat |

## Osztályok

Az osztály a VM-en belül olcsó, a natív osztályból való öröklés viszont drága. Ezért a szkript saját osztályait teljes egészében támogatnám, natív osztályból pedig csak az alkalmazás által kijelöltekből lehetne örökölni.

Ez a minta öröklést, felülírást, `weak` hivatkozást és `deinit`-et használ:

```swift
class Entity {
    let name: String
    weak var parent: Entity?
    private var children: [Entity] = []

    init(name: String) { self.name = name }
    deinit { print("\(name) törölve") }

    func add(_ child: Entity) {
        child.parent = self
        children.append(child)
    }

    func update() -> String { "\(name) áll" }

    func updateAll() {
        print(update())
        for child in children { child.updateAll() }
    }
}

final class Turret: Entity {
    override func update() -> String {
        "\(name) forog, hordozója: \(parent?.name ?? "nincs")"
    }
}

func run() {
    let tank = Entity(name: "tank")
    tank.add(Turret(name: "torony"))
    tank.updateAll()
}
run()
```

A kimenete Swift 5.9.2-vel és 6.3-mal:

```
tank áll
torony forog, hordozója: tank
tank törölve
torony törölve
```

A 6.4.4 Embedded módja ezt a programot a `weak` miatt elutasítja, a Swifty viszont futtathatná.

### Működés a VM-ben

- **Objektum:** kétszavas fejléc (típus és hivatkozásszámláló), utána a mezők fix helyen.
- **Felülírható metódus:** a hívás az osztály táblájának egy előre ismert sorára mutat. Ha a szkriptben senki sem írja felül, közvetlen hívás lesz belőle.
- **Felszabadítás:** hivatkozásszámlálással, mint a Swiftben. A számláló nem atomi, mert egy VM egy szálhoz tartozik.
- **`weak`:** a `deinit` kezdetétől `nil`-t ad. Csak annak az objektumnak van külön ára, amelyre gyenge hivatkozás mutat.

### Szabályok a szkriptíróknak

- **Kör esetén szivárgás van, ahogy a Swiftben.** Két egymásra erősen hivatkozó objektum addig nem törlődik, amíg az egyik hivatkozást ki nem ürítik. Ezt kerüli el a `weak`. Fejlesztés közben a VM bezáráskor kiírhatja a megmaradt objektumokat.
- **A `deinit` pontos pillanata nem ígérhető.** Két objektum törlési sorrendje a saját próbámban is eltért a `-Onone` és az `-O` fordítás között. A [Swift fordítócsapata](https://forums.swift.org/t/what-is-the-current-status-of-lexical-lifetimes/76587) szerint sem garantált; a VM a blokk végén engedné el az objektumot.
- **Az ősosztály `init`-je a leszármazott felülírt metódusát hívja.** Ez helyes Swift-viselkedés, de meglepő lehet.

### Natív osztályok és protokollok

Natív objektumot használni egyszerű, natív típust futás közben létrehozni nem. Tisztán Swiftes protokollnak egy szkripttípus futás közben nem tud támogatott módon megfelelni. `@objc` protokollnál az Objective-C futtatókörnyezettel ez lehetséges, de az App Store-kockázat miatt nem javaslom.

| Igény | Megoldás |
| --- | --- |
| Natív objektum tárolása, metódusának hívása | Hivatkozás és kötés, mint az alaptanulmányban |
| Szkripttípus natív protokoll helyén, például delegate | Előre lefordított közvetítő típus, amely a VM-be hív; így dolgozik a [Bitrig](https://bitrig.com/blog/swift-interpreter) is |
| Öröklés natív osztályból | Előre lefordított közvetítő alosztály, kijelölt osztályokhoz; hasonló a C#-os [ILRuntime](https://ourpalm.github.io/ILRuntime/public/v1/guide/cross-domain.html) megoldása |
| Osztály létrehozása futás közben az Objective-C futtatókörnyezettel | Kerülendő |

Az utolsó sort kipróbáltam. Ha a natív metódus nem `dynamic`, a lefordított Swift-kód hibajelzés nélkül az eredeti metódust hívta a felülírt helyett.

## Generikus kód

Az egyszerű generikus függvény és típus kell a protokollok mellé, a bonyolult változatok nem. A szkriptfordító minden használt típushoz külön bájtkódot készít, ahogy az Embedded Swift is; így a hívásnak nincs külön ára.

A minta `best` függvénye a bővítés első lépésébe való, a `Stack` típusa a másodikba:

```swift
struct Stack<Element> {
    private var items: [Element] = []
    var isEmpty: Bool { items.isEmpty }
    mutating func push(_ item: Element) { items.append(item) }
    mutating func pop() -> Element? { items.popLast() }
}

protocol Scored {
    var score: Int { get }
}

struct Player: Scored {
    let name: String
    let score: Int
}

func best<T: Scored>(_ list: [T]) -> T? {
    var winner: T?
    for item in list where item.score > (winner?.score ?? Int.min) {
        winner = item
    }
    return winner
}

var history = Stack<String>()
history.push("menü")
history.push("pálya")
print(history.pop() ?? "üres", history.isEmpty)
print(best([Player(name: "Anna", score: 12), Player(name: "Bence", score: 30)])?.name ?? "senki")
```

A kimenete:

```
pálya false
Bence
```

| Elem | Javaslat | Indok |
| --- | --- | --- |
| `func f<T: P>`, `some P` paraméter | Bővítés 1. lépése | A legtöbb hasznos kód ennyit használ |
| `struct Stack<Element>` | Bővítés 2. lépése | Saját tárolókhoz kell |
| `any P` átadása generikus függvénynek | Bővítés 2. lépése | Egy általános, táblán át hívó változat kell hozzá |
| Társított típus (`associatedtype`), `where` | Egyelőre kimarad | Itt ugrik meg a típusellenőrző munkája |
| Feltételes megfelelés (`extension Array: P where …`) | Egyelőre kimarad | A beépített `Equatable` és `Hashable` tömbökre így is megoldható |
| Paramétercsomag, önmagát bővítő generikus típus | Kimarad | Nagy munka, szkriptben alig fordul elő |

A külön bájtkód növeli a méretet, ha egy függvényt sok típussal használnak. Ezért érdemes a fordítóba korlátot és mérést tenni.

## A többi Embedded Swift-elem

A fennmaradó elemek közül a `throws` és a `defer` az alaptanulmány szerint már az első változat része. A párhuzamosság és a mutatók egy beágyazott szkriptben keveset adnak a munkájukhoz képest.

| Elem | Mi kell hozzá a VM-ben | Javaslat |
| --- | --- | --- |
| `throws`, `try`, `do`–`catch`, `defer` | Hibajelzés a függvény visszatérésekor, takarító kódrészek | Már az alapnyelvben |
| Property wrapper, `lazy`, `didSet` | Fordítási átalakítás, új utasítás nélkül | Igény szerint |
| `async`, `await`, `Task` | A hívási verem elmentése és folytatása; feladatsor a gazdaalkalmazásban | Később: ez adja majd a korutin szerepét is |
| `actor`, `@MainActor`, `Sendable` | A szálhatárok fordítási ellenőrzése | Kimarad; egy VM egy szálon fusson |
| Key path (`\.name`) | Kis leíró objektum, vagy átírás closure-re | Csak a closure-re átírható alak |
| `~Copyable`, `Span`, `InlineArray` | A tulajdonlás ellenőrzése a fordítóban | Kimarad; sebességre készült, a VM-ben nem hoz sokat |
| `UnsafePointer`, C-struktúrák | A VM nem tudná megvédeni a gazdaalkalmazás memóriáját | Kimarad; helyette kötés |
| Saját makrók | Az Apple külön programként futtatja őket fordításkor | Kimarad |
| `@section`, volatile elérés | Mikrovezérlőkhöz való | Értelmetlen egy alkalmazásban |

Ahol „kimarad” áll, ott a fordító érthető hibát ad. A részhalmaz-ígéret így nem sérül: a szkript csak kevesebbet használhat, mást sosem jelenthet.

## Két út a teljes készlethez

A teljes Embedded Swiftet ma csak a hivatalos `swiftc` adja meg, a saját fordító a kiválasztott elemeket. A saját utat javaslom alapnak, a `swiftc`-t később, külön kiegészítésnek.

![Két út a szkript futtatásához](kepek/ket-ut.png)

A második úton a szkript [WebAssembly-modullá](https://www.swift.org/documentation/articles/wasm-getting-started.html) fordul, amelyet az alkalmazásban egy értelmező futtat, például a [WasmKit](https://github.com/swiftwasm/WasmKit). Natív gépi kód ilyenkor sem keletkezik a telefonon.

| Szempont | Saját fordító és VM | `swiftc` és WebAssembly |
| --- | --- | --- |
| Protokoll, osztály, generikus kód | Lépésenként kell megírni | Azonnal kész |
| `weak` | Megírható | A 6.4-ben nincs, a 6.5-ben is csak 64 biten |
| Szkript szerkesztése a telefonon | Megy | Nem megy; egy kísérletben a beépített fordító [145 MB, az SDK 193 MB](https://github.com/AttilaTheFun/playground/blob/main/docs/playground.md) |
| Natív objektumok átadása | Közvetlen hivatkozás | Sorszám és generált illesztő |
| Legkisebb iOS | Szabadon választható | A mai WasmKitnél [iOS 18](https://github.com/swiftwasm/WasmKit) |
| Függés | Nincs | Egymáshoz illő fordító és SDK, kísérleti kapcsoló |

### Sebesség az alaptanulmány próbáin

Itt a WebAssembly nem hozott előnyt: a régi, a gépemen futtatható WasmKit nagyjából a Lua szintjén volt.

| Próba | Próba-VM | Lua 5.5 | WebAssembly |
| --- | --- | --- | --- |
| Rekurzív Fibonacci | 51 ms | 161 ms | 180 ms |
| Számoló ciklus | 116 ms | 313 ms | 436 ms |
| Prímszita | 30 ms | 103 ms | 144 ms |
| Részecskék | 35 ms | 176 ms | 98 ms |

A WasmKit 0.4.0 a szerzője szerint [kétszer gyorsabb](https://katei.dev/blog/2026/09/18/wasmkit-0-4-0/) a 0.3.1-nél, tehát egy friss változat jobb lehet. Ezt új gépen kell megmérni.

### Mire jó mégis a második út

- **Tesztelésre csak kiegészítésként.** Az elsődleges összevetés a rendes, natív fordítással történjen. Az Embedded módban nincs weak, a print egyetlen értéket ír ki, és az Int itt 32 bites, ezért nem minden szkript fut le rajta.
- **Nagy, kész modulokra később.** Olyan kódhoz, amelyet a fejlesztő ír, és a felhasználó nem szerkeszt.

Az App Store szempontjából egyik út sem biztosabb a másiknál. A letöltött WebAssembly-frissítésekre a [Patch](https://patchrelease.com/blog/what-apple-allows-ota-updates) saját közlése szerint sincs még igazolt Apple-döntés; a csomagban szállított modul a kisebb kockázat.

## Teljesítmény

A protokollok és az osztályok nem veszik el a sebességelőnyt: egy osztályhívás a próba-VM-ben 2,4-szer gyorsabb volt, mint a megfelelő metódushívás a Luában. A közvetlen híváshoz képest viszont nagyjából kétszeres az áruk.

![Egy osztályhívás a próba-VM-ben 25 ns, a Luában 62 ns](kepek/hivas-ara.png)

A próba-VM bájtkódját kézzel írtam, tehát egy jó fordító elérhető eredményét mutatja. Az ábrán a hivatkozásszámlálás nélküli változat látható; számlálással az osztályhívás 28 ns, a protokollhívás 25 ns volt. A natív osztályhívás nagyobb ára részben az atomi referenciaszámlálásból jön: ezt kikapcsolva 11 ns-ra csökkent.

### Objektumok létrehozása

| Változat | Egy objektum létrehozása, bejárása és törlése |
| --- | --- |
| Próba-VM saját memóriafoglalóval | 54 ns |
| Próba-VM a rendszer `malloc` hívásával | 164 ns |
| Natív Swift | 163 ns |
| WebAssembly, WasmKit 0.1.6 | 313 ns |
| Lua 5.5 | 357 ns |

Itt a saját memóriafoglaló hozza a háromszoros gyorsulást, ezért már az első osztályokat tudó változatba betenném.

### Mit jelent ez a fordítónak

- **Ismert típusnál közvetlen hívás.** A szkript egésze ismert fordításkor, ezért a felül nem írt metódusokhoz nem kell tábla.
- **Generikus kód konkrét típusra fordítva.** Így a hívás ára 22 helyett 11 ns, beépítve 8 ns.
- **Kis zárt típuskészletnél `enum`.** Ez a VM-ben csak kicsit gyorsabb a protokollnál, natívan, beépítve viszont hatszor.

## Többletmunka, ütemterv, kockázatok

A javasolt bővítés nagyjából megduplázza a prototípus kódját: a 6–8 ezer sorhoz 5–9 ezer sor jön, a tesztek és a natív közvetítő típusok nélkül. A számok becslések, hasonló projektek fájlméreteiből.

| Csomag | Új kód | Becslés biztonsága | Javaslat |
| --- | --- | --- | --- |
| Protokollok, kompozíció, `any P`, osztályok, `weak` | 3100–5300 sor | Közepes | Igen |
| Generikus függvények, `some P` | 900–1600 sor | Közepes | Igen |
| Generikus struct, enum, class | 900–1800 sor | Közepes vagy gyenge | Igen, utolsónak |
| Társított típusok, `where` | 3000–6000 sor | Gyenge | Később, ha tényleg kell |
| Minden további | 5000–15 000 sor vagy több | Nagyon gyenge | Nem; erre való a `swiftc`-út |

A társított típusoknál azért ugrik meg a munka, mert a korlátozás nélküli szabályrendszer [eldönthetetlen](https://forums.swift.org/t/swift-type-checking-is-undecidable/39024), tehát szűkíteni kell. A `Sequence`, az `Equatable` és a `Hashable` ezért maradjon beépített.

A legközelebbi elődnél, a Paper Plane-nél is itt vannak a határok. A saját protokollokat ismeri, de [a kompozíciót és a társított típust elutasítja](https://github.com/guseducampos/paper-plane/blob/main/Sources/EngineResolve/EngineResolve.md), az osztályoknál pedig nincs öröklés és `weak`.

### Hol kerüljön az ütemtervbe

Az alaptanulmány öt lépése marad, a bővítés a prototípus után jön. Három dolgot azonban már a prototípusban elő kell készíteni, mert később drága átírni.

| Mikor | Mi készül el | Kapu |
| --- | --- | --- |
| Prototípus (2. lépés) | Objektumfejléc típusmutatóval, táblán át hívó utasítás helye, hivatkozásszámlálás | Az alaptanulmány kapuja |
| Bővítés 1. | Protokollok, kompozíció, `final` osztályok, `weak`, generikus függvények | A protokollos minta ugyanazt írja ki, mint a `swiftc`-vel |
| Bővítés 2. | Öröklés, `override`, `super`, generikus típusok | Az osztályos és a generikus minta is egyezik |
| Natív híd (3. lépés) | Közvetítő típusok protokollokhoz és kijelölt osztályokhoz | Egy szkriptben írt delegate natív kódból hívható |
| Később, külön | A `swiftc`–WebAssembly út | Új Macen és iPhone-on megmért haszon |

### Kockázatok

| Kockázat | Ellenszer |
| --- | --- |
| A fordító csendben más metódust választ, mint a `swiftc` | Kétes esetben hibaüzenet; a Swift [nyílt tesztkészletéből](https://github.com/swiftlang/swift/tree/main/test) átvett esetek |
| Szivárgás a szkript és az alkalmazás közti körben | A natív oldal érvényteleníthető hivatkozást tart; a VM bezárása mindet elengedi |
| Natív kód rossz szálról hívja a szkriptet | Egy VM egy szálhoz tartozik; a közvetítő ellenőrzi, és érthető hibával leáll |
| A bővítés elhúzza a prototípust | A prototípus a protokollok nélkül is lezárható |

### Eldöntendő kérdések

| Kérdés | Javaslatom | Indok |
| --- | --- | --- |
| Bekerüljenek-e protokollok és osztályok? | Igen, a prototípus után | A VM-ben olcsók, és a szkript így közelebb áll a szokásos Swift-kódhoz |
| Kell-e a teljes Embedded Swift a saját fordítóba? | Nem | A maradék munka nagyobb lehet, mint az egész addigi nyelv |
| Lehessen-e natív osztályból örökölni? | Csak kijelölt osztályokból | Mindegyikhez előre lefordított közvetítő kell |
| Kell-e a WebAssembly-út az első kiadásba? | Nem, legfeljebb kiegészítő teszteléshez | A mai WasmKittel iOS 18 kell hozzá, és a telefonon nem fordítható vele szkript |

## Források és a mérések korlátai

A tények mellett közvetlen hivatkozás áll, 2026. december 27-i állapot szerint. A legfontosabb kiindulópontok:

- **Embedded Swift:** [támogatott elemek](https://docs.swift.org/embedded/documentation/embedded/status), [a 6.4 újdonságai](https://swift.org/blog/embedded-swift-improvements-coming-in-swift-6.4/), [a 6.5 tesztjei](https://github.com/swiftlang/swift/tree/release/6.5.x/test/embedded)
- **Protokollok és osztályok felépítése:** [típusok elrendezése](https://github.com/swiftlang/swift/blob/main/docs/ABI/TypeLayout.rst), [típusleírók](https://github.com/swiftlang/swift/blob/main/docs/ABI/TypeMetadata.rst)
- **Típusellenőrzés:** [a Swift fordítócsapat terve](https://forums.swift.org/t/roadmap-for-improving-the-type-checker/82952)
- **WebAssembly:** [WasmKit](https://github.com/swiftwasm/WasmKit), [Swift SDK-k](https://www.swift.org/documentation/articles/wasm-getting-started.html)

A négy részletes, angol nyelvű jegyzet a projektmappában van, a `research_notes/Protokollok osztályok és Embedded Swift` könyvtárban. A `meresek` mappa `futtat.sh` parancsa megismétli a méréseket, és lefuttatja a mintákat.

### Amit nem ellenőriztem

- A mérések egy Intel i5-7600 processzoros Macen készültek. Apple-processzoron és iPhone-on nem mértem.
- A próba-VM csak a mért utasításokat tudja, fordító nincs hozzá. A minták a hivatalos Swifttel futottak, nem a VM-ben.
- A Swift 6.5 még nem jelent meg; a róla szóló oszlop a fejlesztői ág tesztjeiből és dokumentációjából származik.
- A nyelvi próbák csak a fordítást ellenőrizték, Linux-célra, futtatás nélkül.
- A kódméret-becslések mögött nincs közvetlenül összehasonlítható projekt.
- Az Objective-C-próba csak macOS-en futott, Swift 5.9.2-vel.
