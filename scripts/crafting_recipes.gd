extends RefCounted

## Shapeless recipes fit the six positions of the 3x2 crafting table.
const RECIPES := [
	{"ingredients": {"mushroom_erdpilz": 1}, "output": "bait_nebelmade", "count": 2},
	{"ingredients": {"fish_grauschlund": 1, "mushroom_schleimpilz": 1}, "output": "bait_krabbenstueck", "count": 2},
	{"ingredients": {"fish_sonnendublone": 1}, "output": "bait_goldflocke", "count": 2},
	{"ingredients": {"fish_sonnenflosse": 1, "mushroom_luftblaetterling": 1}, "output": "bait_seegras", "count": 2},
	{"ingredients": {"fish_tiefenkristall": 1, "fish_gezeitenkern": 1}, "output": "bait_sternenstaub", "count": 1},
]

static func find_recipe(grid: Array) -> Dictionary:
	if grid.size() != 6:
		return {}
	var placed := {}
	for entry in grid:
		var item_id := String(entry)
		if item_id.is_empty():
			continue
		placed[item_id] = int(placed.get(item_id, 0)) + 1
	for recipe in RECIPES:
		if placed == recipe["ingredients"]:
			return recipe
	return {}
