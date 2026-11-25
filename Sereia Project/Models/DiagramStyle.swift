import Foundation

/// Reads and writes keys of the frontmatter `config:` block (for example `look` and `layout`), leaving the rest of the code alone.
/// Shortcut: only a plain top-level `config:` line is found, and values are single-line.
enum DiagramStyle {
    private static let frontmatter = try! NSRegularExpression(pattern: #"\A---[ \t]*\n([\s\S]*?)\n---[ \t]*(?:\n|\z)"#)

    /// The frontmatter lines and the code after the frontmatter, or `nil` when there is no frontmatter.
    private static func split(_ code: String) -> (front: [String], rest: String)? {
        let all = NSRange(code.startIndex..., in: code)
        guard let match = frontmatter.firstMatch(in: code, range: all),
              let body = Range(match.range(at: 1), in: code),
              let end = Range(match.range, in: code)
        else { return nil }
        return (code[body].components(separatedBy: "\n"), String(code[end.upperBound...]))
    }

    /// The index after the last indented line that follows `config:`.
    private static func configEnd(_ front: [String], after config: Int) -> Int {
        var end = config + 1
        while end < front.count, front[end].first?.isWhitespace == true { end += 1 }
        return end
    }

    private static func keyIndex(_ key: String, in front: [String], config: Int) -> Int? {
        (config + 1..<configEnd(front, after: config))
            .first { front[$0].trimmingCharacters(in: .whitespaces).hasPrefix(key + ":") }
    }

    static func value(of key: String, in code: String) -> String? {
        guard let front = split(code)?.front,
              let config = front.firstIndex(of: "config:"),
              let index = keyIndex(key, in: front, config: config)
        else { return nil }
        return front[index].trimmingCharacters(in: .whitespaces).dropFirst(key.count + 1)
            .trimmingCharacters(in: CharacterSet.whitespaces.union(CharacterSet(charactersIn: "\"'")))
    }

    /// Sets `key` to `value`, or removes it with `nil`. Removes an emptied `config:` block and an emptied frontmatter.
    static func set(_ key: String, to value: String?, in code: String) -> String {
        var (front, rest) = split(code) ?? ([], code)
        if let config = front.firstIndex(of: "config:") {
            if let index = keyIndex(key, in: front, config: config) {
                if let value {
                    let indent = front[index].prefix { $0.isWhitespace }
                    front[index] = "\(indent)\(key): \(value)"
                } else {
                    front.remove(at: index)
                }
            } else if let value {
                let end = configEnd(front, after: config)
                let indent = end > config + 1 ? front[config + 1].prefix { $0.isWhitespace } : "  "
                front.insert("\(indent)\(key): \(value)", at: end)
            }
            if configEnd(front, after: config) == config + 1 { front.remove(at: config) }
        } else if let value {
            front += ["config:", "  \(key): \(value)"]
        }
        return front.allSatisfy { $0.trimmingCharacters(in: .whitespaces).isEmpty } ? rest : "---\n" + front.joined(separator: "\n") + "\n---\n" + rest
    }
}
