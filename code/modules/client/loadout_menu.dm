/// TGUI Loadout Menu - Opened from character preferences to select loadout items within a point budget.
/// Uses a name-keyed associative list (gear_list) with per-item metadata for color, custom name, and custom description.
/// Based on Bay / Eris / Sojourn loadout menu with a different UI but the same save format.
#define LOADOUT_MAX_POINTS 10
#define LOADOUT_MAX_NAME_LEN 64
#define LOADOUT_MAX_DESC_LEN 1024
#define LOADOUT_TRIUMPH_DISCOUNT 3 // donators get this many triumph points free in loadout
#define LOADOUT_DONATOR_BONUS 5 // donators get this many extra loadout points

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

/datum/loadout_menu
	var/client/owner
	var/list/gear_list = list()
	var/preview = FALSE

/datum/loadout_menu/New(client/C)
	owner = C
	if(C?.prefs)
		// Deep copy so we don't modify prefs until it is confirmed
		gear_list = deepCopyList(C.prefs.gear_list)

/datum/loadout_menu/Destroy()
	owner = null
	return ..()

/datum/loadout_menu/ui_state(mob/user)
	return GLOB.always_state

/datum/loadout_menu/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "LoadoutMenu", "Loadout")
		ui.open()

/datum/loadout_menu/ui_assets(mob/user)
	return list(
		get_asset_datum(/datum/asset/spritesheet/loadout_items),
	)

/datum/loadout_menu/ui_static_data(mob/user)
	var/list/data = list()
	var/datum/asset/spritesheet/spritesheet = get_asset_datum(/datum/asset/spritesheet/loadout_items)

	// Build category list and items catalog - this won't change during the session
	var/list/categories = list()
	var/list/items = list()

	for(var/item_name as anything in GLOB.loadout_items_by_name)
		var/datum/loadout_item/LI = GLOB.loadout_items_by_name[item_name]
		if(LI.donoritem && !LI.donator_ckey_check(user.ckey, user?.client))
			continue

		var/cat = LI.sort_category
		categories |= cat

		// Detect color channels dynamically from the item's compiled defaults
		var/obj/item/target = LI.path
		var/list/color_channels = list("primary")
		if(ispath(LI.path, /obj/item))
			if(initial(target.detail_tag))
				color_channels += "detail"
			if(initial(target.altdetail_tag))
				color_channels += "altdetail"

		if(LI.name == "Parent loadout datum")
			continue

		var/list/entry = list(
			"name" = LI.name,
			"desc" = LI.desc,
			"category" = cat,
			"sub_category" = LI.sub_category,
			"cost" = LI.cost,
			"triumph_cost" = LI.triumph_cost,
			"color_channels" = color_channels
		)
		var/sprite_name = LI.path && loadout_sprite_name(LI.path)
		var/list/sprite_data = sprite_name && spritesheet.sprites[sprite_name]
		if(sprite_data)
			var/list/dimensions = splittext(sprite_data[1], "x")
			entry["icon"] = spritesheet.icon_class_name(sprite_name)
			entry["icon_width"] = text2num(dimensions[1])
			entry["icon_height"] = text2num(dimensions[2])
		items += list(entry)

	var/donator = (is_donator(user.ckey) || user.client?.holder)
	var/list/ordered_categories = list()
	for(var/category in GLOB.loadout_category_order)
		if(category in categories)
			ordered_categories += category
	ordered_categories |= categories
	data["categories"] = ordered_categories
	data["items"] = items
	data["max_points"] = LOADOUT_MAX_POINTS + (donator ? LOADOUT_DONATOR_BONUS : 0)
	data["is_donator"] = donator
	data["triumph_discount"] = donator ? LOADOUT_TRIUMPH_DISCOUNT : 0
	data["donator_bonus"] = donator ? LOADOUT_DONATOR_BONUS : 0
	return data

/datum/loadout_menu/ui_data(mob/user)
	var/list/data = list()

	// Current selections with metadata
	var/list/selected = list()
	var/total_cost = 0
	var/total_triumph_cost = 0
	for(var/item_name in gear_list)
		var/datum/loadout_item/LI = GLOB.loadout_items_by_name[item_name]
		if(!LI)
			continue
		total_cost += LI.cost
		if(LI.triumph_cost)
			total_triumph_cost += LI.triumph_cost
		var/list/meta = gear_list[item_name]
		if(!islist(meta))
			meta = list()
		if(meta["custom_name"] && !meta["custom_name_parsed"]) // handling for older savefiles
			meta["custom_name_parsed"] = sanitize(meta["custom_name"])
			gear_list[item_name] = meta
		if(meta["custom_desc"] && !meta["custom_desc_parsed"]) // handling for older savefiles
			meta["custom_desc_parsed"] = html_encode(meta["custom_desc"])
			gear_list[item_name] = meta
		selected += list(list(
			"name" = item_name,
			"color" = meta["color"],
			"detail_color" = meta["detail_color"],
			"altdetail_color" = meta["altdetail_color"],
			"custom_name" = meta["custom_name"],
			"custom_name_parsed" = meta["custom_name_parsed"],
			"custom_desc" = meta["custom_desc"],
			"custom_desc_parsed" = meta["custom_desc_parsed"]
		))

	var/triumph_discount = (is_donator(user.ckey) || user?.client?.holder) ? LOADOUT_TRIUMPH_DISCOUNT : 0
	data["selected"] = selected
	data["total_cost"] = total_cost
	data["total_triumph_cost"] = total_triumph_cost
	data["effective_triumph_cost"] = max(0, total_triumph_cost - triumph_discount)
	data["player_triumphs"] = user.get_triumphs() || 0
	data["preview"] = preview
	return data

