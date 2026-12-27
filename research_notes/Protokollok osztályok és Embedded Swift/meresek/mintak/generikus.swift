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
