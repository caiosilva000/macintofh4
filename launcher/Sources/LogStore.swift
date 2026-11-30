import Foundation

final class LogStore: ObservableObject {
    @Published private(set) var lines: [String] = []

    private static let fmt: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f
    }()

    func log(_ text: String) {
        let stamped = "[" + Self.fmt.string(from: Date()) + "] " + text
        if Thread.isMainThread {
            append(stamped)
        } else {
            DispatchQueue.main.async { self.append(stamped) }
        }
        FileHandle.standardError.write((stamped + "\n").data(using: .utf8) ?? Data())
    }

    private func append(_ line: String) {
        lines.append(line)
        if lines.count > 800 { lines.removeFirst(lines.count - 800) }
    }

    func clear() { lines.removeAll() }
}
