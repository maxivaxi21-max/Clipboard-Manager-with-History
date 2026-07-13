# clipboard.py
import json
import time
import os
from datetime import datetime
import threading

try:
    import pyperclip
    import keyboard
except ImportError:
    print("Please install: pip install pyperclip keyboard")
    exit(1)

HISTORY_FILE = "clipboard_history.json"
MAX_HISTORY = 100
history = []
last_clipboard = ""

def load_history():
    global history
    try:
        with open(HISTORY_FILE, 'r', encoding='utf-8') as f:
            history = json.load(f)
    except (FileNotFoundError, json.JSONDecodeError):
        history = []

def save_history():
    with open(HISTORY_FILE, 'w', encoding='utf-8') as f:
        json.dump(history, f, indent=2, ensure_ascii=False)

def add_entry(text):
    if not text or text.strip() == "":
        return
    # Avoid duplicates (last entry)
    if history and history[0]["text"] == text:
        return
    entry = {
        "id": int(time.time()),
        "text": text,
        "timestamp": datetime.now().isoformat()
    }
    history.insert(0, entry)
    if len(history) > MAX_HISTORY:
        history.pop()
    save_history()

def monitor_clipboard():
    global last_clipboard
    while True:
        try:
            current = pyperclip.paste()
            if current and current != last_clipboard:
                last_clipboard = current
                add_entry(current)
        except:
            pass
        time.sleep(0.5)

def show_history():
    if not history:
        print("History is empty.")
        return
    for i, entry in enumerate(history, 1):
        print(f"[{i}] {entry['timestamp']}: {entry['text'][:50]}")

def search_history(query):
    results = [e for e in history if query.lower() in e["text"].lower()]
    if not results:
        print("No matches found.")
        return
    for i, entry in enumerate(results, 1):
        print(f"[{i}] {entry['timestamp']}: {entry['text'][:50]}")

def paste_entry(index):
    if not history:
        print("History is empty.")
        return
    if 1 <= index <= len(history):
        text = history[index-1]["text"]
        pyperclip.copy(text)
        print(f"Copied to clipboard: {text[:50]}")
    else:
        print("Invalid index.")

def delete_entry(index):
    if 1 <= index <= len(history):
        removed = history.pop(index-1)
        save_history()
        print(f"Deleted: {removed['text'][:50]}")
    else:
        print("Invalid index.")

def clear_all():
    global history
    history = []
    save_history()
    print("History cleared.")

def export_json(filename):
    with open(filename, 'w', encoding='utf-8') as f:
        json.dump(history, f, indent=2, ensure_ascii=False)
    print(f"Exported to {filename}")

def import_json(filename):
    global history
    try:
        with open(filename, 'r', encoding='utf-8') as f:
            imported = json.load(f)
        if isinstance(imported, list):
            history = imported
            save_history()
            print(f"Imported {len(history)} entries from {filename}")
        else:
            print("Invalid format: expected list.")
    except FileNotFoundError:
        print("File not found.")
    except json.JSONDecodeError:
        print("Invalid JSON.")

def main():
    load_history()
    global last_clipboard
    last_clipboard = pyperclip.paste()

    # Start monitor thread
    monitor_thread = threading.Thread(target=monitor_clipboard, daemon=True)
    monitor_thread.start()

    print("=== Clipboard Manager ===")
    print("Monitoring clipboard... (Ctrl+C to stop)")
    print("Commands: 1=history, 2=add current, 3=search, 4=paste, 5=delete, 6=clear, 7=export, 8=import, 9=exit")

    try:
        while True:
            cmd = input("\n> ").strip()
            if cmd == "1":
                show_history()
            elif cmd == "2":
                text = pyperclip.paste()
                add_entry(text)
                print(f"Added: {text[:50]}")
            elif cmd == "3":
                query = input("Search query: ").strip()
                if query:
                    search_history(query)
            elif cmd == "4":
                idx = input("Enter index: ").strip()
                if idx.isdigit():
                    paste_entry(int(idx))
            elif cmd == "5":
                idx = input("Enter index: ").strip()
                if idx.isdigit():
                    delete_entry(int(idx))
            elif cmd == "6":
                confirm = input("Clear all history? (y/n): ").strip().lower()
                if confirm == 'y':
                    clear_all()
            elif cmd == "7":
                fname = input("Filename (default: export.json): ").strip() or "export.json"
                export_json(fname)
            elif cmd == "8":
                fname = input("Filename: ").strip()
                if fname:
                    import_json(fname)
            elif cmd == "9":
                print("Goodbye!")
                break
            else:
                print("Invalid command.")
    except KeyboardInterrupt:
        print("\nGoodbye!")

if __name__ == "__main__":
    main()
