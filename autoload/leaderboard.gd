extends Node
## Local 3-letter arcade leaderboard, registered as the "Leaderboard" autoload.
## Saved as JSON at user://leaderboard.json. On the web build user:// lives in the browser's
## IndexedDB and Godot syncs it when the file is closed, so scores survive page reloads.
## A fresh install is seeded with fun default records so the expo board is never empty.

signal changed

const DEFAULT_PATH := "user://leaderboard.json"
const MAX_ENTRIES := 10
const NAME_LEN := 3
## [name, score, survival time in seconds, agent]
const DEFAULTS := [
	["JET", 66500, 612.4, "hyper"],
	["C9!", 41800, 431.9, "cloud"],
	["GC!", 22500, 288.2, "iron"],
	["BUG", 9800, 164.0, "cloud"],
	["NPE", 4200, 97.5, "iron"],
	["404", 404, 21.0, "hyper"],
]

var path := DEFAULT_PATH
var entries: Array[Dictionary] = []


func _ready() -> void:
	load_board()


## Point at another file (tests) and reload.
func use_path(p: String) -> void:
	path = p
	load_board()


func load_board() -> void:
	entries.clear()
	if FileAccess.file_exists(path):
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if data is Dictionary and data.get("entries") is Array:
			for e: Variant in data["entries"]:
				if e is Dictionary and e.has("name") and e.has("score"):
					entries.append(_entry(String(e["name"]), int(e["score"]), float(e.get("time", 0.0)),
						String(e.get("agent", "cloud")), String(e.get("date", ""))))
		_sort()
	if entries.is_empty():
		reset_to_defaults()
	changed.emit()


func reset_to_defaults() -> void:
	entries.clear()
	var today := Time.get_date_string_from_system()
	for d: Array in DEFAULTS:
		entries.append(_entry(d[0], d[1], d[2], d[3], today))
	_sort()
	save_board()


func save_board() -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("Leaderboard: cannot write %s (%s)" % [path, error_string(FileAccess.get_open_error())])
		return false
	f.store_string(JSON.stringify({"version": 1, "entries": entries}, "\t"))
	f.close()
	return true


func qualifies(score: int) -> bool:
	if Game.demo_mode:
		return false
	return score > 0 and (entries.size() < MAX_ENTRIES or score > int(entries[-1]["score"]))


## Inserts and saves. Returns the 0-based position, or -1 if it didn't make the board.
func add_entry(name: String, score: int, time := 0.0, agent := "cloud") -> int:
	if Game.demo_mode or not qualifies(score):
		return -1
	var e := _entry(name, score, time, agent, Time.get_date_string_from_system())
	var pos := entries.size()
	for i in entries.size():
		if score > int(entries[i]["score"]):
			pos = i
			break
	entries.insert(pos, e)
	if entries.size() > MAX_ENTRIES:
		entries.resize(MAX_ENTRIES)
	save_board()
	changed.emit()
	return pos


func best_score() -> int:
	return int(entries[0]["score"]) if not entries.is_empty() else 0


## Top n entries set today (local date).
func today_top(n := 3) -> Array[Dictionary]:
	var today := Time.get_date_string_from_system()
	var out: Array[Dictionary] = []
	for e in entries:
		if e["date"] == today:
			out.append(e)
			if out.size() >= n:
				break
	return out


static func sanitize_name(name: String) -> String:
	var out := ""
	for ch in name.to_upper():
		if PixelFont.GLYPHS.has(ch) and ch != " ":
			out += ch
	return (out + "AAA").substr(0, NAME_LEN) if out.length() < NAME_LEN else out.substr(0, NAME_LEN)


func _entry(name: String, score: int, time: float, agent: String, date: String) -> Dictionary:
	return {"name": sanitize_name(name), "score": score, "time": snappedf(time, 0.01), "agent": agent, "date": date}


func _sort() -> void:
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["score"]) > int(b["score"]))
	if entries.size() > MAX_ENTRIES:
		entries.resize(MAX_ENTRIES)
