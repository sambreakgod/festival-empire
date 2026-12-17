extends RefCounted

const SLOT_SECONDS = 30.0
const LIMIT = 50
const MIN_PRICE = 500
const MAX_PRICE = 6000
var id := 1
var ticket := 2500
var slots := ["", "", ""]
var elapsed := 0.0
var live := false
var admitted := 0


func current_slot() -> int:
	return mini(int(elapsed / SLOT_SECONDS), slots.size() - 1)


func clock() -> String:
	var minutes = int(elapsed * 60 / SLOT_SECONDS)
	return "%02d:%02d" % [18 + minutes / 60, minutes % 60]


func book(slot: int, artist: String, catalog, ledger) -> String:
	if live or slot < 0 or slot >= slots.size():
		return "Invalid time."
	if artist == "":
		if slots[slot] != "":
			ledger.post(id, "artists", catalog.artists[slots[slot]].fee)
	elif not catalog.artists.has(artist) or slots[slot] != "" or slots.has(artist):
		return "Choose a different act or an empty slot."
	elif not ledger.post(id, "artists", -catalog.artists[artist].fee):
		return "Not enough cash for this act."
	slots[slot] = artist
	return ""
