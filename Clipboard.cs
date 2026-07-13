// Clipboard.cs
using System;
using System.Collections.Generic;
using System.IO;
using System.Text.Json;
using System.Threading;
using System.Windows.Forms;

class Entry
{
    public long Id { get; set; }
    public string Text { get; set; }
    public string Timestamp { get; set; }
}

class ClipboardManager
{
    private static List<Entry> history = new List<Entry>();
    private const int MaxHistory = 100;
    private const string HistoryFile = "clipboard_history.json";
    private static string lastClipboard = "";

    static void Main()
    {
        LoadHistory();
        Console.WriteLine("=== Clipboard Manager ===");
        Console.WriteLine("Monitoring clipboard...");
        Console.WriteLine("Commands: 1=history, 2=add current, 3=search, 4=paste, 5=delete, 6=clear, 7=export, 8=import, 9=exit");

        // Start clipboard monitor
        Thread monitor = new Thread(MonitorClipboard);
        monitor.IsBackground = true;
        monitor.Start();

        while (true)
        {
            Console.Write("\n> ");
            string cmd = Console.ReadLine()?.Trim();
            switch (cmd)
            {
                case "1": ShowHistory(); break;
                case "2":
                    string text = Clipboard.GetText();
                    AddEntry(text);
                    Console.WriteLine($"Added: {Truncate(text, 50)}");
                    break;
                case "3":
                    Console.Write("Search query: ");
                    string query = Console.ReadLine();
                    if (!string.IsNullOrEmpty(query)) SearchHistory(query);
                    break;
                case "4":
                    Console.Write("Enter index: ");
                    if (int.TryParse(Console.ReadLine(), out int idx)) PasteEntry(idx);
                    break;
                case "5":
                    Console.Write("Enter index: ");
                    if (int.TryParse(Console.ReadLine(), out int delIdx)) DeleteEntry(delIdx);
                    break;
                case "6":
                    Console.Write("Clear all history? (y/n): ");
                    if (Console.ReadLine()?.ToLower() == "y") ClearAll();
                    break;
                case "7":
                    Console.Write("Filename (default: export.json): ");
                    string fname = Console.ReadLine();
                    if (string.IsNullOrEmpty(fname)) fname = "export.json";
                    ExportJSON(fname);
                    break;
                case "8":
                    Console.Write("Filename: ");
                    fname = Console.ReadLine();
                    if (!string.IsNullOrEmpty(fname)) ImportJSON(fname);
                    break;
                case "9":
                    Console.WriteLine("Goodbye!");
                    return;
                default:
                    Console.WriteLine("Invalid command.");
                    break;
            }
        }
    }

    static void LoadHistory()
    {
        try
        {
            string json = File.ReadAllText(HistoryFile);
            history = JsonSerializer.Deserialize<List<Entry>>(json) ?? new List<Entry>();
        }
        catch { history = new List<Entry>(); }
    }

    static void SaveHistory()
    {
        string json = JsonSerializer.Serialize(history, new JsonSerializerOptions { WriteIndented = true });
        File.WriteAllText(HistoryFile, json);
    }

    static void AddEntry(string text)
    {
        if (string.IsNullOrEmpty(text)) return;
        if (history.Count > 0 && history[0].Text == text) return;
        history.Insert(0, new Entry
        {
            Id = DateTimeOffset.UtcNow.ToUnixTimeSeconds(),
            Text = text,
            Timestamp = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss")
        });
        if (history.Count > MaxHistory) history.RemoveAt(history.Count - 1);
        SaveHistory();
    }

    static void MonitorClipboard()
    {
        while (true)
        {
            try
            {
                string current = Clipboard.GetText();
                if (current != lastClipboard && !string.IsNullOrEmpty(current))
                {
                    lastClipboard = current;
                    AddEntry(current);
                }
            }
            catch { }
            Thread.Sleep(500);
        }
    }

    static void ShowHistory()
    {
        if (history.Count == 0) { Console.WriteLine("History is empty."); return; }
        for (int i = 0; i < history.Count; i++)
            Console.WriteLine($"[{i+1}] {history[i].Timestamp}: {Truncate(history[i].Text, 50)}");
    }

    static void SearchHistory(string query)
    {
        var results = history.FindAll(e => e.Text.Contains(query));
        if (results.Count == 0) { Console.WriteLine("No matches found."); return; }
        for (int i = 0; i < results.Count; i++)
            Console.WriteLine($"[{i+1}] {results[i].Timestamp}: {Truncate(results[i].Text, 50)}");
    }

    static void PasteEntry(int index)
    {
        if (index < 1 || index > history.Count) { Console.WriteLine("Invalid index."); return; }
        Clipboard.SetText(history[index-1].Text);
        Console.WriteLine($"Copied to clipboard: {Truncate(history[index-1].Text, 50)}");
    }

    static void DeleteEntry(int index)
    {
        if (index < 1 || index > history.Count) { Console.WriteLine("Invalid index."); return; }
        var removed = history[index-1];
        history.RemoveAt(index-1);
        SaveHistory();
        Console.WriteLine($"Deleted: {Truncate(removed.Text, 50)}");
    }

    static void ClearAll()
    {
        history.Clear();
        SaveHistory();
        Console.WriteLine("History cleared.");
    }

    static void ExportJSON(string filename)
    {
        string json = JsonSerializer.Serialize(history, new JsonSerializerOptions { WriteIndented = true });
        File.WriteAllText(filename, json);
        Console.WriteLine($"Exported to {filename}");
    }

    static void ImportJSON(string filename)
    {
        try
        {
            string json = File.ReadAllText(filename);
            var imported = JsonSerializer.Deserialize<List<Entry>>(json);
            if (imported != null) { history = imported; SaveHistory(); Console.WriteLine($"Imported {history.Count} entries from {filename}"); }
            else Console.WriteLine("Invalid format.");
        }
        catch { Console.WriteLine("File not found or invalid JSON."); }
    }

    static string Truncate(string s, int n) => s.Length > n ? s.Substring(0, n) + "..." : s;
}
