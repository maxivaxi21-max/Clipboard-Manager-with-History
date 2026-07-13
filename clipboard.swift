// clipboard.swift
import Foundation
import AppKit

let HISTORY_FILE = "clipboard_history.json"
let MAX_HISTORY = 100
var history: [[String: Any]] = []
var lastClipboard = ""

func loadHistory() {
    guard let data = try? Data(contentsOf: URL(fileURLWithPath: HISTORY_FILE)),
          let json = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
        history = []
        return
    }
    history = json
}

func saveHistory() {
    guard let data = try? JSONSerialization.data(withJSONObject: history, options: .prettyPrinted) else { return }
    try? data.write(to: URL(fileURLWithPath: HISTORY_FILE))
}

func addEntry(_ text: String) {
    if text.isEmpty { return }
    if let first = history.first, let firstText = first["text"] as? String, firstText == text { return }
    let entry: [String: Any] = [
        "id": Date().timeIntervalSince1970,
        "text": text,
        "timestamp": Date().ISO8601Format()
    ]
    history.insert(entry, at: 0)
    if history.count > MAX_HISTORY { history.removeLast() }
    saveHistory()
}

func getClipboardText() -> String? {
    return NSPasteboard.general.string
}

func showHistory() {
    if history.isEmpty {
        print("History is empty.")
        return
    }
    for (i, entry) in history.enumerated() {
        let text = entry["text"] as? String ?? ""
        let timestamp = entry["timestamp"] as? String ?? ""
        print("[\(i+1)] \(timestamp): \(truncate(text, 50))")
    }
}

func searchHistory(_ query: String) {
    let results = history.filter { entry in
        let text = entry["text"] as? String ?? ""
        return text.lowercased().contains(query.lowercased())
    }
    if results.isEmpty {
        print("No matches found.")
        return
    }
    for (i, entry) in results.enumerated() {
        let text = entry["text"] as? String ?? ""
        let timestamp = entry["timestamp"] as? String ?? ""
        print("[\(i+1)] \(timestamp): \(truncate(text, 50))")
    }
}

func pasteEntry(_ index: Int) {
    if index < 1 || index > history.count {
        print("Invalid index.")
        return
    }
    let entry = history[index-1]
    let text = entry["text"] as? String ?? ""
    NSPasteboard.general.clearContents()
    NSPasteboard.general.setString(text, forType: .string)
    print("Copied to clipboard: \(truncate(text, 50))")
}

func deleteEntry(_ index: Int) {
    if index < 1 || index > history.count {
        print("Invalid index.")
        return
    }
    let removed = history.remove(at: index-1)
    let text = removed["text"] as? String ?? ""
    saveHistory()
    print("Deleted: \(truncate(text, 50))")
}

func clearAll() {
    history.removeAll()
    saveHistory()
    print("History cleared.")
}

func exportJSON(_ filename: String) {
    guard let data = try? JSONSerialization.data(withJSONObject: history, options: .prettyPrinted) else { return }
    try? data.write(to: URL(fileURLWithPath: filename))
    print("Exported to \(filename)")
}

func importJSON(_ filename: String) {
    guard let data = try? Data(contentsOf: URL(fileURLWithPath: filename)),
          let json = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
        print("File not found or invalid JSON.")
        return
    }
    history = json
    saveHistory()
    print("Imported \(history.count) entries from \(filename)")
}

func truncate(_ s: String, _ n: Int) -> String {
    return s.count > n ? String(s.prefix(n)) + "..." : s
}

func main() {
    loadHistory()
    lastClipboard = getClipboardText() ?? ""

    // Monitor clipboard
    DispatchQueue.global().async {
        while true {
            let current = getClipboardText() ?? ""
            if current != lastClipboard && !current.isEmpty {
                lastClipboard = current
                addEntry(current)
            }
            Thread.sleep(forTimeInterval: 0.5)
        }
    }

    print("=== Clipboard Manager ===")
    print("Monitoring clipboard...")
    print("Commands: 1=history, 2=add current, 3=search, 4=paste, 5=delete, 6=clear, 7=export, 8=import, 9=exit")

    while true {
        print("\n> ", terminator: "")
        guard let cmd = readLine()?.trimmingCharacters(in: .whitespacesAndNewlines) else { break }
        switch cmd {
        case "1":
            showHistory()
        case "2":
            let text = getClipboardText() ?? ""
            addEntry(text)
            print("Added: \(truncate(text, 50))")
        case "3":
            print("Search query: ", terminator: "")
            if let query = readLine()?.trimmingCharacters(in: .whitespacesAndNewlines), !query.isEmpty {
                searchHistory(query)
            }
        case "4":
            print("Enter index: ", terminator: "")
            if let idxStr = readLine(), let idx = Int(idxStr) {
                pasteEntry(idx)
            }
        case "5":
            print("Enter index: ", terminator: "")
            if let idxStr = readLine(), let idx = Int(idxStr) {
                deleteEntry(idx)
            }
        case "6":
            print("Clear all history? (y/n): ", terminator: "")
            if let confirm = readLine()?.lowercased(), confirm == "y" {
                clearAll()
            }
        case "7":
            print("Filename (default: export.json): ", terminator: "")
            var fname = readLine()?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "export.json"
            if fname.isEmpty { fname = "export.json" }
            exportJSON(fname)
        case "8":
            print("Filename: ", terminator: "")
            if let fname = readLine()?.trimmingCharacters(in: .whitespacesAndNewlines), !fname.isEmpty {
                importJSON(fname)
            }
        case "9":
            print("Goodbye!")
            return
        default:
            print("Invalid command.")
        }
    }
}

main()
