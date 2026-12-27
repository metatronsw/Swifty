# Swifty: átadó a prototípus elkészítéséhez

Swifty (munkanév) egy alkalmazásba beágyazható szkriptnyelv és VM. Tudása a Luáéhoz hasonló, szintaxisa a Swift szigorú részhalmaza. A tanulmányok 2026. december 27-én készültek el. **Motor még nincs**: a `research_notes` mappában csak kutatás és mérőkód van. A következő feladat a működő prototípus, példaszkriptekkel.

A felhasználóval magyarul beszélj, és a neki szánt dokumentumokat is magyarul írd.

## Így kezdj hozzá

1. Olvasd el ezt a fájlt végig, majd az [alaptanulmány](tanulmanyok/alaptanulmany.md) „A Swifty nyelv” és „A VM felépítése” szakaszát.
2. **Kérdezd meg a felhasználót** a „Kérdések a kezdés előtt” rész alapján. A javaslatokat még nem hagyta jóvá.
3. Írd meg a nyelvleírást és a tesztprogramokat (1. lépés), és csak utána a fordítót.

## A felhasználó elvárásai

Ezeket ő mondta ki, ezért kötöttek:

- Ami Swiftyben lefordul és fut, az valódi Swiftben is változtatás nélkül működjön. Saját szintaxis nincs, pontosvessző sincs.
- Annyit tudjon, mint a Lua. Kell `struct`, `enum` és szigorú típusosság.
- Könnyen beágyazható legyen, és bekerülhessen az App Store-ba.
- **Két futtatási mód kell:** VM az App Store-változatba, JIT (gépi kód) a szabadon terjesztett változatba. Az utóbbiban a felhasználók saját szkriptjei futnak gépi kódként.
- Legyen opcionális, előfordított bájtkód. Annak a célja a legnagyobb sebesség.
- Fő előnye a meglévő Swift-könyvtárak, köztük a Foundation natív hívása. C-könyvtár hívása jó, ha van, de nem kötelező.
- A rendszerkönyvtárak hívható függvényei mindig automatikusan legyenek bekötve.
- Meg lehessen tiltani, hogy a felhasználó szkriptje bizonyos dolgokat elérjen, például a közvetlen fájlkezelést a kijelölt területen kívül vagy az `UnsafePointer` típust.
- Előbb tanulmány, utána működő prototípus példakódokkal.

Az első kérés kizárta az öröklést, a kompozíciót és a generikus típusokat. Később külön tanulmányt kért arról, mi lenne, ha lennének protokollok, kompozíció, osztályok és teljes Embedded Swift. **Azt nem mondta, hogy ezek bekerüljenek a prototípusba**, ezért rá kell kérdezni.

## Kérdések a kezdés előtt

Az első négyet a kódolás előtt tedd fel. A többi ráér addig, amíg a munka odaér.

