/proc/horde_supply_kinds()
	var/static/list/kinds = list(
		/obj/item/natural/bundle/cloth/bandage = HORDE_SUPPLY_MEDICINE,
		/obj/item/natural/cloth/bandage = HORDE_SUPPLY_MEDICINE,
		/obj/item/needle = HORDE_SUPPLY_MEDICINE,
		/obj/item/natural/bundle/cloth = HORDE_SUPPLY_MEDICINE,
		/obj/item/natural/cloth = HORDE_SUPPLY_MEDICINE,
		/obj/item/reagent_containers/glass/bottle/rogue/healthpot = HORDE_SUPPLY_POTIONS,
		/obj/item/reagent_containers/glass/bottle/rogue/antidote = HORDE_SUPPLY_POTIONS,
		/obj/item/reagent_containers/glass/bottle/rogue/beer = HORDE_SUPPLY_ALCOHOL,
		/obj/item/reagent_containers/glass/bottle/rogue/wine = HORDE_SUPPLY_ALCOHOL,
		/obj/item/reagent_containers/food/snacks = HORDE_SUPPLY_FOOD,
		/obj/item/rogueweapon/handsaw = HORDE_SUPPLY_TOOLS,
		/obj/item/rogueweapon/hammer = HORDE_SUPPLY_TOOLS,
		/obj/item/rogueweapon/stoneaxe = HORDE_SUPPLY_TOOLS,
		/obj/item/rogueweapon/shovel = HORDE_SUPPLY_TOOLS,
		/obj/item/rogueweapon/pick = HORDE_SUPPLY_TOOLS,
		/obj/item/flint = HORDE_SUPPLY_TOOLS,
		/obj/item/rope = HORDE_SUPPLY_TOOLS,
		/obj/item/natural/wood/plank = HORDE_SUPPLY_MATERIALS,
		/obj/item/grown/log/tree = HORDE_SUPPLY_MATERIALS,
		/obj/item/natural/stoneblock = HORDE_SUPPLY_MATERIALS,
		/obj/item/natural/stone = HORDE_SUPPLY_MATERIALS,
		/obj/item/construction = HORDE_SUPPLY_MATERIALS,
		/obj/item/natural/fibers = HORDE_SUPPLY_MATERIALS,
		/obj/item/natural/bundle/fibers = HORDE_SUPPLY_MATERIALS,
		/obj/item/natural/bundle/stick = HORDE_SUPPLY_MATERIALS,
	)
	return kinds

/proc/horde_provision_shares(level)
	var/static/list/shares = list(
		HORDE_PROVISIONS_MODERATE = list(
			HORDE_SUPPLY_TOOLS = 1,
			HORDE_SUPPLY_MATERIALS = 0,
			HORDE_SUPPLY_FOOD = 1 / 2,
			HORDE_SUPPLY_WATER = 1 / 2,
			HORDE_SUPPLY_ALCOHOL = 1 / 2,
			HORDE_SUPPLY_POTIONS = 1 / 2,
			HORDE_SUPPLY_MEDICINE = 1 / 2,
		),
		HORDE_PROVISIONS_SPARSE = list(
			HORDE_SUPPLY_TOOLS = 0,
			HORDE_SUPPLY_MATERIALS = 0,
			HORDE_SUPPLY_FOOD = 1 / 8,
			HORDE_SUPPLY_WATER = 1 / 8,
			HORDE_SUPPLY_ALCOHOL = 0,
			HORDE_SUPPLY_POTIONS = 0,
			HORDE_SUPPLY_MEDICINE = 1 / 8,
		),
	)
	return shares[level]

/proc/horde_provision_effects(level)
	var/list/shares = horde_provision_shares(level)
	if(!shares)
		return list("The lodge keeps all of its starting supplies.")
	. = list("Share of the lodge's starting supplies that is kept:")
	for(var/kind in shares)
		. += "[capitalize(kind)]: [round(shares[kind] * 100, 0.1)]%"

/proc/horde_water_store(atom/movable/thing)
	return (istype(thing, /obj/structure/fermentation_keg) || istype(thing, /obj/item/roguebin)) && thing.reagents?.get_reagent_amount(/datum/reagent/water) > 0

/proc/horde_supply_units(atom/movable/thing, kind)
	if(kind == HORDE_SUPPLY_WATER)
		return thing.reagents.get_reagent_amount(/datum/reagent/water)
	if(istype(thing, /obj/item/natural/bundle))
		var/obj/item/natural/bundle/bundle = thing
		return bundle.amount
	return 1

/proc/horde_stock(list/turf/rooms)
	var/list/found = list()
	for(var/turf/room as anything in rooms)
		for(var/atom/movable/thing as anything in room)
			found += thing
			if(istype(thing, /obj/structure/closet))
				found += thing.contents
	var/list/stock = list()
	var/list/kinds = horde_supply_kinds()
	var/list/claimed = list()
	for(var/kind in kinds)
		for(var/atom/movable/thing as anything in found)
			if(claimed[thing] || !istype(thing, kind))
				continue
			claimed[thing] = TRUE
			var/list/supplies = stock[kinds[kind]]
			if(!supplies)
				supplies = list()
				stock[kinds[kind]] = supplies
			supplies += thing
	var/list/water = list()
	for(var/atom/movable/thing as anything in found)
		if(horde_water_store(thing))
			water += thing
	if(length(water))
		stock[HORDE_SUPPLY_WATER] = water
	return stock

/proc/horde_stock_counts(list/stock)
	. = list()
	for(var/kind in stock)
		var/total = 0
		for(var/atom/movable/thing as anything in stock[kind])
			total += horde_supply_units(thing, kind)
		.[kind] = total

/proc/horde_ration(list/stock, level)
	var/list/shares = horde_provision_shares(level)
	if(!shares)
		return
	for(var/kind in stock)
		var/share = shares[kind]
		if(isnull(share) || share >= 1)
			continue
		if(kind == HORDE_SUPPLY_WATER)
			for(var/atom/movable/store as anything in stock[kind])
				store.reagents.remove_reagent(/datum/reagent/water, horde_supply_units(store, kind) * (1 - share))
			continue
		horde_ration_units(stock[kind], share)

/proc/horde_ration_units(list/supplies, share)
	var/total = 0
	for(var/atom/movable/thing as anything in supplies)
		total += horde_supply_units(thing)
	if(!total)
		return
	var/keep = round(total * share, 1)
	if(share > 0)
		keep = max(1, keep)
	var/seen = 0
	for(var/atom/movable/thing as anything in supplies)
		var/units = horde_supply_units(thing)
		var/kept = CEILING((seen + units) * keep / total, 1) - CEILING(seen * keep / total, 1)
		seen += units
		if(kept >= units)
			continue
		if(!kept)
			qdel(thing)
			continue
		var/obj/item/natural/bundle/bundle = thing
		bundle.use(units - kept)

/datum/controller/subsystem/horde/proc/lodge_rooms()
	return get_area_turfs(/area/rogue/indoors/horde_lodge)

/datum/controller/subsystem/horde/proc/ration_lodge(level)
	if(!horde_provision_shares(level))
		return
	var/list/stock = horde_stock(lodge_rooms())
	var/list/before = horde_stock_counts(stock)
	horde_ration(stock, level)
	var/list/after = horde_stock_counts(horde_stock(lodge_rooms()))
	var/list/changes = list()
	for(var/kind in before)
		changes += "[kind] [before[kind]] to [after[kind] || 0]"
	log_game("Horde provisions [level]: [jointext(changes, ", ")]")
