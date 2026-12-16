/proc/lava_bridged(turf/T)
	for(var/obj/structure/stone_tile/S in T)
		if(!S.fallen)
			return TRUE
	return FALSE

/proc/lava_will_burn(atom/movable/thing)
	if(isobj(thing))
		var/obj/O = thing
		return !((O.resistance_flags & (LAVA_PROOF|INDESTRUCTIBLE)) || O.throwing)
	if(!isliving(thing))
		return FALSE
	var/mob/living/L = thing
	if(L.movement_type & FLYING)
		return FALSE
	if("lava" in L.weather_immunities)
		return FALSE
	var/buckle_check = L.buckling || L.buckled
	if(buckle_check && !lava_will_burn(buckle_check))
		return FALSE
	return TRUE

/proc/scorch_mob(mob/living/L, tox_loss, oxy_loss, ignite, message)
	var/def_zone_random = pick(BODY_ZONE_CHEST, BODY_ZONE_HEAD, BODY_ZONE_L_ARM, BODY_ZONE_L_LEG, BODY_ZONE_R_ARM, BODY_ZONE_R_LEG)
	L.adjustFireLoss(30)
	if(tox_loss)
		L.adjustToxLoss(tox_loss)
	L.adjustOxyLoss(oxy_loss)
	if(ignite)
		L.fire_act(99, 99)
	arcyne_strike(L, L, null, 70, def_zone_random, BCLASS_BURN, AP_BSTEEL, "acid", TRUE, FALSE, FALSE, BURN, 0, 0, 10)
	to_chat(L, span_userdanger(message))
	if(prob(50))
		L.emote("superagony")
	if(!L.mind && L.getFireLoss() > 300)
		L.dust(TRUE, FALSE, TRUE)

/proc/lava_scorch(atom/movable/thing)
	if(!lava_will_burn(thing))
		return FALSE
	if(isobj(thing))
		var/obj/O = thing
		if(O.resistance_flags & ON_FIRE)
			return TRUE
		O.resistance_flags |= FLAMMABLE
		O.resistance_flags &= ~FIRE_PROOF
		if(O.armor.fire > 50)
			O.armor = O.armor.setRating(fire = 50)
		qdel(O)
		return TRUE
	var/mob/living/L = thing
	if(iscarbon(L))
		var/mob/living/carbon/C = L
		var/obj/item/clothing/S = C.get_item_by_slot(SLOT_ARMOR)
		var/obj/item/clothing/H = C.get_item_by_slot(SLOT_HEAD)
		if(S && H && S.clothing_flags & LAVAPROTECT && H.clothing_flags & LAVAPROTECT)
			return TRUE
	scorch_mob(L, 0, 30, TRUE, "THE LAVA BURNS!")
	return TRUE

/proc/acid_scorch(atom/movable/thing)
	if(isobj(thing))
		var/obj/O = thing
		if((O.resistance_flags & (ACID_PROOF|INDESTRUCTIBLE)) || O.throwing)
			return FALSE
		O.obj_integrity -= O.max_integrity * 0.1
		if(O.obj_integrity <= 0)
			qdel(O)
		return TRUE
	if(!isliving(thing))
		return FALSE
	var/mob/living/L = thing
	if(L.movement_type & FLYING)
		return TRUE
	var/buckle_check = L.buckling || L.buckled
	if(isobj(buckle_check))
		var/obj/O = buckle_check
		if(O.resistance_flags & ACID_PROOF)
			return TRUE
	else if(isliving(buckle_check))
		var/mob/living/mount = buckle_check
		if("lava" in mount.weather_immunities)
			return TRUE
	for(var/obj/item/clothing/C in L.contents)
		if(C.resistance_flags & (ACID_PROOF|INDESTRUCTIBLE))
			continue
		C.obj_integrity -= C.max_integrity * 0.1
		if(C.obj_integrity <= 0)
			to_chat(L, span_danger("Your [C.name] is destroyed by the acid!"))
			qdel(C)
	scorch_mob(L, 15, 15, FALSE, "THE ACID BURNS!")
	return TRUE