| # | Kérdés | Javaslat | Miért számít |
| --- | --- | --- | --- |
| 1 | Bekerüljenek-e a protokollok és az osztályok a prototípusba? | Nem, utána két külön lépésben. Az objektumok helyét viszont már most elő kell készíteni | Nagyjából megduplázzák a kódot |
| 2 | Lehet-e C-ben a VM belső ciklusa? | Igen, 1000–2000 sor | Tiszta Swiftben a Debug build több mint 200-szor lassabb |
| 3 | Mi a legrégebbi támogatott rendszer? | macOS 13, iOS 16, Swift 5.9 | Ez dönti el, mely nyelvi elemek és eszközök használhatók |
| 4 | Az elemző saját legyen, vagy a `swift-syntax` csomagra épüljön? | Saját elemző; a `swift-syntax` legfeljebb a tesztekben | A `swift-syntax` külső függőség, és kb. 14 MiB processzortípusonként |
| 5 | Saját motor készüljön, vagy a Paper Plane-re épüljön? | Saját motor | A Paper Plane iOS 26-ot kér, és egyetlen szerzője van |
| 6 | Elérhet-e egy függvény felső szintű `var` változót? | Nem | Swift 6 módban hiba |
| 7 | Kell-e korutin? | Az első változatban nem | Natívan csak `async` kóddal lenne ugyanaz a viselkedés |
| 8 | Mi legyen a nyilvános név? | Ne Swifty | A név foglalt, a „Swift” pedig Apple-védjegy |
| 9 | Melyik Foundation-függvényekkel induljon a prototípus? | `Date`, `components(separatedBy:)`, `sqrt` és társaik, kézzel bekötve | A naplófeldolgozó mintához ezek kellenek |
| 10 | Mi lesz az első valódi felhasználás (játék, automatizálás, tanítás)? | – | Ez rangsorolja a könyvtárat, és ettől függ az App Store-kockázat is |
| 11 | Honnan jönnek a szkriptek az App Store-változatban: csomagból, a felhasználótól vagy letöltve? (A szabad változatban a felhasználók írják őket, ez eldőlt.) | Az első kiadásban csak csomagból | A letöltött kód az App Review fő kockázata |
| 12 | Milyen licenccel legyen nyilvános a tároló? | – | Most nincs licencfájl. Átvett kódnál (MIT, Apache-2.0) a szerzői jogi szöveget is mellékelni kell |
| 13 | Milyen rendszereken fusson a szabad változat? | Először csak macOS-en, Intel és Apple processzoron | A JIT és a natív könyvtárak rendszerenként külön munkát adnak |
| 14 | Épülhet-e a JIT a MIR könyvtárra? | Igen, MIT-licencű | Saját gépikód-generátor processzoronként több ezer sor |
| 15 | Jó-e a „Mit érhet el a szkript” táblázat alapállapota, és ki adja meg az engedélyt: az alkalmazás vagy a felhasználó? | A táblázat szerint; az alkalmazás sorolja fel, a felhasználó szkriptenként hagyja jóvá | A megosztott szkript idegen kód |

## A legfontosabb szabály

**Amit a Swifty elfogad, azt a `swiftc` is lefordítja, és ugyanazt az eredményt adja.** Fordítva ez nem kötelező: a Swifty elutasíthat érvényes Swift-kódot.

- **Kétes esetben adj hibát.** Ha nem biztos, hogy ugyanazt a függvényt vagy típust választanád, mint a `swiftc`, utasítsd el a kódot érthető üzenettel.
- **Minden tesztprogram mindkét fordítón fusson le.** A kimenetüknek egyeznie kell. Az elutasított programokat is teszteld.
- **Az ígéret mindig egy adott Swift-verzióra szól.** Írd le, melyikkel teszteltél.

Ezek a szigorítások csendes eltéréseket zárnak ki:

1. Függvény nem nyúlhat felső szintű `var` változóhoz.
2. Egész és tizedes literál nem keverhető egy kifejezésben. Swiftben `1 / 2 * 3.0` értéke 1,5, egy naiv fordítóban 0.
3. Két azonos nevű függvény nem térhet el csak a paraméterek típusában.
4. Kifejezés után az új sor nem kezdődhet `(`, `[` vagy `{` jellel.
5. Az elkapott változó átfedő módosítása leállítja a szkriptet.
6. Változó nem olvasható a deklarációja előtt. Swift 5.9 még engedi, és 0-t ad.

A típuskövetkeztetésnél a kevert literálok és a típus szerinti túlterhelés a fő csapda. A biztonságos szabályok listája a [swift_subset.md](research_notes/Swift%20szintaxisú%20beágyazható%20szkriptnyelv/swift_subset.md) 6. szakaszában van, a nyelvtani buktatóké a 4., a futásidejű viselkedésé az 5. szakaszban.

Amit pontosan kell követni:

| Eset | Swift |
| --- | --- |
| `-7 / 2`, `-7 % 3` | -3, -1 |
| Egész túlcsordulás, túlindexelés, `4...0` | Leállás; a VM-ben csak a szkript áll le, a gazda hibát kap |
| Szótár bejárása | Futásonként más sorrend, ezért a teszt rendezett kimenetet hasonlítson |
| `==` két struct között | Csak `Equatable` mellett |
| Szóköz az operátorok körül (`a -b`) | Hiba; a szóközszabály is a nyelv része |
| `"👨‍👩‍👧".count` | 1; a rendszer saját `String` típusát kell használni |
| Struct kiírása tömbön belül | A modulnév is megjelenik |
| Tizedes számok kiírása | A Swift saját `description` értéke kell, ne `printf` |
| Tizedes számítás a C-magban | `-ffp-contract=off` kapcsolóval fordíts, különben eltérhet az eredmény |

