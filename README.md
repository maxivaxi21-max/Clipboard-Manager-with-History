📋 Clipboard Manager with History

A powerful **clipboard manager** that stores your copy history, allows you to search, paste previous entries, and export/import data.  
Keep track of everything you've copied – never lose a link or snippet again!  
Built in **7 programming languages** – perfect for productivity, learning, or integration.

## ✨ Features
- **History storage** – automatically saves every new clipboard entry (limit: 100 items).
- **View history** – list all entries with indexes and timestamps.
- **Search** – find entries containing specific text.
- **Paste** – copy a historical entry back to the clipboard.
- **Delete** – remove individual entries or clear all history.
- **Export/Import** – save history to JSON file and load it later.
- **Hotkey support** – optional global hotkey to open the manager (where supported).
- **Daemon mode** – run in background and monitor clipboard changes (optional).
- **Cross‑platform** – works on Windows, macOS, and Linux.

## 🗂 Languages & Libraries
| Language          | Library / Dependency            | File                 |
|-------------------|---------------------------------|----------------------|
| Python            | `pyperclip`, `keyboard`         | `clipboard.py`       |
| Go                | `atotto/clipboard`, `robotgo`   | `clipboard.go`       |
| JavaScript (Node) | `clipboardy`, `keypress`        | `clipboard.js`       |
| C#                | `System.Windows.Forms` (built‑in) | `Clipboard.cs`      |
| Java              | `java.awt.Toolkit` (built‑in)   | `Clipboard.java`     |
| Ruby              | `clipboard` gem                 | `clipboard.rb`       |
| Swift             | `NSPasteboard` (built‑in)       | `clipboard.swift`    |

## 🚀 How to Run
Each file is standalone – install the required library, then run with the appropriate interpreter/compiler.

| Language | Install | Run Command |
|----------|---------|-------------|
| Python   | `pip install pyperclip keyboard` | `python clipboard.py` |
| Go       | `go get github.com/atotto/clipboard` | `go run clipboard.go` |
| JavaScript | `npm install clipboardy keypress` | `node clipboard.js` |
| C#       | (built‑in) | `dotnet run` (or `csc Clipboard.cs && Clipboard.exe`) |
| Java     | (built‑in) | `javac Clipboard.java && java Clipboard` |
| Ruby     | `gem install clipboard` | `ruby clipboard.rb` |
| Swift    | (built‑in) | `swift clipboard.swift` |

**Note:** Hotkey functionality is limited in some languages; use the interactive menu instead.

## 📊 Example Session
=== Clipboard Manager ===

Show history

Add current clipboard

Search history

Paste (copy to clipboard)

Delete entry

Clear all

Export to JSON

Import from JSON

Exit

1
[1] 2026-07-13 14:32:45: Hello, world!
[2] 2026-07-13 14:33:12: https://github.com
[3] 2026-07-13 14:34:01: python script

4
Enter index: 2
Copied to clipboard: https://github.com

9
Goodbye!

text

## 🔧 Commands
| Command | Description |
|---------|-------------|
| `1` | Show all history entries |
| `2` | Save current clipboard content to history |
| `3` | Search history for a term |
| `4` | Copy an entry back to the clipboard |
| `5` | Delete an entry by index |
| `6` | Clear all history |
| `7` | Export history to JSON file |
| `8` | Import history from JSON file |
| `9` | Exit |

## 📁 Export Format
JSON array of objects with `text`, `timestamp`, and `id`.

## 🤝 Contributing
Add support for images, rich text, or cloud sync – PRs welcome!

## 📜 License
MIT – use freely.
