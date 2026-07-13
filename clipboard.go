// clipboard.go
package main

import (
	"bufio"
	"encoding/json"
	"fmt"
	"os"
	"time"
	"github.com/atotto/clipboard"
)

type Entry struct {
	ID        int64  `json:"id"`
	Text      string `json:"text"`
	Timestamp string `json:"timestamp"`
}

var history []Entry
const maxHistory = 100
const historyFile = "clipboard_history.json"

func loadHistory() {
	data, err := os.ReadFile(historyFile)
	if err != nil {
		return
	}
	json.Unmarshal(data, &history)
}

func saveHistory() {
	data, _ := json.MarshalIndent(history, "", "  ")
	os.WriteFile(historyFile, data, 0644)
}

func addEntry(text string) {
	if text == "" {
		return
	}
	if len(history) > 0 && history[0].Text == text {
		return
	}
	entry := Entry{
		ID:        time.Now().Unix(),
		Text:      text,
		Timestamp: time.Now().Format("2006-01-02 15:04:05"),
	}
	history = append([]Entry{entry}, history...)
	if len(history) > maxHistory {
		history = history[:maxHistory]
	}
	saveHistory()
}

func showHistory() {
	if len(history) == 0 {
		fmt.Println("History is empty.")
		return
	}
	for i, e := range history {
		fmt.Printf("[%d] %s: %s\n", i+1, e.Timestamp, truncate(e.Text, 50))
	}
}

func truncate(s string, n int) string {
	if len(s) > n {
		return s[:n] + "..."
	}
	return s
}

func searchHistory(query string) {
	var results []Entry
	for _, e := range history {
		if contains(e.Text, query) {
			results = append(results, e)
		}
	}
	if len(results) == 0 {
		fmt.Println("No matches found.")
		return
	}
	for i, e := range results {
		fmt.Printf("[%d] %s: %s\n", i+1, e.Timestamp, truncate(e.Text, 50))
	}
}

func contains(s, sub string) bool {
	return len(s) >= len(sub) && (s == sub || len(sub) == 0 || len(s) >= len(sub) && (s[:len(sub)] == sub || s[len(s)-len(sub):] == sub || len(s) > len(sub) && contains(s[1:], sub)))
}

func pasteEntry(index int) {
	if index < 1 || index > len(history) {
		fmt.Println("Invalid index.")
		return
	}
	clipboard.WriteAll(history[index-1].Text)
	fmt.Printf("Copied to clipboard: %s\n", truncate(history[index-1].Text, 50))
}

func deleteEntry(index int) {
	if index < 1 || index > len(history) {
		fmt.Println("Invalid index.")
		return
	}
	removed := history[index-1]
	history = append(history[:index-1], history[index:]...)
	saveHistory()
	fmt.Printf("Deleted: %s\n", truncate(removed.Text, 50))
}

func clearAll() {
	history = []Entry{}
	saveHistory()
	fmt.Println("History cleared.")
}

func exportJSON(filename string) {
	data, _ := json.MarshalIndent(history, "", "  ")
	os.WriteFile(filename, data, 0644)
	fmt.Printf("Exported to %s\n", filename)
}

func importJSON(filename string) {
	data, err := os.ReadFile(filename)
	if err != nil {
		fmt.Println("File not found.")
		return
	}
	var imported []Entry
	if err := json.Unmarshal(data, &imported); err != nil {
		fmt.Println("Invalid JSON.")
		return
	}
	history = imported
	saveHistory()
	fmt.Printf("Imported %d entries from %s\n", len(history), filename)
}

func main() {
	loadHistory()
	// Monitor clipboard
	go func() {
		last := ""
		for {
			text, err := clipboard.ReadAll()
			if err == nil && text != "" && text != last {
				last = text
				addEntry(text)
			}
			time.Sleep(500 * time.Millisecond)
		}
	}()

	scanner := bufio.NewScanner(os.Stdin)
	fmt.Println("=== Clipboard Manager ===")
	fmt.Println("Monitoring clipboard...")
	fmt.Println("Commands: 1=history, 2=add current, 3=search, 4=paste, 5=delete, 6=clear, 7=export, 8=import, 9=exit")

	for {
		fmt.Print("\n> ")
		if !scanner.Scan() {
			break
		}
		cmd := scanner.Text()
		switch cmd {
		case "1":
			showHistory()
		case "2":
			text, _ := clipboard.ReadAll()
			addEntry(text)
			fmt.Printf("Added: %s\n", truncate(text, 50))
		case "3":
			fmt.Print("Search query: ")
			scanner.Scan()
			query := scanner.Text()
			if query != "" {
				searchHistory(query)
			}
		case "4":
			fmt.Print("Enter index: ")
			scanner.Scan()
			var idx int
			fmt.Sscan(scanner.Text(), &idx)
			pasteEntry(idx)
		case "5":
			fmt.Print("Enter index: ")
			scanner.Scan()
			var idx int
			fmt.Sscan(scanner.Text(), &idx)
			deleteEntry(idx)
		case "6":
			fmt.Print("Clear all history? (y/n): ")
			scanner.Scan()
			if scanner.Text() == "y" {
				clearAll()
			}
		case "7":
			fmt.Print("Filename (default: export.json): ")
			scanner.Scan()
			fname := scanner.Text()
			if fname == "" {
				fname = "export.json"
			}
			exportJSON(fname)
		case "8":
			fmt.Print("Filename: ")
			scanner.Scan()
			fname := scanner.Text()
			if fname != "" {
				importJSON(fname)
			}
		case "9":
			fmt.Println("Goodbye!")
			return
		default:
			fmt.Println("Invalid command.")
		}
	}
}
