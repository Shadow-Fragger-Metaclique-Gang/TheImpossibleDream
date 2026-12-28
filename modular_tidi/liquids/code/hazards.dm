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

GLOBAL_LIST_INIT(liquid_zone_heights, list(BODY_ZONE_L_LEG = 0, BODY_ZONE_R_LEG = 0, BODY_ZONE_L_ARM = LIQUID_ARM_HEIGHT, BODY_ZONE_R_ARM = LIQUID_ARM_HEIGHT, BODY_ZONE_CHEST = LIQUID_CHEST_HEIGHT, BODY_ZONE_HEAD = LIQUID_HEAD_HEIGHT))

/mob/living/proc/liquid_reach()
	var/turf/T = loc
	if(!isturf(T))
		return -1
	if(!(mobility_flags & MOBILITY_STAND))
		return SUBMERSION_LINE_COVERED
	return compute_submersion_line(T)

/turf/proc/scalding()
	var/datum/liquid_cell/cell = liquid_cell
	if(!cell)
		return FALSE
	var/datum/liquid/fluid = cell.source_type ? GLOB.liquid_types[cell.source_type] : ((cell.band_mat >= 1 && cell.band_mat <= length(GLOB.liquid_mat_paths)) ? GLOB.liquid_types[GLOB.liquid_mat_paths[cell.band_mat]] : null)
	return fluid && !fluid.swimmable

/turf/proc/swimmers_turf()
	var/turf/above = GET_TURF_ABOVE(src)
	return (above && isopenspace(above) && above.swim_surface_bed() == src) ? above : null

/proc/scorch_mob(mob/living/L, strike, wasting, tox_loss, oxy_loss, ignite, message)
	var/reach = L.liquid_reach()
	if(reach < 0)
		return
	L.face_hazard(ignite ? "lava" : "acid")
	if(!iscarbon(L))
		L.adjustFireLoss(30)
		if(tox_loss)
			L.adjustToxLoss(tox_loss)
		L.adjustOxyLoss(oxy_loss)
		if(ignite)
			L.engulf()
		arcyne_strike(L, L, null, strike, pick(BODY_ZONE_CHEST, BODY_ZONE_HEAD, BODY_ZONE_L_ARM, BODY_ZONE_L_LEG, BODY_ZONE_R_ARM, BODY_ZONE_R_LEG), BCLASS_BURN, AP_BSTEEL, ignite ? "lava" : "acid", TRUE, FALSE, FALSE, BURN, 0, 0, 10)
		to_chat(L, span_userdanger(message))
		if(prob(50))
			L.emote("superagony")
		if(!L.mind && L.getFireLoss() > 300)
			L.dust(TRUE, FALSE, TRUE)
		return
	var/mob/living/carbon/victim = L
	var/corpse = victim.stat == DEAD
	for(var/zone in GLOB.liquid_zone_heights)
		if(GLOB.liquid_zone_heights[zone] > reach)
			continue
		if(corpse)
			if(victim.waste_corpse(zone, wasting, ignite))
				return
			continue
		var/obj/item/bodypart/part = victim.get_bodypart(zone)
		if(!part)
			continue
		if(ignite && !part.skeletonized && part.get_damage() >= part.max_damage)
			part.burn_to_bone(victim.live_harm_source(), "lava")
		else
			arcyne_strike(victim, victim, null, strike, zone, ignite ? BCLASS_BURN : BCLASS_ACID, AP_BSTEEL, ignite ? "lava" : "acid", TRUE, TRUE, FALSE, BURN, 0, TRUE, 10)
		if(QDELETED(victim))
			return
		if(ignite)
			victim.engulf(zone)
	if(corpse)
		return
	if(tox_loss)
		victim.adjustToxLoss(tox_loss)
	victim.adjustOxyLoss(oxy_loss)
	to_chat(victim, span_userdanger(message))
	if(victim.stat == CONSCIOUS && prob(50))
		victim.emote("superagony")

/proc/lava_kindle(turf/level)
	if(!level || !SSfire.live)
		return
	var/turf/open/near = get_step(level, pick(GLOB.cardinals))
	if(!istype(near) || isopenspace(near) || near.liquid_art || LIQUID_REACHES(near, MIN_FLUID_VOLUME))
		return
	near.expose_to_flame(TRUE)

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
	if(L.lava_proofed())
		return TRUE
	scorch_mob(L, LAVA_ZONE_STRIKE, LAVA_CORPSE_WASTING, 0, 30, TRUE, "THE LAVA BURNS!")
	return TRUE

/mob/living/proc/lava_proofed()
	return FALSE

/mob/living/carbon/lava_proofed()
	var/obj/item/clothing/S = get_item_by_slot(SLOT_ARMOR)
	var/obj/item/clothing/H = get_item_by_slot(SLOT_HEAD)
	return S && H && (S.clothing_flags & LAVAPROTECT) && (H.clothing_flags & LAVAPROTECT)

