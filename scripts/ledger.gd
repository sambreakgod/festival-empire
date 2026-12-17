extends RefCounted

const INITIAL = 400000
var cash := INITIAL
var unlimited := false
var entries := []


func can_spend(cost: int) -> bool:
	return unlimited or cash >= cost


func post(event: int, category: String, amount: int) -> bool:
	if amount < 0 and not can_spend(-amount):
		return false
	if not unlimited:
		cash += amount
	entries.append({"event": event, "category": category, "amount": amount})
	return true


func totals(event: int) -> Dictionary:
	var result = {"build": 0, "artists": 0, "tickets": 0, "food": 0, "net": 0}
	for entry in entries:
		if entry.event == event:
			result[entry.category] += entry.amount
			result.net += entry.amount
	return result
