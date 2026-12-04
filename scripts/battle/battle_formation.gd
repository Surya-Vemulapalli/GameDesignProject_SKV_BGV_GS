extends Container
## Three combatants form a triangle; four form a square. Each cell includes its full HUD.
const GAP := 12.0
func _get_minimum_size() -> Vector2:
	return Vector2(480, 354)

func _notification(what: int) -> void:
	if what != NOTIFICATION_SORT_CHILDREN:
		return
	var cards: Array[Control] = []
	for child in get_children():
		if child is Control and child.visible:
			cards.append(child)
	var count := cards.size()
	if count == 0:
		return
	var columns := 2 if count <= 4 else 3
	var rows := 2 if count >= 3 else 1
	var cell := Vector2((size.x - GAP * (columns - 1)) / columns, (size.y - GAP * (rows - 1)) / rows)
	for i in count:
		var spot := Vector2((i % columns) * (cell.x + GAP), (i / columns) * (cell.y + GAP))
		if count == 1:
			cell.x = size.x
			spot = Vector2.ZERO
		elif count == 3:
			spot = Vector2((size.x - cell.x) * 0.5, 0) if i == 0 else Vector2((i - 1) * (cell.x + GAP), cell.y + GAP)
		fit_child_in_rect(cards[i], Rect2(spot, cell))
