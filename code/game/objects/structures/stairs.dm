#define STAIR_TERMINATOR_AUTOMATIC 0
#define STAIR_TERMINATOR_NO 1
#define STAIR_TERMINATOR_YES 2

// stairs require /turf/open/transparent/openspace as the tile above them to work
// multiple stair objects can be chained together; the Z level transition will happen on the final stair object in the chain

/obj/structure/stairs
	name = "stairs"
	desc = "You use these to go up or down! One of the more defining inventions of our time."
	icon = 'icons/obj/stairs.dmi'
	icon_state = "stairs"
	anchored = TRUE
	layer = 5
	nomouseover = TRUE
	plane = FLOOR_PLANE
	pass_flags = LETPASSTHROW
	flags_1 = CHECK_RICOCHET_1 | ON_BORDER_1
	resistance_flags = FLAMMABLE
	blade_dulling = DULLING_BASHCHOP
	hammer_repair = /datum/skill/craft/carpentry
	destroy_sound = 'sound/combat/hits/onwood/destroywalldoor.ogg'
	attacked_sound = 'sound/combat/hits/onwood/woodimpact (1).ogg'
	var/stonework = FALSE
	var/carved_pit = FALSE

/obj/structure/stairs/Initialize(mapload)
	. = ..()
	var/static/list/loc_connections = list(COMSIG_ATOM_EXIT = PROC_REF(on_exit))
	AddElement(/datum/element/connect_loc, loc_connections)
	if(mapload && (stonework || !istype(get_area(src), /area/rogue/indoors/horde_lodge)))
		resistance_flags = (resistance_flags | INDESTRUCTIBLE) & ~FLAMMABLE
	return

/obj/structure/stairs/proc/on_exit(datum/source, atom/movable/leaving, atom/new_location)
	SIGNAL_HANDLER

	if(isobserver(leaving))
		return

	if(user_walk_into_target_loc(leaving, get_dir(src, new_location)))
		return COMPONENT_ATOM_BLOCK_EXIT

/// From a cardinal direction, returns the resulting turf we'll end up at if we're uncrossing the stairs. Used for pathfinding, mostly.
/obj/structure/stairs/proc/get_transit_destination(dirmove)
	return get_target_loc(dirmove) || get_step(src, dirmove) // just normal movement if we failed to find a matching stair

/obj/structure/stairs/proc/get_target_loc(dirmove)
	var/turf/zturf
	if(dirmove == dir)
		zturf = GET_TURF_ABOVE(get_turf(src))
	else if(dirmove == REVERSE_DIR(dir))
		zturf = GET_TURF_BELOW(get_turf(src))
	if(!zturf)
		return	// not moving up or down
	var/turf/newtarg = get_step(zturf, dirmove)
	if(!newtarg)
		return	// nowhere to move to???
	for(var/obj/structure/stairs/partner in newtarg)
		if(partner.dir == dir)	//partner matches our dir
			return newtarg

/obj/structure/stairs/proc/user_walk_into_target_loc(atom/movable/AM, dirmove)
	var/turf/newtarg = get_target_loc(dirmove)
	if(newtarg)
		INVOKE_ASYNC(src, GLOBAL_PROC_REF(movable_travel_z_level), AM, newtarg)
		return TRUE
	return FALSE

/obj/structure/stairs/attacked_by(obj/item/I, mob/living/user)
	var/suited
	if(stonework)
		suited = istype(I, /obj/item/rogueweapon/hammer) || istype(I, /obj/item/rogueweapon/mace/maul)
	else
		suited = (istype(I, /obj/item/rogueweapon/stoneaxe) || istype(I, /obj/item/rogueweapon/greataxe)) && user.used_intent.blade_class == BCLASS_CHOP
	if(suited || (resistance_flags & INDESTRUCTIBLE))
		return ..()
	resistance_flags |= INDESTRUCTIBLE
	. = ..()
	resistance_flags &= ~INDESTRUCTIBLE

/obj/structure/stairs/deconstruct(disassembled = TRUE)
	var/list/joined = list()
	var/list/pits = list()
	if(carved_pit)
		pits += get_turf(src)
	for(var/way in list(dir, REVERSE_DIR(dir)))
		var/turf/far_end = get_target_loc(way)
		if(!far_end)
			continue
		for(var/obj/structure/stairs/partner in far_end)
			if(partner.dir == dir && !(partner.resistance_flags & INDESTRUCTIBLE))
				joined += partner
				if(partner.carved_pit)
					pits += far_end
	visible_message(span_danger("[src] collapse!"))
	. = ..()
	QDEL_LIST(joined)
	for(var/turf/pit as anything in pits)
		pit.open_pit()

/turf/proc/open_pit(mob/living/digger)
	var/turf/closed/mineral/rock = GET_TURF_BELOW(src)
	if(istype(rock))
		rock.mined_by(digger)
	if(isopenturf(GET_TURF_BELOW(src)))
		ChangeTurf(/turf/open/transparent/openspace, flags = CHANGETURF_INHERIT_AIR)

/obj/structure/stairs/get_mechanics_examine(mob/user)
	. = ..()
	if(resistance_flags & INDESTRUCTIBLE)
		return
	. += span_info(stonework ? "These can be brought down with a hammer or a maul." : "These can be chopped down with an axe.")

