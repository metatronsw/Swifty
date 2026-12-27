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