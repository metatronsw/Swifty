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