/obj/structure/stairs/stone
	name = "stone stairs"
	icon = 'icons/obj/stairs.dmi'
	icon_state = "stonestairs"
	resistance_flags = NONE
	max_integrity = 600
	stonework = TRUE
	blade_dulling = DULLING_BASH
	hammer_repair = /datum/skill/craft/masonry
	destroy_sound = 'sound/combat/hits/onstone/stonedeath.ogg'
	attacked_sound = 'sound/combat/hits/onstone/wallhit.ogg'

//	climb_offset = 10
	//RTD animate climbing offset so this can be here

/obj/structure/stairs/fancy
	icon_state = "fancy_stairs"
	resistance_flags = NONE
	max_integrity = 600
	stonework = TRUE
	blade_dulling = DULLING_BASH
	hammer_repair = /datum/skill/craft/masonry
	destroy_sound = 'sound/combat/hits/onstone/stonedeath.ogg'
	attacked_sound = 'sound/combat/hits/onstone/wallhit.ogg'

/obj/structure/stairs/fancy/c
	icon_state = "fancy_stairs_c"

/obj/structure/stairs/fancy/r
	icon_state = "fancy_stairs_r"

/obj/structure/stairs/fancy/l
	icon_state = "fancy_stairs_l"

/obj/structure/stairs/fancy/Initialize(mapload)
	. = ..()
	if(GLOB.lordprimary)
		lordcolor(GLOB.lordprimary,GLOB.lordsecondary)
	GLOB.lordcolor += src

/obj/structure/stairs/fancy/Destroy()
	GLOB.lordcolor -= src
	return ..()

/obj/structure/stairs/fancy/lordcolor(primary,secondary)
	if(!primary || !secondary)
		return
	var/mutable_appearance/M = mutable_appearance(icon, "[icon_state]_primary", -(layer+0.1))
	M.color = primary
	add_overlay(M)

/obj/structure/stairs/OnCrafted(dirin)
	. = ..()
	var/turf/partner = get_step_multiz(get_turf(src), UP)
	partner = get_step(partner, dirin)
	if(isopenturf(partner))
		var/obj/stairs = new /obj/structure/stairs(partner)
		stairs.dir = dirin

/obj/structure/stairs/d/OnCrafted(dirin, mob/user)
	dir = turn(dirin, 180)
	var/turf/partner = get_step_multiz(get_turf(src), DOWN)
	log_craft("[user.real_name], ([user.ckey]) has built stairs at [get_turf(src)], [AREACOORD(src)]")
	partner = get_step(partner, dirin)
	if(isopenturf(partner))
		var/obj/stairs = new /obj/structure/stairs(partner)
		stairs.dir = turn(dirin, 180)
	SEND_SIGNAL(user, COMSIG_ITEM_CRAFTED, user, type)
	record_featured_stat(FEATURED_STATS_CRAFTERS, user)
	record_featured_object_stat(FEATURED_STATS_CRAFTED_ITEMS, name)

/obj/structure/stairs/stone/d/OnCrafted(dirin, mob/user)
	dir = turn(dirin, 180)
	var/turf/partner = get_step_multiz(get_turf(src), DOWN)
	log_craft("[user.real_name], ([user.ckey]) has built stairs at [get_turf(src)], [AREACOORD(src)]")
	partner = get_step(partner, dirin)
	if(isopenturf(partner))
		var/obj/stairs = new /obj/structure/stairs/stone(partner)
		stairs.dir = turn(dirin, 180)
	SEND_SIGNAL(user, COMSIG_ITEM_CRAFTED, user, type)
	record_featured_stat(FEATURED_STATS_CRAFTERS, user)
	record_featured_object_stat(FEATURED_STATS_CRAFTED_ITEMS, name)


/proc/movable_travel_z_level(atom/movable/AM, turf/newtarg)
	if(!isliving(AM))
		AM.forceMove(newtarg)
		return
	var/mob/living/L = AM
// [SURREALIS-ADD] - VRCOMBAT
	if(isturf(newtarg))
		if(L.loc.z - newtarg.z == 1) // went down stairs
			L.stamina_add(5, skill_used = /datum/skill/misc/athletics)
		else // went up stairs
			L.stamina_add(10, skill_used = /datum/skill/misc/athletics)
// [/SURREALIS-ADD]
	var/atom/movable/pulling = L.pulling
	var/was_pulled_buckled = FALSE
	var/obj/item/inqarticles/garrote/cord
	if(pulling)
		if(pulling in L.buckled_mobs)
			was_pulled_buckled = TRUE
		for(var/obj/item/inqarticles/garrote/G in L.held_items)
			if(G.victim == pulling)
				cord = G
				REMOVE_TRAIT(pulling, TRAIT_GARROTED, TRAIT_GENERIC)
				break
	L.forceMove(newtarg)
	if(pulling)
		L.stop_pulling()
		pulling.forceMove(newtarg)
		if(cord)
			if(!cord.wrap(L, pulling))
				cord.wipeslate(L)
		else
			L.start_pulling(pulling, supress_message = TRUE)
		if(was_pulled_buckled) // Assume this was a fireman carry since piggybacking is not a thing
			L.buckle_mob(pulling, TRUE, TRUE, 90, 0, 0)

#undef STAIR_TERMINATOR_AUTOMATIC
#undef STAIR_TERMINATOR_NO
#undef STAIR_TERMINATOR_YES
