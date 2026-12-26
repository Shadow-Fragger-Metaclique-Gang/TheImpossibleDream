/proc/reagent_is_flammable(reagent_type)
	if(ispath(reagent_type, /datum/reagent/fuel/oil))
		return TRUE
	if(!ispath(reagent_type, /datum/reagent/consumable/ethanol))
		return FALSE
	var/datum/reagent/consumable/ethanol/booze = reagent_type
	var/strength = initial(booze.boozepwr)
	if(strength >= LIQUID_FLAMMABLE_LIQUOR_BOOZEPWR)
		return TRUE
	return (initial(booze.drink_type) & DRINKTYPE_SPIRIT) && strength >= LIQUID_FLAMMABLE_BOOZEPWR

/proc/liquid_for_reagent(reagent_type)
	var/path = GLOB.liquid_by_reagent[reagent_type]
	if(path)
		return path
	if(!ispath(reagent_type, /datum/reagent))
		return null
	var/datum/reagent/R = reagent_type
	var/datum/liquid/fluid = new
	fluid.key = reagent_type
	fluid.name = initial(R.name)
	fluid.color = initial(R.color)
	fluid.reagent = reagent_type
	fluid.fluid_flags = FLUID_PERMEATING
	if(reagent_is_flammable(reagent_type))
		fluid.fluid_flags |= FLUID_FLAMMABLE
		fluid.douses = FALSE
	GLOB.liquid_types[reagent_type] = fluid
	GLOB.liquid_mat_paths += reagent_type
	GLOB.liquid_mat_ids[reagent_type] = length(GLOB.liquid_mat_paths)
	GLOB.liquid_by_reagent[reagent_type] = reagent_type
	if(SSliquid.live)
		SSliquid.pending_mats[reagent_type] = TRUE
	return reagent_type

/turf/proc/pour_liquid(liquid_type, amount)
	if(SSliquid.pending_mats[liquid_type])
		return add_liquid(liquid_type, amount)
	return put_liquid(liquid_type, amount)

/proc/spill_snapshot(datum/reagents/holder)
	if(!SSliquid.live || !holder?.total_volume)
		return null
	var/list/snapshot = list()
	for(var/datum/reagent/R as anything in holder.reagent_list)
		snapshot[R.type] = R.volume
	return snapshot

/turf/proc/spill_liquids(list/snapshot)
	if(!length(snapshot) || density || istype(src, /turf/open/water))
		return 0
	var/spilled = 0
	for(var/reagent_type in snapshot)
		var/amount = round(snapshot[reagent_type])
		if(amount < MIN_FLUID_VOLUME)
			continue
		var/path = liquid_for_reagent(reagent_type)
		if(!path)
			continue
		var/placed = pour_liquid(path, amount)
		for(var/direction in GLOB.cardinals)
			if(placed >= amount)
				break
			var/turf/neighbor = get_step(src, direction)
			if(neighbor && !neighbor.density && !istype(neighbor, /turf/open/water))
				placed += neighbor.pour_liquid(path, amount - placed)
		spilled += placed
	return spilled

/obj/item/reagent_containers/SplashReagents(atom/target, thrown = FALSE)
	var/list/snapshot = isturf(target) ? spill_snapshot(reagents) : null
	. = ..()
	if(snapshot && !reagents?.total_volume)
		var/turf/T = target
		T.spill_liquids(snapshot)

/obj/item/reagent_containers/glass/afterattack(obj/target, mob/user, proximity)
	var/list/snapshot = isturf(target) ? spill_snapshot(reagents) : null
	. = ..()
	if(snapshot && !reagents?.total_volume)
		var/turf/T = target
		T.spill_liquids(snapshot)
