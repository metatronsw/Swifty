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