/mob/living/carbon/human/proc/try_attach_leech(deep)
	var/turf/T = loc
	if(isturf(T) && PLATFORM_OVER_LIQUID(T))
		return FALSE
	if(HAS_TRAIT(src, TRAIT_LEECHIMMUNE) || HAS_TRAIT(src, TRAIT_BOGWALKER))
		return FALSE
	if(istype(buckled, /obj/vehicle/ridden) || isliving(buckled))
		return FALSE
	var/chance = deep ? 6 : 3
	if(m_intent == MOVE_INTENT_RUN)
		chance *= 2
	else if(m_intent == MOVE_INTENT_SNEAK)
		chance = deep ? 2 : 1
	if(!prob(chance) || blood_volume <= 0)
		return FALSE
	if(HAS_TRAIT(src, TRAIT_LEECHRESIST))
		if(prob(clamp(20 + (STASPD - 10) * 10 + (STALUC - 10) * 5, 0, 100)))
			return FALSE
		to_chat(src, span_notice("Ouch! I am being sucked off!!"))
	var/list/zones = deep ? list(BODY_ZONE_CHEST, BODY_ZONE_R_LEG, BODY_ZONE_L_LEG, BODY_ZONE_R_ARM, BODY_ZONE_L_ARM) : list(BODY_ZONE_R_LEG, BODY_ZONE_L_LEG, BODY_ZONE_CHEST)
	for(var/i in 1 to length(zones) + !deep)
		var/obj/item/bodypart/BP = get_bodypart(pick(zones))
		if(!BP || BP.skeletonized)
			continue
		BP.add_embedded_object(new /obj/item/natural/worms/leech(src), silent = TRUE)
		return TRUE
	return FALSE

/datum/liquid
	var/reactive = FALSE

/datum/liquid/proc/on_enter(atom/movable/AM, turf/T, amount, depth)
	return

/datum/liquid/proc/is_reactive()
	return reactive || (fluid_flags & FLUID_FLAMMABLE)

/datum/liquid/proc/react(turf/T, amount, list/amounts)
	return FALSE

/datum/liquid/proc/touch(mob/living/L, amount, depth)
	if(!reagent || !(fluid_flags & FLUID_PERMEATING) || !L.reagents)
		return
	var/dose = min(amount / 10, 10) * (depth <= FLUID_BAND_EDGE_2 ? LIQUID_TOUCH_DOSE : LIQUID_SKIN_DOSE)
	if(dose > 0)
		L.reagents.add_reagent(reagent, dose)

/datum/liquid/lava
	reactive = TRUE

/datum/liquid/lava/on_enter(atom/movable/AM, turf/T, amount, depth)
	if(iseffect(AM) || lava_bridged(T) || !lava_scorch(AM))
		return
	if(ishuman(AM))
		playsound(T, 'sound/misc/lava_death.ogg', 100, FALSE)

/datum/liquid/lava/react(turf/T, amount, list/amounts)
	if(quench_lava(T, amount, amounts))
		return FALSE
	if(T.liquid_art)
		return FALSE
	if(lava_bridged(T))
		return TRUE
	for(var/atom/movable/thing as anything in T)
		if(!iseffect(thing))
			lava_scorch(thing)
	return TRUE

/datum/liquid/acid
	reactive = TRUE

/datum/liquid/acid/on_enter(atom/movable/AM, turf/T, amount, depth)
	if(!iseffect(AM) && !lava_bridged(T))
		acid_scorch(AM)

/datum/liquid/acid/react(turf/T, amount, list/amounts)
	if(amount >= LIQUID_OBSIDIAN_DISSOLVE_COST)
		dissolve_obsidian(T)
	if(lava_bridged(T))
		return TRUE
	for(var/atom/movable/thing as anything in T)
		if(!iseffect(thing))
			acid_scorch(thing)
	return TRUE

/datum/liquid/murk/on_enter(atom/movable/AM, turf/T, amount, depth)
	if(ishuman(AM))
		var/mob/living/carbon/human/H = AM
		H.try_attach_leech(depth >= SUBMERSION_FLUID_THRESHOLD)

/turf/proc/quench_total(list/amounts)
	. = 0
	for(var/path in amounts)
		var/datum/liquid/fluid = GLOB.liquid_types[path]
		if(fluid?.douses)
			. += amounts[path]

/turf/proc/consume_quench(list/amounts, needed, total)
	var/left = needed
	for(var/path in amounts)
		var/datum/liquid/fluid = GLOB.liquid_types[path]
		if(!fluid?.douses || left <= 0)
			continue
		var/share = min(left, CEILING(needed * amounts[path] / total, 1), amounts[path])
		left -= take_liquid(path, share)

