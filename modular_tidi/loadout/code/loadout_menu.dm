GLOBAL_LIST_INIT(loadout_category_order, list(
	"Headwear",
	"Upperwear",
	"Lowerwear",
	"Footwear",
	"Outerwear",
	"Accessories",
	"Jewelry",
	"Tools",
	"Misc",
	"Caparison",
	"Triumphs",
	"Donator",
))

// One sprite per unique loadout item typepath, shown beside each entry in the menu.
/datum/asset/spritesheet/loadout_items
	name = "loadout_items"

/datum/asset/spritesheet/loadout_items/create_spritesheets()
	var/list/seen_paths = list()
	for(var/loadout_type in GLOB.loadout_items)
		var/datum/loadout_item/loadout_item = GLOB.loadout_items[loadout_type]
		var/obj/item/item_path = loadout_item?.path
		if(!ispath(item_path, /obj/item) || seen_paths[item_path])
			continue
		seen_paths[item_path] = TRUE

		var/item_icon = initial(item_path.icon)
		var/item_icon_state = initial(item_path.icon_state)
		if(!item_icon || !item_icon_state || !icon_exists(item_icon, item_icon_state))
			continue

		Insert(loadout_sprite_name(item_path), item_icon, item_icon_state)

/proc/loadout_sprite_name(item_path)
	return sanitize_css_class_name("loadout_[item_path]")

/datum/loadout_menu/ui_assets(mob/user)
	return list(
		get_asset_datum(/datum/asset/spritesheet/loadout_items),
	)

/datum/loadout_menu/ui_static_data(mob/user)
	. = ..()
	var/datum/asset/spritesheet/spritesheet = get_asset_datum(/datum/asset/spritesheet/loadout_items)
	for(var/list/entry as anything in .["items"])
		var/datum/loadout_item/loadout_item = GLOB.loadout_items_by_name[entry["name"]]
		if(!loadout_item)
			continue
		entry["sub_category"] = loadout_item.sub_category

		var/sprite_name = loadout_item.path && loadout_sprite_name(loadout_item.path)
		var/list/sprite_data = sprite_name && spritesheet.sprites[sprite_name]
		if(!sprite_data)
			continue
		entry["icon"] = spritesheet.icon_class_name(sprite_name)
		var/list/dimensions = splittext(sprite_data[1], "x")
		entry["icon_width"] = text2num(dimensions[1])
		entry["icon_height"] = text2num(dimensions[2])

	var/list/discovered = .["categories"]
	var/list/ordered = list()
	for(var/category in GLOB.loadout_category_order)
		if(category in discovered)
			ordered += category
	ordered |= discovered
	.["categories"] = ordered
