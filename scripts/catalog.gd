extends RefCounted

var buildings = read_table("buildings", ["cost", "w", "h"])
var artists = read_table("artists", ["fee"])


func read_table(table: String, numbers: Array) -> Dictionary:
	var rows = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % table))
	assert(rows is Dictionary and not rows.is_empty())
	for key in rows:
		var row = rows[key]
		assert(key != "" and row.name is String and row.name != "")
		if table == "artists":
			assert(row.genre is String and row.genre != "")
		for field in numbers:
			assert(row[field] is float and row[field] > 0 and row[field] == floor(row[field]))
			row[field] = int(row[field])
	return rows