/datum/loadout_menu/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..())
		return TRUE

	switch(action)
		if("toggle_item")
			var/item_name = params["name"]
			if(!item_name)
				return TRUE
			if(item_name in gear_list)
				gear_list -= item_name
			else
				var/datum/loadout_item/LI = GLOB.loadout_items_by_name[item_name]
				if(!LI)
					return TRUE
				var/total_cost = 0
				for(var/existing_name in gear_list)
					var/datum/loadout_item/existing = GLOB.loadout_items_by_name[existing_name]
					if(existing)
						total_cost += existing.cost
				var/max_points = LOADOUT_MAX_POINTS + ((is_donator(owner?.ckey) || owner?.holder) ? LOADOUT_DONATOR_BONUS : 0)
				if((total_cost + LI.cost) <= max_points)
					gear_list[item_name] = list()
			return TRUE

		if("set_color", "set_detail_color", "set_altdetail_color")
			var/item_name = params["name"]
			if(!item_name || !(item_name in gear_list))
				return TRUE
			var/list/meta = gear_list[item_name]
			if(!islist(meta))
				meta = list()
				gear_list[item_name] = meta
			// Determine which meta key to set
			var/meta_key
			var/title
			switch(action)
				if("set_color")
					meta_key = "color"
					title = "Main Color"
				if("set_detail_color")
					meta_key = "detail_color"
					title = "Detail Color"
				if("set_altdetail_color")
					meta_key = "altdetail_color"
					title = "Alt. Detail Color"
			if(params["clear"])
				meta -= meta_key
			else
				// Open color picker modal with dye presets
				var/current = meta[meta_key] || "#FFFFFF"
				var/picked = tgui_color_picker(ui.user, "Choose color for [item_name]", "Loadout Item [title]", current, named_presets = COLOR_MAP)
				if(picked)
					meta[meta_key] = picked
			return TRUE

		if("set_custom_name")
			var/item_name = params["name"]
			var/custom_name = params["custom_name"]
			if(!item_name || !(item_name in gear_list))
				return TRUE
			var/list/meta = gear_list[item_name]
			if(!islist(meta))
				meta = list()
				gear_list[item_name] = meta
			custom_name = replacetext(custom_name, "\n", "")
			if(custom_name)
				meta["custom_name"] = copytext(custom_name, 1, LOADOUT_MAX_NAME_LEN + 1)
				meta["custom_name_parsed"] = parsemarkdown_basic(html_encode(meta["custom_name"]), limited = TRUE)
				if(findtext(meta["custom_name_parsed"], "\\improper") == 1) // \improper at the start of a string - convert it to a byond macro
					meta["custom_name_parsed"] = ("\improper"+copytext(meta["custom_name_parsed"], 10)) // this is useful for when you have lowercase text encased in markdown tags
			else
				meta -= "custom_name"
				meta -= "custom_name_parsed"
			return TRUE

		if("set_custom_desc")
			var/item_name = params["name"]
			var/custom_desc = params["custom_desc"]
			if(!item_name || !(item_name in gear_list))
				return TRUE
			var/list/meta = gear_list[item_name]
			if(!islist(meta))
				meta = list()
				gear_list[item_name] = meta
			if(custom_desc)
				meta["custom_desc"] = copytext(custom_desc, 1, LOADOUT_MAX_DESC_LEN + 1)
				meta["custom_desc_parsed"] = parsemarkdown_basic(html_encode(meta["custom_desc"]))
				meta["custom_desc_parsed"] = replacetext(meta["custom_desc_parsed"], "\n", "<br/>") // markdown processor eats newlines otherwise
			else
				meta -= "custom_desc"
				meta -= "custom_desc_parsed"
			return TRUE

		if("clear_all")
			gear_list.Cut()
			return TRUE

		if("confirm")
			if(owner?.prefs)
				owner.prefs.gear_list = gear_list
				owner.prefs.save_character()
				owner.prefs.update_pref_data_for_all_viewers()
			ui.close()
			return TRUE

		if("preview")
			preview = !preview

#undef LOADOUT_MAX_POINTS
#undef LOADOUT_MAX_NAME_LEN
#undef LOADOUT_MAX_DESC_LEN
#undef LOADOUT_TRIUMPH_DISCOUNT
#undef LOADOUT_DONATOR_BONUS
