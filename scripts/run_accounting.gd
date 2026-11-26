extends RefCounted

var income: = {}
var spending: = 0

func record(source: String, amount: int) -> void :
	if amount >= 0:
		income[source] = int(income.get(source, 0)) + amount
	else:
		spending -= amount

func summary() -> Dictionary:
	var gross: = 0
	for amount in income.values():
		gross += amount
	return {"income": income.duplicate(), "gross": gross, "spending": spending, "net": gross - spending}
