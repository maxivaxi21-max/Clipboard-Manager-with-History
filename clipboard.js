// clipboard.js
const clipboardy = require('clipboardy');
const fs = require('fs');
const readline = require('readline');

const HISTORY_FILE = 'clipboard_history.json';
const MAX_HISTORY = 100;
let history = [];

function loadHistory() {
    try {
        const data = fs.readFileSync(HISTORY_FILE, 'utf8');
        history = JSON.parse(data);
    } catch (e) {
        history = [];
    }
}

function saveHistory() {
    fs.writeFileSync(HISTORY_FILE, JSON.stringify(history, null, 2));
}

function addEntry(text) {
    if (!text || text.trim() === '') return;
    if (history.length > 0 && history[0].text === text) return;
    const entry = {
        id: Date.now(),
        text: text,
        timestamp: new Date().toISOString()
    };
    history.unshift(entry);
    if (history.length > MAX_HISTORY) history.pop();
    saveHistory();
}

function showHistory() {
    if (history.length === 0) {
        console.log('History is empty.');
        return;
    }
    history.forEach((e, i) => {
        console.log(`[${i+1}] ${e.timestamp}: ${e.text.slice(0, 50)}`);
    });
}

function searchHistory(query) {
    const results = history.filter(e => e.text.toLowerCase().includes(query.toLowerCase()));
    if (results.length === 0) {
        console.log('No matches found.');
        return;
    }
    results.forEach((e, i) => {
        console.log(`[${i+1}] ${e.timestamp}: ${e.text.slice(0, 50)}`);
    });
}

function pasteEntry(index) {
    if (index < 1 || index > history.length) {
        console.log('Invalid index.');
        return;
    }
    const text = history[index-1].text;
    clipboardy.writeSync(text);
    console.log(`Copied to clipboard: ${text.slice(0, 50)}`);
}

function deleteEntry(index) {
    if (index < 1 || index > history.length) {
        console.log('Invalid index.');
        return;
    }
    const removed = history.splice(index-1, 1)[0];
    saveHistory();
    console.log(`Deleted: ${removed.text.slice(0, 50)}`);
}

function clearAll() {
    history = [];
    saveHistory();
    console.log('History cleared.');
}

function exportJSON(filename) {
    fs.writeFileSync(filename, JSON.stringify(history, null, 2));
    console.log(`Exported to ${filename}`);
}

function importJSON(filename) {
    try {
        const data = fs.readFileSync(filename, 'utf8');
        const imported = JSON.parse(data);
        if (Array.isArray(imported)) {
            history = imported;
            saveHistory();
            console.log(`Imported ${history.length} entries from ${filename}`);
        } else {
            console.log('Invalid format: expected list.');
        }
    } catch (e) {
        console.log('File not found or invalid JSON.');
    }
}

const rl = readline.createInterface({
    input: process.stdin,
    output: process.stdout
});

function ask(question) {
    return new Promise(resolve => rl.question(question, resolve));
}

async function main() {
    loadHistory();
    // Monitor clipboard
    let last = await clipboardy.read();
    setInterval(async () => {
        try {
            const current = await clipboardy.read();
            if (current && current !== last) {
                last = current;
                addEntry(current);
            }
        } catch (e) {}
    }, 500);

    console.log('=== Clipboard Manager ===');
    console.log('Monitoring clipboard...');
    console.log('Commands: 1=history, 2=add current, 3=search, 4=paste, 5=delete, 6=clear, 7=export, 8=import, 9=exit');

    while (true) {
        const cmd = await ask('\n> ');
        switch (cmd.trim()) {
            case '1': showHistory(); break;
            case '2':
                const text = await clipboardy.read();
                addEntry(text);
                console.log(`Added: ${text.slice(0, 50)}`);
                break;
            case '3':
                const query = await ask('Search query: ');
                if (query) searchHistory(query);
                break;
            case '4':
                const idxStr = await ask('Enter index: ');
                const idx = parseInt(idxStr);
                if (!isNaN(idx)) pasteEntry(idx);
                break;
            case '5':
                const delStr = await ask('Enter index: ');
                const delIdx = parseInt(delStr);
                if (!isNaN(delIdx)) deleteEntry(delIdx);
                break;
            case '6':
                const confirm = await ask('Clear all history? (y/n): ');
                if (confirm.toLowerCase() === 'y') clearAll();
                break;
            case '7':
                let fname = await ask('Filename (default: export.json): ');
                if (!fname.trim()) fname = 'export.json';
                exportJSON(fname);
                break;
            case '8':
                fname = await ask('Filename: ');
                if (fname) importJSON(fname);
                break;
            case '9':
                console.log('Goodbye!');
                rl.close();
                return;
            default:
                console.log('Invalid command.');
        }
    }
}

main().catch(console.error);