## Az első változat nyelve

- **Típusok:** `Int`, `Double`, `Bool`, `String`, `Array`, `Dictionary`, `Set`, `Optional`, tuple, tartomány.
- **Saját típusok:** `struct` metódussal, `init`-tel és számított tulajdonsággal; `enum` nyers vagy hordozott értékkel.
- **Vezérlés:** `if`, `guard`, `switch` mintákkal, `for`, `while`, `repeat`, `defer`, címkézett `break`.
- **Függvények:** címkék, alapérték, `inout`, closure, `$0`.
- **Hibák:** `throws`, `do`–`catch`, `try?`.
- **Beépített protokollok:** `Equatable`, `Hashable`, `Comparable`, `Error`, `CaseIterable`, `CustomStringConvertible`.
- **Később:** `extension`, `indirect enum`, `if` és `switch` kifejezésként, `Codable`.

A prototípus kapuja két mintaszkript: a [játékos](research_notes/Swift%20szintaxisú%20beágyazható%20szkriptnyelv/meresek/mintak/jatekos.swift) és a [naplófeldolgozó](research_notes/Swift%20szintaxisú%20beágyazható%20szkriptnyelv/meresek/mintak/naplo.swift). Mindkettő érvényes Swift, és a VM-ben is ugyanazt kell kiírnia.

## A javasolt felépítés

Négy lépésből álló fordító: elemzés, deklarációk és méretek, típusellenőrzés, kódkiadás. Egy menet nem elég, mert a Swiftben a függvény a deklarációja előtt is hívható.

| Elem | Döntés |
| --- | --- |
| Bájtkód | Regiszteres és típusos; 64 bites utasítás: 16 bit műveletkód és három 16 bites operandus |
| Rekesz | 64 bit, típuscímke nélkül |
| Struct, tuple | Egymás utáni rekeszekben, foglalás nélkül |
| Enum | Egy rekesz az esetnek, utána a hordozott értékek |
| Tömb, szótár | Megosztott tároló, írás előtt másolva |
| Memória | Nem atomi referenciaszámlálás; egy VM egyszerre egy szálon fut |
| Closure | Az elkapott `var` közös dobozba kerül |
| Korlátok | Keret a lépésekre, a hívásmélységre és a memóriára |
| Gazda-API | Fordítás, kötés, futtatás; például `host.register("spawn(name:level:)", spawn)` |

Három dolgot már a prototípusba tégy be, mert utólag drága:

- **Típusos köztes kód** a típusellenőrző és a kódkiadás között. Erre épül majd az optimalizáló és a JIT is, ezért ne legyen benne bájtkódhoz kötött részlet.
- **Objektumfejléc** típusmutatóval és számlálóval, valamint hely a táblán át hívó utasításnak. Ezeket használják majd a protokollok és az osztályok.
- **Forrássorok** minden utasításhoz, hogy a hibaüzenet pontos helyre mutasson.

### Két futtatási mód

