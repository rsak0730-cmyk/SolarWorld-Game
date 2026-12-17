class_name ItemDB
extends RefCounted
## Static item and recipe database for SolarWorld.

const ITEMS: Dictionary = {
	"wood": {"name": "Wood", "category": "resource", "stack": 99, "desc": "Cut from trees. Used in almost every recipe."},
	"stone": {"name": "Stone", "category": "resource", "stack": 99, "desc": "Hard rock for tools, walls and foundations."},
	"fiber": {"name": "Plant Fiber", "category": "resource", "stack": 99, "desc": "Soft plant material for rope and clothes."},
	"berry": {"name": "Berry", "category": "food", "stack": 99, "desc": "Sweet wild food. Restores a little hunger."},
	"ore": {"name": "Iron Ore", "category": "resource", "stack": 99, "desc": "Raw ore that can be smelted into iron."},
	"seed": {"name": "Wheat Seed", "category": "farming", "stack": 99, "desc": "Plant on a farm plot to grow wheat."},
	"wheat": {"name": "Wheat", "category": "farming", "stack": 99, "desc": "Grain harvested from a ripe crop."},
	"plank": {"name": "Plank", "category": "processed", "stack": 99, "desc": "Cut wood for building."},
	"iron_ingot": {"name": "Iron Ingot", "category": "processed", "stack": 99, "desc": "Smelted iron for machines."},
	"flour": {"name": "Flour", "category": "processed", "stack": 99, "desc": "Milled wheat. Used to bake bread."},
	"bread": {"name": "Bread", "category": "food", "stack": 99, "desc": "Baked food. Restores much more hunger."},
	"solar_panel": {"name": "Solar Panel", "category": "energy", "stack": 20, "desc": "Makes power from sunlight."},
	"wind_turbine": {"name": "Wind Turbine", "category": "energy", "stack": 20, "desc": "Makes power from wind, day and night."},
	"battery": {"name": "Battery", "category": "energy", "stack": 20, "desc": "Stores power for later use."},
	"farm_plot": {"name": "Farm Plot", "category": "building", "stack": 20, "desc": "Soil bed for crops."},
	"fence": {"name": "Fence", "category": "building", "stack": 50, "desc": "Simple decorative fence."},
	"fish": {"name": "River Fish", "category": "food", "stack": 99, "desc": "Caught in rivers and lakes."},
	"egg": {"name": "Egg", "category": "food", "stack": 99, "desc": "Laid by a well-fed sunfowl. Good food."},
	"milk": {"name": "Skydeer Milk", "category": "food", "stack": 99, "desc": "Sweet milk from a happy skydeer."},
}

const RECIPES: Dictionary = {
	"plank": {"input": {"wood": 2}, "output": {"plank": 1}, "station": "hand"},
	"fence": {"input": {"plank": 2}, "output": {"fence": 1}, "station": "hand"},
	"farm_plot": {"input": {"plank": 2, "fiber": 2}, "output": {"farm_plot": 1}, "station": "hand"},
	"solar_panel": {"input": {"plank": 2, "ore": 2, "fiber": 1}, "output": {"solar_panel": 1}, "station": "workbench"},
	"wind_turbine": {"input": {"plank": 2, "iron_ingot": 2, "fiber": 2}, "output": {"wind_turbine": 1}, "station": "workbench"},
	"battery": {"input": {"iron_ingot": 2, "stone": 2}, "output": {"battery": 1}, "station": "workbench"},
	"iron_ingot": {"input": {"ore": 2, "wood": 1}, "output": {"iron_ingot": 1}, "station": "smelter"},
	"flour": {"input": {"wheat": 1}, "output": {"flour": 1}, "station": "mill"},
	"bread": {"input": {"flour": 1, "berry": 1}, "output": {"bread": 1}, "station": "oven"},
}


static func item_name(id: String) -> String:
	return ITEMS.get(id, {}).get("name", id)


static func item_desc(id: String) -> String:
	return ITEMS.get(id, {}).get("desc", "")


static func stack_size(id: String) -> int:
	return int(ITEMS.get(id, {}).get("stack", 99))
