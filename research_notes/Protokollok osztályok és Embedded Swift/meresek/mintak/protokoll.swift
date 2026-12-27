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