/turf
	var/radiance = 0

/turf/proc/shift_radiance(change)
	var/was_scorching = IS_SCORCHING(src)
	var/beside_lava = BESIDE_LAVA(src)
	radiance += change
	if(beside_lava != BESIDE_LAVA(src))
		nav_mark_dirty(src)
	if(!was_scorching && IS_SCORCHING(src))
		for(var/mob/living/L in src)
			SSliquid.heated[L] ||= TRUE

/turf/proc/radiate(list/falloff, direction)
	for(var/turf/near as anything in RANGE_TURFS(length(falloff) - 1, src))
		var/units = falloff[max(get_dist(src, near), 0) + 1]
		if(units)
			near.shift_radiance(units * direction)

/turf/proc/holds_heat_source()
	return locate(/obj/effect/liquid_glow) in src

/turf/open/lava/holds_heat_source()
	return TRUE

/mob/living/proc/heat_shielded()
	return !lava_will_burn(src) || lava_proofed() || HAS_TRAIT(src, TRAIT_NOFIRE) || has_status_effect(/datum/status_effect/buff/emberward)

/mob/living/carbon/human/heat_shielded()
	return ..() || get_thermal_protection() >= FIRE_IMMUNITY_MAX_TEMP_PROTECT

/mob/living/proc/scorch_from_heat(amount, source)
	adjustFireLoss(amount)

/mob/living/carbon/scorch_from_heat(amount, source)
	var/share = amount / max(length(bodyparts), 1)
	for(var/obj/item/bodypart/part in bodyparts)
		if(QDELETED(src))
			return
		if(QDELETED(part) || part.owner != src || (share < 1 && !prob(share * 100)))
			continue
		arcyne_strike(src, src, null, max(share, 1), part.body_zone, BCLASS_BURN, AP_BSTEEL, source, TRUE, TRUE, FALSE, BURN, 0, TRUE)

/turf/proc/find_arsonist()
	if(!length(SSfire.arsonists))
		return null
	for(var/turf/near as anything in RANGE_TURFS(1, src))
		if(SSfire.arsonists[near] && SSfire.active_fire_turfs[near])
			return SSfire.arsonists[near]
	return null

/datum/controller/subsystem/liquid
	var/list/heated = list()
	var/next_heat = 0

/datum/controller/subsystem/liquid/proc/heat_mobs()
	next_heat = world.time + LIQUID_HEAT_INTERVAL
	var/list/gone
	for(var/mob/living/L in heated)
		var/turf/T = L.loc
		if(QDELETED(L) || L.stat == DEAD || !isturf(T) || !IS_SCORCHING(T))
			LAZYADD(gone, L)
			continue
		if(T.holds_heat_source() || SSfire.active_fire_turfs[T] || L.heat_shielded())
			continue
		var/source = BESIDE_LAVA(T) ? "lava" : "fire"
		if(source == "lava" || !L.resume_harm(T.find_arsonist(), source))
			L.face_hazard(source)
		if(heated[L] == TRUE)
			heated[L] = 2
			to_chat(L, span_userdanger("The heat of the [source] sears me!"))
		L.scorch_from_heat((HAS_TRAIT(L, TRAIT_FIRE_RESIST) ? 0.5 : 1) * HEAT_SCORCH_PER_DEGREE * (RADIANCE_TO_HEAT(T.radiance) - SCORCHING_HEAT), source)
	for(var/mob/living/L as anything in gone)
		heated -= L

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
	var/reach = L.liquid_reach()
	for(var/obj/item/clothing/C in L.contents)
		if(C.resistance_flags & (ACID_PROOF|INDESTRUCTIBLE))
			continue
		if(reach < SUBMERSION_LINE_COVERED && !acid_reaches(C, reach))
			continue
		C.obj_integrity -= C.max_integrity * 0.1
		if(C.obj_integrity <= 0)
			to_chat(L, span_danger("Your [C.name] is destroyed by the acid!"))
			qdel(C)
	scorch_mob(L, ACID_ZONE_STRIKE, ACID_CORPSE_WASTING, 15, 15, FALSE, "THE ACID BURNS!")
	return TRUE

/proc/acid_reaches(obj/item/clothing/worn, reach)
	for(var/zone in GLOB.liquid_zone_heights)
		if(GLOB.liquid_zone_heights[zone] <= reach && zone2covered(zone, worn.body_parts_covered_dynamic))
			return TRUE
	return FALSE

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
	SSliquid.rouse(T)
	if(ishuman(AM))
		playsound(T, 'sound/misc/lava_death.ogg', 100, FALSE)

