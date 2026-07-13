# clipboard.rb
require 'json'
require 'time'
require 'thread'

begin
  require 'clipboard'
rescue LoadError
  puts "Please install: gem install clipboard"
  exit(1)
end

HISTORY_FILE = 'clipboard_history.json'
MAX_HISTORY = 100
$history = []
$last_clipboard = ''

def load_history
  $history = JSON.parse(File.read(HISTORY_FILE)) rescue []
end

def save_history
  File.write(HISTORY_FILE, JSON.pretty_generate($history))
end

def add_entry(text)
  return if text.nil? || text.strip.empty?
  return if $history.first && $history.first['text'] == text
  entry = {
    'id' => Time.now.to_i,
    'text' => text,
    'timestamp' => Time.now.iso8601
  }
  $history.unshift(entry)
  $history.pop if $history.size > MAX_HISTORY
  save_history
end

def show_history
  if $history.empty?
    puts 'History is empty.'
    return
  end
  $history.each_with_index do |e, i|
    puts "[#{i+1}] #{e['timestamp']}: #{e['text'][0..50]}"
  end
end

def search_history(query)
  results = $history.select { |e| e['text'].downcase.include?(query.downcase) }
  if results.empty?
    puts 'No matches found.'
    return
  end
  results.each_with_index do |e, i|
    puts "[#{i+1}] #{e['timestamp']}: #{e['text'][0..50]}"
  end
end

def paste_entry(index)
  if index < 1 || index > $history.size
    puts 'Invalid index.'
    return
  end
  text = $history[index-1]['text']
  Clipboard.copy(text)
  puts "Copied to clipboard: #{text[0..50]}"
end

def delete_entry(index)
  if index < 1 || index > $history.size
    puts 'Invalid index.'
    return
  end
  removed = $history.delete_at(index-1)
  save_history
  puts "Deleted: #{removed['text'][0..50]}"
end

def clear_all
  $history.clear
  save_history
  puts 'History cleared.'
end

def export_json(filename)
  File.write(filename, JSON.pretty_generate($history))
  puts "Exported to #{filename}"
end

def import_json(filename)
  data = JSON.parse(File.read(filename))
  if data.is_a?(Array)
    $history = data
    save_history
    puts "Imported #{$history.size} entries from #{filename}"
  else
    puts 'Invalid format.'
  end
rescue => e
  puts "Error: #{e.message}"
end

def main
  load_history
  $last_clipboard = Clipboard.paste

  # Monitor thread
  Thread.new do
    loop do
      begin
        current = Clipboard.paste
        if current && current != $last_clipboard && !current.empty?
          $last_clipboard = current
          add_entry(current)
        end
        sleep 0.5
      rescue
      end
    end
  end

  puts "=== Clipboard Manager ==="
  puts "Monitoring clipboard..."
  puts "Commands: 1=history, 2=add current, 3=search, 4=paste, 5=delete, 6=clear, 7=export, 8=import, 9=exit"

  loop do
    print "\n> "
    cmd = gets.chomp.strip
    case cmd
    when '1'
      show_history
    when '2'
      text = Clipboard.paste
      add_entry(text)
      puts "Added: #{text[0..50]}"
    when '3'
      print 'Search query: '
      query = gets.chomp.strip
      search_history(query) unless query.empty?
    when '4'
      print 'Enter index: '
      idx = gets.to_i
      paste_entry(idx)
    when '5'
      print 'Enter index: '
      idx = gets.to_i
      delete_entry(idx)
    when '6'
      print 'Clear all history? (y/n): '
      confirm = gets.chomp.downcase
      clear_all if confirm == 'y'
    when '7'
      print 'Filename (default: export.json): '
      fname = gets.chomp.strip
      fname = 'export.json' if fname.empty?
      export_json(fname)
    when '8'
      print 'Filename: '
      fname = gets.chomp.strip
      import_json(fname) unless fname.empty?
    when '9'
      puts 'Goodbye!'
      break
    else
      puts 'Invalid command.'
    end
  end
end

main if __FILE__ == $0
