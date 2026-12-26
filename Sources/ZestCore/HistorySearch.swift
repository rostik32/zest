import Foundation

/// Searches earlier commands for Ctrl-R. Made when a search starts, so that typing only
/// compares bytes.
struct HistorySearch {
    private struct Entry {
        var command: String
        /// On one line, as the popup shows it.
        var shown: String
        var folded: [UInt8]
    }

    private let entries: [Entry]

    /// `history`: most recent first.
    init(_ history: [String]) {
        entries = history.map { command in
            let shown = command.replacingOccurrences(of: "\n", with: " ⏎ ")
            return Entry(command: command, shown: shown, folded: Array(shown.lowercased().utf8))
        }
    }

    /// Commands that contain every word of the line, most recent first; after them, with
    /// `fuzzy`, those that have its letters in this order.
    func items(for line: String, fuzzy: Bool, limit: Int) -> [Completion] {
        let query = line.trimmingCharacters(in: .whitespaces).lowercased()
        let words = query.split(separator: " ").map { Array($0.utf8) }
        let end = line.unicodeScalars.count
        var exact: [Completion] = []
        var rest: [Int] = []
        for (index, entry) in entries.enumerated() {
            if words.allSatisfy({ Self.contains(entry.folded, $0) }) {
                exact.append(completion(entry, indices: Self.indices(of: query, in: entry.shown), end: end))
                if exact.count >= limit { return exact }
            } else if fuzzy, rest.count < 300, Self.hasLetters(entry.folded, Array(query.utf8)) {
                rest.append(index)
            }
        }
        let loose = rest.enumerated()
            .compactMap { order, index in Matcher.match(query, entries[index].shown).map { (order, index, $0) } }
            .sorted { $0.2.score != $1.2.score ? $0.2.score > $1.2.score : $0.0 < $1.0 }
            .map { completion(entries[$0.1], indices: $0.2.indices, end: end) }
        return Array((exact + loose).prefix(limit))
    }

    private func completion(_ entry: Entry, indices: [Int], end: Int) -> Completion {
        var item = Completion(
            kind: .history, name: entry.shown, insertText: entry.command, description: nil, icon: nil,
            matchedIndices: indices, score: 0, appendSpace: false, replaceStart: 0, replaceEnd: end,
            deprecated: false, usageKey: "")
        item.literalInsertion = true
        return item
    }

    private static func contains(_ text: [UInt8], _ word: [UInt8]) -> Bool {
        guard word.count <= text.count else { return false }
        return text.withUnsafeBytes { t in
            word.withUnsafeBytes { w in memmem(t.baseAddress, t.count, w.baseAddress, w.count) != nil }
        }
    }

    private static func hasLetters(_ text: [UInt8], _ query: [UInt8]) -> Bool {
        var next = 0
        for byte in text where next < query.count && byte == query[next] { next += 1 }
        return next == query.count
    }

    /// Character offsets of each word of the query, for highlighting.
    private static func indices(of query: String, in shown: String) -> [Int] {
        let text = Array(shown.lowercased())
        guard text.count == shown.count else { return [] }
        var found = Set<Int>()
        for word in query.split(separator: " ").map(Array.init) where word.count <= text.count {
            if let start = (0...(text.count - word.count)).first(where: { text[$0..<($0 + word.count)].elementsEqual(word) }) {
                found.formUnion(start..<(start + word.count))
            }
        }
        return found.sorted()
    }
}
