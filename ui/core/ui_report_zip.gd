class_name UiReportZip
extends RefCounted
## The one-press report zip (A2 criterion 4; docs/ui/report-zip.md; Legal RL-344): the report folder's own files, each cleaned of folder paths, addresses and this computer's account and PC names, read again by the same
## patterns, and written as one zip by the engine's own ZIPPacker. No outside program. The rules are tools/make-report.mjs's, from the same data (ui/data/report_clean.json mirrors Tools' scan; hud_check
## holds them equal): under 9 MB in all and 4 MB a file; logs first, then the newest; a long log keeps its end, an over-large match file is left out and named; anything the scan still finds means no zip.
## Originals are copied, never changed. Nothing is sent anywhere. Nothing here reads or writes the sim.

const README_ROOM := 65536
const LOOK_FIRST := "Not everything private can be caught for certain, so look through the files before you send them."   # Legal's words (RL-344)
const HEAD_CUT := "[the start of this file was left out to keep the report small]\n"


## Make the zip from `dir` (the report folder; the two log copies in it are refreshed from `logs_dir` first) and, when `extra_dir` is given, from that folder too (a LAN kit's "saved" folder). Only files
## the game itself writes are taken, by name (`known_files` in the data, a mirror of tools/report-scan.json knownFiles, matched without case): never anything else a person put there.
## Returns {ok, file (the zip's name, in `dir`), left: [lines], findings: [lines], count}. `names` is {user, pc} (this machine's when empty); `when` is a Time datetime dictionary (now when empty).
static func make(dir: String = UiReportLogs.REPORTS, logs_dir: String = UiReportLogs.LOGS, extra_dir: String = "", names: Dictionary = {}, when: Dictionary = {}) -> Dictionary:
	var out := {"ok": false, "file": "", "left": PackedStringArray(), "findings": PackedStringArray(), "count": 0}
	var cfg: Dictionary = UiReportLogs.config()
	var nm: Dictionary = names if not names.is_empty() else UiReportLogs.machine_names()
	UiReportLogs.copy_into(dir, logs_dir, nm)
	var found: Array = _files(dir, cfg.get("text_extensions", []), cfg.get("known_files", []))
	if extra_dir != "":
		found.append_array(_files(extra_dir, cfg.get("text_extensions", []), cfg.get("known_files", [])))
	var items: Array = []
	var seen: Dictionary = {}
	for f in found:
		var text: String = FileAccess.get_file_as_string(str(f["path"]))
		if text == "":
			continue
		var clean: String = UiReportLogs.clean(text, nm)
		var name: String = UiReportLogs.clean(str(f["name"]), nm).replace("<", "_").replace(">", "_")
		var key: String = str(f["name"]) + "\n" + clean.sha256_text()
		if seen.has(key):
			continue
		seen[key] = true
		items.append({"name": name, "text": clean, "mtime": int(f["mtime"])})
	if items.is_empty():
		return out
	var picked: Dictionary = choose(items, int(cfg.get("per_file_bytes", 4194304)), int(cfg.get("total_bytes", 9437184)))
	var keep: Array = picked["keep"]
	out["left"] = picked["left"]
	var t: Dictionary = when if not when.is_empty() else Time.get_datetime_dict_from_system()
	var stamp := "%04d%02d%02d-%02d%02d%02d" % [int(t["year"]), int(t["month"]), int(t["day"]), int(t["hour"]), int(t["minute"]), int(t["second"])]
	var readme: String = UiReportLogs.clean(readme_text(stamp, keep, out["left"]), nm)
	# The scan reads the cleaned copies, the note and every file name inside: anything left means no zip.
	var findings := PackedStringArray()
	for k in keep + [{"name": "README.txt", "text": readme}]:
		for hit in UiReportLogs.findings(str(k["text"]), nm):
			findings.append("%s:%s" % [str(k["name"]), str(hit)])
		if not UiReportLogs.findings(str(k["name"]), nm).is_empty():
			findings.append("a file name")
	if not findings.is_empty():
		out["findings"] = findings
		return out
	var file: String = "orb-report-%s.zip" % stamp
	var n := 2
	while FileAccess.file_exists(dir.path_join(file)):
		file = "orb-report-%s-%d.zip" % [stamp, n]
		n += 1
	var zip := ZIPPacker.new()
	if zip.open(dir.path_join(file)) != OK:
		return out
	var entries: Array = [{"name": "README.txt", "text": readme}] + keep
	for e in entries:
		if zip.start_file("report/" + str(e["name"])) != OK or zip.write_file(str(e["text"]).to_utf8_buffer()) != OK or zip.close_file() != OK:
			zip.close()
			DirAccess.remove_absolute(ProjectSettings.globalize_path(dir.path_join(file)))
			return out
	zip.close()
	out["ok"] = true
	out["file"] = file
	out["count"] = keep.size()
	return out