/datum/liquid/lava/react(turf/T, amount, list/amounts)
	if(quench_lava(T, amount, amounts))
		return FALSE
	if(T.liquid_art)
		return FALSE
	if(lava_bridged(T))
		return TRUE
	var/busy = !T.liquid_cell?.source_rate
	for(var/atom/movable/thing as anything in T)
		if(!iseffect(thing) && lava_scorch(thing))
			busy = TRUE
	var/turf/surface = T.swimmers_turf()
	if(surface && !lava_bridged(surface))
		for(var/mob/living/swimmer in surface)
			if(lava_scorch(swimmer))
				busy = TRUE
	if(!T.liquid_cell?.source_rate)
		lava_kindle(T)
	return busy

/datum/liquid/acid
	reactive = TRUE

/datum/liquid/acid/on_enter(atom/movable/AM, turf/T, amount, depth)
	if(!iseffect(AM) && !lava_bridged(T) && acid_scorch(AM))
		SSliquid.rouse(T)

/datum/liquid/acid/react(turf/T, amount, list/amounts)
	if(amount >= LIQUID_OBSIDIAN_DISSOLVE_COST)
		dissolve_obsidian(T)
	if(lava_bridged(T))
		return TRUE
	var/busy = !T.liquid_cell?.source_rate
	for(var/atom/movable/thing as anything in T)
		if(!iseffect(thing) && acid_scorch(thing))
			busy = TRUE
	var/turf/surface = T.swimmers_turf()
	if(surface && !lava_bridged(surface))
		for(var/mob/living/swimmer in surface)
			if(acid_scorch(swimmer))
				busy = TRUE
	return busy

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
			if(!LIQUID_REACHES(neighbor, MIN_FLUID_VOLUME))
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
		var/turf/eaten = T.ChangeTurf(/turf/open/floor/rogue/stone/naturalstone, null, CHANGETURF_IGNORE_AIR)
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
	if(burning[src] || SSfire.ember_turfs[src] || (istype(here) && here.active_hotspot?.engine_managed))
		return TRUE
	for(var/direction in GLOB.cardinals)
		var/turf/open/neighbor = get_step(src, direction)
		if(!istype(neighbor))
			continue
		if(neighbor.active_hotspot?.engine_managed || neighbor.liquid_cell?.basin_type == /datum/liquid/lava || neighbor.liquid_cell?.band_mat == GLOB.liquid_mat_ids[/datum/liquid/lava])
			return TRUE
	return FALSE

/turf/proc/ignite_liquid()
	if(!LIQUID_REACHES(src, LIQUID_FLAMMABLE_MIN))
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
	var/list/lava_beds = list()
	var/next_kindle = 0

/datum/controller/subsystem/liquid/proc/rouse(turf/T)
	var/turf/pool = isopenspace(T) ? T.swim_surface_bed() : T
	if(pool)
		reactive_turfs[pool] = TRUE

/datum/controller/subsystem/liquid/proc/kindle_shores()
	next_kindle = world.time + LIQUID_REACTION_INTERVAL
	for(var/turf/bed as anything in lava_beds)
		lava_kindle(GET_TURF_ABOVE(bed))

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
		if(!neighbor || neighbor.liquid_art || reactive_turfs[neighbor] || neighbor.liquid_cell?.source_rate || !LIQUID_REACHES(neighbor, MIN_FLUID_VOLUME))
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
		if(!LIQUID_REACHES(T, MIN_FLUID_VOLUME))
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
		if(isopenspace(T))
			T = M.submersion_exempt ? null : T.swim_surface_bed()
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
	if(IS_SCORCHING(src) && isliving(AM))
		SSliquid.heated[AM] ||= TRUE
	if(!liquid_cell && !isopenspace(src))
		return
	if(iseffect(AM) || istype(AM, /obj/projectile))
		return
	if(!AM.anchored && !AM.throwing && (liquid_cell?.flow_dir || isopenspace(src)) && current_dir())
		SSliquid.currents[src] = TRUE
	if(!liquid_cell || !DEPTH_REACHES(liquid_cell.reported_depth, MIN_FLUID_VOLUME) || AM.throwing || QDELETED(AM))
		if(isopenspace(src) && isliving(AM) && !AM.throwing && !QDELETED(AM))
			surface_touch(AM)
		return
	if(AM.is_burning())
		var/douse = liquid_douse_depth()
		if(douse)
			AM.liquid_douse(douse)
	if(liquid_art)
		return
	var/depth = LIQUID_DEPTH(src)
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

/turf/proc/surface_touch(mob/living/swimmer)
	var/turf/bed = swim_surface_bed()
	if(!bed || swimmer.submersion_exempt || (swimmer.movement_type & FLYING))
		return
	var/list/amounts = bed.liquid_amounts()
	for(var/path in amounts)
		var/datum/liquid/fluid = GLOB.liquid_types[path]
		if(!fluid || amounts[path] < MIN_FLUID_VOLUME)
			continue
		fluid.on_enter(swimmer, src, amounts[path], LIQUID_REPORTED(bed))
		if(QDELETED(swimmer) || swimmer.loc != src)
			return
		fluid.touch(swimmer, amounts[path], LIQUID_REPORTED(bed))