/proc/quench_lava(turf/T, lava, list/amounts)
	var/turf/source = T
	var/list/source_amounts = amounts
	var/total = T.quench_total(amounts)
	if(total < lava)
		source = null
		for(var/direction in GLOB.cardinals)
			var/turf/neighbor = get_step(T, direction)
			if(!LIQUID_DEPTH(neighbor))
				continue
			var/list/neighbor_amounts = neighbor.liquid_amounts()
			var/neighbor_total = neighbor.quench_total(neighbor_amounts)
			if(neighbor_total >= lava)
				source = neighbor
				source_amounts = neighbor_amounts
				total = neighbor_total
				break
	if(!source)
		return FALSE
	source.consume_quench(source_amounts, lava, total)
	T.clear_liquids()
	var/deep = lava >= SUBMERSION_FLUID_THRESHOLD
	var/turf/hardened = T.ChangeTurf(deep ? /turf/closed/mineral/rogue/obsidian : /turf/open/floor/rogue/volcanic/obsidian, null, CHANGETURF_IGNORE_AIR)
	if(!hardened)
		return TRUE
	hardened.visible_message(span_danger(deep ? "The lava hisses violently and hardens into a jagged wall of obsidian!" : "The lava hisses and crusts over into a sheet of black obsidian!"))
	playsound(hardened, 'sound/misc/hiss.ogg', 60, TRUE)
	return TRUE

/proc/dissolve_obsidian(turf/T)
	if(istype(T, /turf/open/floor/rogue/volcanic/obsidian))
		T.take_liquid(/datum/liquid/acid, LIQUID_OBSIDIAN_DISSOLVE_COST)
		var/turf/eaten = T.ChangeTurf(/turf/open/floor/rogue/naturalstone, null, CHANGETURF_IGNORE_AIR)
		eaten?.visible_message(span_warning("The acid eats away at the obsidian, dissolving it down to bare stone!"))
		playsound(T, 'sound/misc/hiss.ogg', 60, TRUE)
		return
	for(var/direction in GLOB.cardinals)
		var/turf/neighbor = get_step(T, direction)
		if(!istype(neighbor, /turf/closed/mineral/rogue/obsidian))
			continue
		T.take_liquid(/datum/liquid/acid, LIQUID_OBSIDIAN_DISSOLVE_COST)
		var/turf/eaten = neighbor.ChangeTurf(/turf/open/floor/rogue/volcanic/obsidian, null, CHANGETURF_IGNORE_AIR)
		eaten?.visible_message(span_warning("The acid eats through the obsidian wall, collapsing it into rubble!"))
		playsound(neighbor, 'sound/misc/hiss.ogg', 60, TRUE)
		return

/turf/proc/fire_nearby(list/burning)
	var/turf/open/here = src
	if(burning[src] || (istype(here) && here.active_hotspot?.engine_managed))
		return TRUE
	for(var/direction in GLOB.cardinals)
		var/turf/open/neighbor = get_step(src, direction)
		if(!istype(neighbor))
			continue
		if(neighbor.active_hotspot?.engine_managed || istype(neighbor, /turf/open/lava) || neighbor.liquid_cell?.band_mat == GLOB.liquid_mat_ids[/datum/liquid/lava])
			return TRUE
	return FALSE

/// Bare ground has no fuel of its own, so a flame touching flammable liquid has to supply some for the ignition to take.
/turf/proc/ignite_liquid()
	if(liquid_cell?.depth < LIQUID_FLAMMABLE_MIN)
		return FALSE
	var/list/amounts = liquid_amounts()
	if(quench_total(amounts) >= LIQUID_DOUSE_THRESHOLD)
		return FALSE
	for(var/path in amounts)
		var/datum/liquid/fluid = GLOB.liquid_types[path]
		if((fluid?.fluid_flags & FLUID_FLAMMABLE) && amounts[path] >= LIQUID_FLAMMABLE_MIN)
			fire_queue(FIRE_OP_MIN_FUEL, src, LIQUID_FIRE_FUEL)
			return TRUE
	return FALSE

/// Fuel is topped up rather than added so a full-height fire outlasts a late reaction without banking fuel for after the liquid is gone.
/turf/proc/burn_liquid(path, list/amounts, list/burning)
	if(amounts[path] < LIQUID_FLAMMABLE_MIN || quench_total(amounts) >= LIQUID_DOUSE_THRESHOLD || !fire_nearby(burning))
		return
	var/turf/open/here = src
	fire_queue(FIRE_OP_MIN_FUEL, src, LIQUID_FIRE_FUEL)
	if(istype(here) && !here.active_hotspot)
		new /obj/effect/hotspot(src)
	else if(!SSfire.active_fire_turfs[src])
		fire_queue(FIRE_OP_IGNITE, src, 1)
	take_liquid(path, LIQUID_BURN_RATE)