| | VM | JIT |
| --- | --- | --- |
| Hol | Mindenhol; iOS-en csak ez lehet | A szabad változatban; javaslat: először macOS-en |
| Közös | Elemző, típusellenőrző, típusos köztes kód, futásidejű könyvtár, natív kötések, értékek elrendezése | Ugyanaz |
| Saját rész | Bájtkód és értelmező | Fordítás a köztes kódból gépi kódra, a javaslat szerint a [MIR](https://github.com/vnmakarov/mir) könyvtárral |

- **A JIT külön modul.** Az App Store-változatba egyáltalán ne forduljon bele.
- **A VM a tartalék.** A JIT függvényenként fordít; amit nem tud, azt a VM futtatja. Ehhez a két mód hívási szabályának és rekeszeinek egyezniük kell.
- **Három összevetés.** Minden teszt fusson a `swiftc`-vel, a VM-ben és a JIT-ben is, azonos kimenettel.
- **A védelmek a gépi kódban is maradnak.** Tömbhatár, túlcsordulás, hívásmélység, memóriakeret és leállítási jelzés a ciklusokban. Hiba esetén csak a szkript álljon le, az alkalmazás ne.
- **Megosztani csak forrást lehet.** A gépi kód mindig a felhasználó gépén készül. A natív függvények engedélyezett listája itt is érvényes.
- **macOS:** Hardened Runtime mellett `com.apple.security.cs.allow-jit` jogosultság és `MAP_JIT` memória kell. A részletek a [tcc_and_swift_compiler_reuse.md](research_notes/Swift%20szintaxisú%20beágyazható%20szkriptnyelv/tcc_and_swift_compiler_reuse.md) jegyzetben vannak.

### Mit érhet el a szkript

A kötésgenerátor a rendszerkönyvtárak hívható részét automatikusan beköti, az alkalmazás fordításakor. A szkript ebből csak az engedélyezett neveket látja; a tiltott név fordítási hiba, a VM-ben és a JIT-ben egyformán.

| Csoport | Példa | Alapállapot (javaslat) |
| --- | --- | --- |
| Számítás, szöveg, dátum | `sqrt`, `Date`, `components(separatedBy:)` | Engedélyezve |
| Fájlok | `FileManager`, `String(contentsOfFile:)` | Tiltva; az alkalmazás egy-egy mappára engedélyezheti |
| Hálózat, folyamatindítás | `URLSession`, `Process` | Tiltva, külön engedélyhez kötve |
| Nyers memória, futásidejű névkeresés | `UnsafePointer`, `dlsym`, `NSClassFromString` | Mindig tiltva |
| Még be nem sorolt függvény | Új rendszerverzió újdonsága | Tiltva, amíg valaki be nem sorolja |

- **Fájlkezelés mappára szűkítve:** ne a nyers `FileManager` legyen bekötve, hanem ellenőrző közvetítő. Előbb oldja fel a `..` részeket és a szimbolikus hivatkozásokat, és csak utána döntsön. Ez minden útvonalat vagy URL-t kapó függvényre igaz.
- **Bájtkódfájl:** betöltéskor a hívott natív függvények listáját újra vesd össze az engedélyekkel.
- **Teszt:** minden tiltott csoporthoz legyen olyan szkript, amelyet a Swifty elutasít.
- **Korlát:** a saját mérésben a Foundation nyilvános tagjainak 81%-ához készült leforduló kötés, a többi kézi munka vagy kimarad.

## Ütemterv

| Lépés | Mi készül el | Kapu |
| --- | --- | --- |
| 1. Nyelvleírás és tesztkészlet | A részhalmaz pontos listája, példaprogramok minden elemhez | Minden példa lefordul a `swiftc`-vel, és a kimenete rögzítve van |
| 2. Prototípus | Elemző, típusellenőrző, egyszerű bájtkód, VM, néhány kézzel bekötött függvény, parancssori futtató | Minden elfogadott szkript ugyanazt írja ki, mint a `swiftc`-vel |
| 3. Natív híd | Automatikus kötésgenerátor, engedélylista és Swift-modul az ellenőrzéshez | A naplófeldolgozó a generált kötésekkel is ugyanazt adja, a tiltott hívásokat a fordító elutasítja |
| 4. Előfordítás | Optimalizáló, mentett és ellenőrzött bájtkódfájl | Négyből három próbaprogram legalább kétszer gyorsabb a Luánál |
| 5. iOS-kiadás | Csomag, hibakereső, mintaalkalmazás | Az App Review elfogadja |
| JIT (külön ág a 4. lépés után) | Gépi kód a köztes kódból, a szabad változathoz | Minden teszt azonos a VM-ben és a JIT-ben; négyből három próbaprogram legalább háromszor gyorsabb az optimalizált bájtkódnál (kitűzött cél, nem mérés) |

A JIT nem függ az iOS-kiadástól, ezért a kettő sorrendje felcserélhető.

Ha kérik a bővítést, a 2. lépés után jöjjön: előbb protokollok, kompozíció, `final` osztályok, `weak`, generikus függvények; aztán öröklés és generikus típusok.

Méretbecslés a JIT nélkül: a prototípus 6–8 ezer sor, a bővítés további 5–9 ezer; a tesztek ezen felül vannak, a bővítésnél a natív közvetítő típusok is. A legbizonytalanabb rész a típusellenőrző.

## Tapasztalatok

**Sebesség** (saját mérés, Intel i5-7600, Swift 5.9.2, Lua 5.5.0, kézzel írt bájtkód)

- Az optimalizált bájtkód 2,7–5,1-szer gyorsabb a Luánál, az egyszerű csak 1–1,9-szer. A gyorsulás nagyobb részét az optimalizáló adja, nem a VM.
- Az enumokból és tömbökből álló, kézenfekvő Swift VM lassabb a Luánál.
- Egy natív hívás típusos rekeszeken át 3–6 ns, címkézett értékek tömbjén át 255 ns. A kötések ezért közvetlenül a VM rekeszeiből olvassanak.
- Egy osztályhívás a próba-VM-ben 25 ns (hivatkozásszámlálással 28), a Luában 62 ns. Az objektumoknál a saját memóriafoglaló háromszoros gyorsulást adott a `malloc`-hoz képest.
- Szöveges kulcsú szótárnál nincs előny a Luával szemben.

**Hibák, amelyekbe a mérőkód belefutott**

- Rekurzív hívásnál a hívott függvény felülírta a hívó élő regisztereit. A regiszterablak mindig a hívó összes élő rekesze után kezdődjön.
- Natív összevetésnél `-wmo` nélkül a generikus kód 17-szer lassabbnak látszott.
- A `deinit` pontos pillanata `-Onone` és `-O` mellett is eltér, ezért nem lehet a tesztek része.

**App Store**

- A beépített értelmező és a csomagban szállított szkript kis kockázat, a letöltött új funkció tiltott (2.5.2).
- Az App Store-változatban nincs JIT. A natív függvények listája fordításkor rögzül. Szkriptből érkező név soha ne jusson `dlsym`, `NSClassFromString` vagy `performSelector` hívásba.
- A bájtkód mellett mindig legyen meg a forrás is.

**Más projektek hibái**

- A saját típusellenőrző lassan elcsúszik az eredeti nyelvtől. Csak az állandó összevetés véd ellene.
- A hibás kötés csak futás közben derül ki, ezért a szignatúrát betöltéskor ellenőrizd.
- Máshonnan származó bájtkódot ne tölts be vizsgálat nélkül.

**Gravity, TinyCC, Embedded Swift**

- A Gravity mintának jó, alapnak nem: a szintaxisa eltér, és futás közben kezeli a típusokat.
- A TCC-ből az ötlet vehető át, a kódja nem: LGPL-licencű, és a MIR szerzőjének mérésében a TCC gépi kódja feleolyan gyors, mint a MIR-é.
- A teljes Embedded Swiftet ne írd meg saját fordítóval. Arra a `swiftc` és a WebAssembly való, később, külön kiegészítésként.

## Munkakörnyezet

- A jelenlegi gép: Intel i5-7600, 8 GB RAM, macOS 13.7.8, Xcode 15.2, Swift 5.9.2, Lua 5.5.0. Négy magja van, ezért egyszerre legfeljebb három nehéz folyamat fusson.
- iOS-feltöltés erről a gépről nem megy, ahhoz Xcode 26 vagy újabb kell. A fordító és a VM itt is fejleszthető Swift-csomagként.
- A mérések újrafuttathatók. Idézőjel kell az útvonalhoz, mert szóköz és ékezet van benne:

```bash
zsh "research_notes/Swift szintaxisú beágyazható szkriptnyelv/meresek/futtat.sh"
```

```bash
zsh "research_notes/Protokollok osztályok és Embedded Swift/meresek/futtat.sh"
```

- A mérőkód (`vm.c`, `objvm.c`) minta az utasításkiosztáshoz, nem a motor első változata. Biztonsági ellenőrzések nincsenek benne.
- A tároló nyilvános: személyes adat, kulcs vagy jelszó ne kerüljön bele.
- Commit és push csak a felhasználó kérésére.

## Mi hol van

| Fájl | Tartalom |
| --- | --- |
| [tanulmanyok/alaptanulmany.md](tanulmanyok/alaptanulmany.md) | Az alaptanulmány: nyelv, VM, előfordítás, natív híd, App Store, ütemterv |
| [tanulmanyok/kiegeszites.md](tanulmanyok/kiegeszites.md) | Protokollok, osztályok, generikus kód, Embedded Swift |
| [swift_subset.md](research_notes/Swift%20szintaxisú%20beágyazható%20szkriptnyelv/swift_subset.md) | A részhalmaz részletei. **A nyelvleírás előtt olvasd el** |
| [lua_and_vm_design.md](research_notes/Swift%20szintaxisú%20beágyazható%20szkriptnyelv/lua_and_vm_design.md) | VM-tervezés. **A VM előtt olvasd el** |
| [native_bridging.md](research_notes/Swift%20szintaxisú%20beágyazható%20szkriptnyelv/native_bridging.md) | Foundation- és C-kötések. **A híd előtt olvasd el** |
| [aot_optimized_bytecode.md](research_notes/Swift%20szintaxisú%20beágyazható%20szkriptnyelv/aot_optimized_bytecode.md) | Optimalizálás és bájtkódfájl |
| [app_store_rules.md](research_notes/Swift%20szintaxisú%20beágyazható%20szkriptnyelv/app_store_rules.md) | Apple-szabályok és előzmények |
| [existing_swift_interpreters.md](research_notes/Swift%20szintaxisú%20beágyazható%20szkriptnyelv/existing_swift_interpreters.md), [similar_languages.md](research_notes/Swift%20szintaxisú%20beágyazható%20szkriptnyelv/similar_languages.md) | Hasonló projektek és nyelvek |
| [gravity.md](research_notes/Swift%20szintaxisú%20beágyazható%20szkriptnyelv/gravity.md), [tcc_and_swift_compiler_reuse.md](research_notes/Swift%20szintaxisú%20beágyazható%20szkriptnyelv/tcc_and_swift_compiler_reuse.md) | Mi vehető át a Gravityből, a TCC-ből és a Swift fordítóból |
| [typechecker_cost.md](research_notes/Protokollok%20osztályok%20és%20Embedded%20Swift/typechecker_cost.md) | A protokollok, osztályok és generikus kód többletmunkája |
| [objects_and_bridging.md](research_notes/Protokollok%20osztályok%20és%20Embedded%20Swift/objects_and_bridging.md) | Objektumok a VM-ben, `weak`, natív protokollok és osztályok |
| [embedded_swift_inventory.md](research_notes/Protokollok%20osztályok%20és%20Embedded%20Swift/embedded_swift_inventory.md), [swiftc_route.md](research_notes/Protokollok%20osztályok%20és%20Embedded%20Swift/swiftc_route.md) | Embedded Swift elemenként, és a WebAssembly-út |

A jegyzetek angolul vannak, forráslinkekkel. A tanulmányok elsődleges, szerkeszthető példánya a Claude Docsban van ([alaptanulmány](https://claude.ai/artifact/UUdKMThuCSczrpNZyxCsjw), [kiegészítés](https://claude.ai/artifact/883MDws2EB1VjX2PUy7LXh)); az itteni Markdown a 2026. december 27-i mentés.

## Amit még senki nem ellenőrzött

- Semmi nem futott iPhone-on vagy Apple-processzoron.
- A mért bájtkódot kézzel írtuk; hogy a saját fordító mennyit ér el ebből, az a prototípusnál derül ki.
- A generált Foundation-kötések nagy része csak lefordult, futás közben nem próbáltuk ki.
- App Store-beküldés nem történt.
- JIT-et nem próbáltunk ki. A MIR sebességadatai a szerzőjétől származnak.
- A külső projektek állapota gyorsan változik. Döntés előtt nézd meg újra, főleg a Paper Plane-t és a Swift 6.5-öt.
