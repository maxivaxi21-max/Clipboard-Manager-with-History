// Clipboard.java
import java.awt.*;
import java.awt.datatransfer.*;
import java.io.*;
import java.nio.file.*;
import java.util.*;
import java.util.List;
import com.google.gson.*;

public class Clipboard {
    private static List<Entry> history = new ArrayList<>();
    private static final int MAX_HISTORY = 100;
    private static final String HISTORY_FILE = "clipboard_history.json";
    private static String lastClipboard = "";

    static class Entry {
        long id;
        String text;
        String timestamp;
    }

    public static void main(String[] args) throws Exception {
        loadHistory();
        System.out.println("=== Clipboard Manager ===");
        System.out.println("Monitoring clipboard...");
        System.out.println("Commands: 1=history, 2=add current, 3=search, 4=paste, 5=delete, 6=clear, 7=export, 8=import, 9=exit");

        // Start monitor thread
        Thread monitor = new Thread(() -> {
            while (true) {
                try {
                    String current = getClipboardText();
                    if (current != null && !current.equals(lastClipboard)) {
                        lastClipboard = current;
                        addEntry(current);
                    }
                    Thread.sleep(500);
                } catch (Exception e) {}
            }
        });
        monitor.setDaemon(true);
        monitor.start();

        Scanner scanner = new Scanner(System.in);
        while (true) {
            System.out.print("\n> ");
            String cmd = scanner.nextLine().trim();
            switch (cmd) {
                case "1": showHistory(); break;
                case "2":
                    String text = getClipboardText();
                    if (text != null) { addEntry(text); System.out.println("Added: " + truncate(text, 50)); }
                    break;
                case "3":
                    System.out.print("Search query: ");
                    String query = scanner.nextLine().trim();
                    if (!query.isEmpty()) searchHistory(query);
                    break;
                case "4":
                    System.out.print("Enter index: ");
                    try { int idx = Integer.parseInt(scanner.nextLine().trim()); pasteEntry(idx); }
                    catch (NumberFormatException e) { System.out.println("Invalid index."); }
                    break;
                case "5":
                    System.out.print("Enter index: ");
                    try { int idx = Integer.parseInt(scanner.nextLine().trim()); deleteEntry(idx); }
                    catch (NumberFormatException e) { System.out.println("Invalid index."); }
                    break;
                case "6":
                    System.out.print("Clear all history? (y/n): ");
                    if (scanner.nextLine().trim().equalsIgnoreCase("y")) clearAll();
                    break;
                case "7":
                    System.out.print("Filename (default: export.json): ");
                    String fname = scanner.nextLine().trim();
                    if (fname.isEmpty()) fname = "export.json";
                    exportJSON(fname);
                    break;
                case "8":
                    System.out.print("Filename: ");
                    fname = scanner.nextLine().trim();
                    if (!fname.isEmpty()) importJSON(fname);
                    break;
                case "9":
                    System.out.println("Goodbye!");
                    return;
                default:
                    System.out.println("Invalid command.");
            }
        }
    }

    static void loadHistory() {
        try {
            String json = new String(Files.readAllBytes(Paths.get(HISTORY_FILE)));
            Gson gson = new Gson();
            Entry[] arr = gson.fromJson(json, Entry[].class);
            if (arr != null) history = new ArrayList<>(Arrays.asList(arr));
        } catch (Exception e) { history = new ArrayList<>(); }
    }

    static void saveHistory() {
        Gson gson = new GsonBuilder().setPrettyPrinting().create();
        String json = gson.toJson(history);
        try { Files.write(Paths.get(HISTORY_FILE), json.getBytes()); } catch (Exception e) {}
    }

    static void addEntry(String text) {
        if (text == null || text.trim().isEmpty()) return;
        if (!history.isEmpty() && history.get(0).text.equals(text)) return;
        Entry e = new Entry();
        e.id = System.currentTimeMillis();
        e.text = text;
        e.timestamp = new java.text.SimpleDateFormat("yyyy-MM-dd HH:mm:ss").format(new java.util.Date());
        history.add(0, e);
        if (history.size() > MAX_HISTORY) history.remove(history.size()-1);
        saveHistory();
    }

    static String getClipboardText() {
        try {
            Clipboard clipboard = Toolkit.getDefaultToolkit().getSystemClipboard();
            Transferable contents = clipboard.getContents(null);
            if (contents != null && contents.isDataFlavorSupported(DataFlavor.stringFlavor)) {
                return (String) contents.getTransferData(DataFlavor.stringFlavor);
            }
        } catch (Exception e) {}
        return null;
    }

    static void showHistory() {
        if (history.isEmpty()) { System.out.println("History is empty."); return; }
        for (int i = 0; i < history.size(); i++)
            System.out.printf("[%d] %s: %s%n", i+1, history.get(i).timestamp, truncate(history.get(i).text, 50));
    }

    static void searchHistory(String query) {
        List<Entry> results = new ArrayList<>();
        for (Entry e : history) if (e.text.toLowerCase().contains(query.toLowerCase())) results.add(e);
        if (results.isEmpty()) { System.out.println("No matches found."); return; }
        for (int i = 0; i < results.size(); i++)
            System.out.printf("[%d] %s: %s%n", i+1, results.get(i).timestamp, truncate(results.get(i).text, 50));
    }

    static void pasteEntry(int index) {
        if (index < 1 || index > history.size()) { System.out.println("Invalid index."); return; }
        String text = history.get(index-1).text;
        StringSelection selection = new StringSelection(text);
        Toolkit.getDefaultToolkit().getSystemClipboard().setContents(selection, null);
        System.out.println("Copied to clipboard: " + truncate(text, 50));
    }

    static void deleteEntry(int index) {
        if (index < 1 || index > history.size()) { System.out.println("Invalid index."); return; }
        Entry removed = history.remove(index-1);
        saveHistory();
        System.out.println("Deleted: " + truncate(removed.text, 50));
    }

    static void clearAll() {
        history.clear();
        saveHistory();
        System.out.println("History cleared.");
    }

    static void exportJSON(String filename) {
        Gson gson = new GsonBuilder().setPrettyPrinting().create();
        String json = gson.toJson(history);
        try { Files.write(Paths.get(filename), json.getBytes()); System.out.println("Exported to " + filename); }
        catch (Exception e) { System.out.println("Export failed: " + e.getMessage()); }
    }

    static void importJSON(String filename) {
        try {
            String json = new String(Files.readAllBytes(Paths.get(filename)));
            Gson gson = new Gson();
            Entry[] arr = gson.fromJson(json, Entry[].class);
            if (arr != null) { history = new ArrayList<>(Arrays.asList(arr)); saveHistory(); System.out.println("Imported " + history.size() + " entries from " + filename); }
        } catch (Exception e) { System.out.println("File not found or invalid JSON."); }
    }

    static String truncate(String s, int n) { return s.length() > n ? s.substring(0, n) + "..." : s; }
}