/datum/controller/subsystem/liquid
	var/list/reactive_turfs = list()
	var/next_reaction = 0

/datum/controller/subsystem/liquid/proc/track_reactive(turf/T, mat)
	if(mat)
		track_liquid(T, GLOB.liquid_mat_paths[mat])

/datum/controller/subsystem/liquid/proc/track_liquid(turf/T, path)
	var/datum/liquid/fluid = GLOB.liquid_types[path]
	if(T && !T.liquid_art && fluid?.is_reactive())
		reactive_turfs[T] = TRUE

/datum/controller/subsystem/liquid/proc/reactive_neighbors(turf/T, list/found)
	for(var/direction in GLOB.cardinals)
		var/turf/neighbor = get_step(T, direction)
		if(!neighbor || neighbor.liquid_art || reactive_turfs[neighbor] || LIQUID_DEPTH(neighbor) < MIN_FLUID_VOLUME)
			continue
		var/list/amounts = neighbor.liquid_amounts()
		for(var/path in amounts)
			var/datum/liquid/fluid = GLOB.liquid_types[path]
			if(fluid?.is_reactive() && amounts[path] >= MIN_FLUID_VOLUME)
				LAZYSET(found, neighbor, TRUE)
				break
	return found

/datum/controller/subsystem/liquid/proc/react_liquids()
	next_reaction = world.time + LIQUID_REACTION_INTERVAL
	var/list/burning
	var/list/inactive
	var/list/spread
	for(var/turf/T as anything in reactive_turfs)
		if(!LIQUID_DEPTH(T))
			LAZYADD(inactive, T)
			continue
		var/list/amounts = T.liquid_amounts()
		var/active = FALSE
		for(var/path in amounts)
			var/datum/liquid/fluid = GLOB.liquid_types[path]
			if(!fluid || amounts[path] < MIN_FLUID_VOLUME)
				continue
			if(!fluid.is_reactive())
				continue
			if(fluid.fluid_flags & FLUID_FLAMMABLE)
				if(isnull(burning))
					burning = fire_turfs()
				T.burn_liquid(path, amounts, burning)
				active = TRUE
			else if(fluid.reactive && fluid.react(T, amounts[path], amounts))
				active = TRUE
			if(QDELETED(T) || !T.liquid_cell)
				break
		spread = reactive_neighbors(T, spread)
		if(!active)
			LAZYADD(inactive, T)
	for(var/turf/T as anything in inactive)
		reactive_turfs -= T
	for(var/turf/T as anything in spread)
		reactive_turfs[T] = TRUE

/datum/controller/subsystem/liquid/proc/soak_mobs()
	for(var/mob/living/carbon/M as anything in GLOB.carbon_list)
		if(M.stat == DEAD || !M.reagents)
			continue
		var/turf/T = M.loc
		if(!isturf(T) || !T.liquid_cell?.puddle_index)
			continue
		var/depth = LIQUID_DEPTH(T)
		if(depth < MIN_FLUID_VOLUME || T.liquid_art || PLATFORM_OVER_LIQUID(T))
			continue
		var/list/amounts = T.liquid_amounts()
		for(var/path in amounts)
			var/datum/liquid/fluid = GLOB.liquid_types[path]
			fluid?.touch(M, amounts[path], depth)

/turf/open/Entered(atom/movable/AM, atom/oldLoc)
	. = ..()
	if(!liquid_cell && !isopenspace(src))
		return
	if(iseffect(AM) || istype(AM, /obj/projectile))
		return
	if(!AM.anchored && !AM.throwing && (liquid_cell?.flow_dir || isopenspace(src)) && current_dir())
		SSliquid.currents[src] = TRUE
	if(!liquid_cell || liquid_cell.depth < MIN_FLUID_VOLUME || AM.throwing || QDELETED(AM))
		return
	if(AM.is_burning())
		var/douse = liquid_douse_depth()
		if(douse)
			AM.liquid_douse(douse)
	if(liquid_art)
		return
	var/depth = liquid_cell.depth
	var/touches = isliving(AM) && !PLATFORM_OVER_LIQUID(src)
	var/list/amounts = liquid_amounts()
	for(var/path in amounts)
		var/datum/liquid/fluid = GLOB.liquid_types[path]
		if(!fluid || amounts[path] < MIN_FLUID_VOLUME)
			continue
		fluid.on_enter(AM, src, amounts[path], depth)
		if(QDELETED(AM) || AM.loc != src)
			return
		if(touches)
			fluid.touch(AM, amounts[path], depth)
