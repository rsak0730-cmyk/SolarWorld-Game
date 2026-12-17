class_name Inventory
extends RefCounted
## Persistent inventory with stacking and a total item capacity.
## Pure logic so it can be unit tested without the scene tree.

signal changed

const DEFAULT_CAPACITY: int = 200

var capacity: int = DEFAULT_CAPACITY
var _items: Dictionary = {}


func add(item_id: String, amount: int) -> int:
	## Adds up to amount items. Returns the number that fit.
	if amount <= 0 or not ItemDB.ITEMS.has(item_id):
		return 0
	var space: int = max(0, capacity - total_count())
	var added: int = min(amount, space)
	if added > 0:
		_items[item_id] = int(_items.get(item_id, 0)) + added
		changed.emit()
	return added


func remove(item_id: String, amount: int) -> bool:
	## Removes amount items only if enough exist. All-or-nothing.
	if amount <= 0:
		return false
	var have: int = int(_items.get(item_id, 0))
	if have < amount:
		return false
	if have == amount:
		_items.erase(item_id)
	else:
		_items[item_id] = have - amount
	changed.emit()
	return true


func count(item_id: String) -> int:
	return int(_items.get(item_id, 0))


func has_all(costs: Dictionary) -> bool:
	for id in costs:
		if count(id) < int(costs[id]):
			return false
	return true


func remove_all(costs: Dictionary) -> bool:
	if not has_all(costs):
		return false
	for id in costs:
		remove(id, int(costs[id]))
	return true


func total_count() -> int:
	var total: int = 0
	for id in _items:
		total += int(_items[id])
	return total


func all_items() -> Dictionary:
	return _items.duplicate(true)


func clear() -> void:
	_items.clear()
	changed.emit()


func to_dict() -> Dictionary:
	return {"items": all_items()}


func from_dict(data: Dictionary) -> void:
	_items.clear()
	var raw: Dictionary = data.get("items", {})
	for id in raw:
		if ItemDB.ITEMS.has(id) and int(raw[id]) > 0:
			_items[id] = int(raw[id])
	changed.emit()