## The files of one folder (not its sub-folders) with a text type and a name one of `only`'s expressions matches: [{path, name, mtime}]. No expression, no file.
static func _files(dir: String, extensions: Array, only: Array) -> Array:
	var out: Array = []
	if not DirAccess.dir_exists_absolute(dir):
		return out
	var rules: Array = []
	for p in only:
		var rx := RegEx.new()
		if rx.compile("(?i)" + str(p)) == OK:   # without case, as make-report reads the same list
			rules.append(rx)
	for name in DirAccess.get_files_at(dir):
		if not extensions.has("." + name.get_extension().to_lower()):
			continue
		if not rules.any(func(r): return (r as RegEx).search(name) != null):
			continue
		var path: String = dir.path_join(name)
		out.append({"path": path, "name": name, "mtime": FileAccess.get_modified_time(path)})
	return out


## The end of a long text, from a line start, no more than `limit` bytes.
static func tail_text(text: String, limit: int) -> String:
	var bytes: PackedByteArray = text.to_utf8_buffer()
	if bytes.size() <= limit:
		return text
	var cut: PackedByteArray = bytes.slice(bytes.size() - maxi(0, limit - HEAD_CUT.length() - 4))
	var nl: int = cut.find(10)
	return HEAD_CUT + (cut.slice(nl + 1) if nl >= 0 else cut).get_string_from_utf8()


## What goes in and what is left out, from [{name, text, mtime}] already cleaned: logs first, then the newest, within the limits. Returns {keep, left (lines), total}.
static func choose(items: Array, per_file: int, total_limit: int) -> Dictionary:
	var rank := func(i: Dictionary) -> int: return 0 if ["log", "txt"].has(str(i["name"]).get_extension().to_lower()) else 1
	var sorted: Array = items.duplicate()
	sorted.sort_custom(func(a, b):
		if rank.call(a) != rank.call(b):
			return rank.call(a) < rank.call(b)
		if int(a["mtime"]) != int(b["mtime"]):
			return int(a["mtime"]) > int(b["mtime"])
		return str(a["name"]) < str(b["name"]))
	var keep: Array = []
	var left := PackedStringArray()
	var used: Dictionary = {}
	var total := 0
	for i in sorted:
		var text: String = str(i["text"])
		if text.to_utf8_buffer().size() > per_file:
			if rank.call(i) != 0:
				left.append("%s: over %d MB" % [str(i["name"]), roundi(per_file / 1048576.0)])
				continue
			text = tail_text(text, per_file)
		var size: int = text.to_utf8_buffer().size()
		if total + size > total_limit - README_ROOM:
			left.append("%s: the report was full (newer files went in first)" % str(i["name"]))
			continue
		var name: String = str(i["name"])
		var n := 2
		while used.has(name.to_lower()):
			var ext: String = str(i["name"]).get_extension()
			name = "%s-%d%s" % [str(i["name"]).get_basename(), n, ("." + ext) if ext != "" else ""]
			n += 1
		used[name.to_lower()] = true
		total += size
		keep.append({"name": name, "text": text, "mtime": i["mtime"]})
	return {"keep": keep, "left": left, "total": total}


## The zip's own note: make-report's words (tools/make-report.mjs readmeText) with Legal's look-before-you-send sentence (RL-344).
static func readme_text(stamp: String, keep: Array, left: PackedStringArray) -> String:
	var lines := PackedStringArray(["Orb Combat EX: a report, made %s" % stamp, "",
		"Nothing in it was sent anywhere. You choose whether to post the zip, and where you were asked to post it.",
		"Folder paths, network addresses and this computer's account and machine names were taken out of the copies. Your own files were not changed.",
		LOOK_FIRST, "", "FILES"])
	for f in keep:
		lines.append("  %s  %d KB" % [str(f["name"]), roundi(str(f["text"]).to_utf8_buffer().size() / 1024.0)])
	if not left.is_empty():
		lines.append("")
		lines.append("LEFT OUT")
		for l in left:
			lines.append("  " + l)
	lines.append("")
	return "\r\n".join(lines)
