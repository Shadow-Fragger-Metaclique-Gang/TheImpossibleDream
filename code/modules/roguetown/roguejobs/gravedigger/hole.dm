#define PIT_FILTER_ID "pit_mask"
#define PIT_RIM_HEIGHT 13

/obj/structure/closet/dirthole
	name = "hole"
	desc = "A modest hole dug into the dirt."
	icon_state = "hole1"
	icon = 'icons/turf/roguefloor.dmi'
	var/stage = 1
	var/turf/open/floor/rogue/soil/mastert
	var/faildirt = 0
	mob_storage_capacity = 3
	allow_dense = TRUE
	opened = TRUE
	density = FALSE
	anchored = TRUE
	can_buckle = FALSE
	max_integrity = 0
	buckle_lying = 90
	plane = FLOOR_PLANE
	layer = 2.8
	smoothing_flags = SMOOTH_EDGE
	var/list/rim

/obj/structure/closet/dirthole/grave
	desc = "A hole big enough for a coffin."
	stage = 3
	faildirt = 3
	icon_state = "grave"

/obj/structure/closet/dirthole/closed
	desc = "A mound of dirt with something below."
	stage = 4
	faildirt = 3
	climb_offset = 10
	icon_state = "gravecovered"
	opened = FALSE
	locked = TRUE

/obj/structure/closet/dirthole/container_resist(mob/living/user) // like that once scene from Kill Bill, crawl out of a grave.
	..()
	if(!src.locked == TRUE) // if we're not locked in, we don't need to crawl out.
		return
	if(!src.opened == FALSE) // if it's already open we can just get out.
		return
	if(src.stage != 4) // if we're not in a closed grave, we don't need to crawl out.
		return
	var/mob/living/carbon/stuck = user // Let's get carbonated.
	if (!stuck.has_hand_for_held_index(stuck.active_hand_index)) // Do we have a functioning hand?
		to_chat(user, span_warning("I can't dig out of here, I can't move my hand!"))
		return
	if (stuck.handcuffed) // Are we handcuffed?
		to_chat(user, span_warning("I can't dig out of here, I'm handcuffed!"))
		return
	to_chat(user, span_warning("I start clawing at the dirt for a way out!"))
	playsound(src, 'sound/foley/climb.ogg', 100, TRUE) // dirt shaking noises.
	playsound(usr, 'sound/foley/climb.ogg', 100, TRUE)
	if (do_after(user, 15 SECONDS, TRUE, src))
		user.visible_message(span_alert("A hand bursts from [src]!"),span_alert("I've managed to penetrate the surface of [src] with my hand!"))
		playsound(src, 'sound/foley/plantcross1.ogg', 100, TRUE)
		playsound(usr, 'sound/foley/plantcross1.ogg', 100, TRUE)
		if (do_after(user, 10 SECONDS, TRUE, src))
			src.stage--
			src.update_icon()
			src.climb_offset = 0
			src.open()
			playsound(src, 'sound/foley/breaksound.ogg', 100, TRUE)
			playsound(src, 'sound/foley/bodyfall (3).ogg', 90, TRUE)
			user.visible_message(span_warning("[user] emerges from [src]!"),span_alert("I emerge from [src]!"))

/obj/structure/closet/dirthole/closed/loot
	var/hole_looted = FALSE
	var/lootroll = 0

/obj/structure/closet/dirthole/closed/loot/Initialize(mapload)
	. = ..()
	lootroll = rand(1,6)

/obj/structure/closet/dirthole/closed/loot/open()
	if(!hole_looted)
		hole_looted = TRUE
		switch(lootroll)
			if(1)
				new /mob/living/carbon/human/species/skeleton/npc/easy(mastert) //Let's go gambling
			if(2)
				new /obj/structure/closet/crate/chest/coffinlootbox(mastert) //How it be
			if(3)
				new /mob/living/carbon/human/species/skeleton/npc/medium(mastert) //How it be
			if(4)
				new /mob/living/carbon/human/species/skeleton/npc/medium(mastert)
				new /obj/structure/closet/crate/chest/coffinlootbox_middle(mastert) //Starts locked
			if(5)
				new /mob/living/carbon/human/species/skeleton/npc/hard(mastert)
			if(6)
				new /mob/living/carbon/human/species/skeleton/npc/hard(mastert) //Starts locked & has a skeleton guard
				new /obj/structure/closet/crate/chest/coffinlootbox_high(mastert)
	..()

/obj/structure/closet/dirthole/closed/loot/examine(mob/user)
	. = ..()
	if(HAS_TRAIT(user, TRAIT_SOUL_EXAMINE))
		if(lootroll % 2)
			. += span_warning("Better let this one sleep.")
	if(HAS_TRAIT(user, TRAIT_GRAVEROBBER))
		if(!(lootroll % 2))
			. += span_warning("There seem to be some loot for me here.")

/obj/structure/closet/dirthole/insertion_allowed(atom/movable/AM)
	if(istype(AM, /obj/structure/closet/crate/coffin) || istype(AM, /obj/structure/closet/burial_shroud))
		for(var/mob/living/M in contents)
			return FALSE
		for(var/obj/structure/closet/C in contents)
			if(istype(C, /obj/structure/closet/crate/coffin))
				return TRUE
			return FALSE
		return TRUE
	. = ..()

/obj/structure/closet/dirthole/toggle(mob/living/user)
	return

/obj/structure/closet/dirthole/attack_hand(mob/living/user)
	. = ..()
	if(!HAS_TRAIT(user, TRAIT_SOUL_EXAMINE))
		return

	var/atom/movable/coffin = src
	var/list/valid_corpses = list()
	var/has_consecrated = FALSE

	// --- scan + classify ---
	for(var/mob/living/corpse in coffin)
		if(!corpse || QDELETED(corpse))
			continue

		if(corpse.stat != DEAD)
			to_chat(user, "This grave is restless with lyfe, as if its denizen is not dead.")
			return

		if(corpse.burialrited)
			has_consecrated = TRUE
			continue

		valid_corpses += corpse

	// --- nothing to do ---
	if(!length(valid_corpses))
		if(has_consecrated)
			to_chat(user, "You feel a comforting stillness. All within are already consecrated.")
		else
			to_chat(user, "There is nothing here to consecrate.")
		return

	// --- ritual start ---
	if(has_consecrated)
		to_chat(user, "Some within already rest. I shall tend to the remaining souls.")
	else
		to_chat(user, "I begin my burial rites...")

	if(!do_after(user, 50))
		return

	// --- prayer (once) ---
	var/list/necra_prayers = list(
		"#Rest thy soul for all aeon within Necra's embrace!",
		"#May the Undermaiden cradle thee beyond the veil.",
		"#Let thy weary spirit find stillness in Necra's grasp.",
		"#From flesh to silence, may she guide thee gently.",
		"#Sleep now, for the Undermaiden has come.",
		"#Thy wandering ends; be gathered into her quiet.",
		"#May thy sins and sorrows fade in her shadow.",
		"#Be unburdened, child of ash, and pass on.",
		"#The veil parts for thee—walk without fear.",
		"#Necra calls, and thou shalt answer in peace.",
		"#Lay down thy struggle; her hand awaits thee.",
		"#From dust thou came, to her thou return.",
		"#Let silence take thee, and be made whole.",
		"#No longer lost, no longer bound—go softly.",
		"#Her embrace is cold, yet kinder than the world.",
		"#Rest now beneath her watchful stillness.",
		"#Thy echo fades, thy journey ends.",
		"#Be freed from pain, and carried beyond.",
		"#The Undermaiden weeps thee into slumber.",
		"#All things end—may thine end be gentle.",
		"#Cast off thy burden; Necra gathers thee.",
		"#Drift now into the hush beyond breath.",
		"#Thy final step is guided by her hand.",
		"#Be still, and know the end of suffering.",
		"#No shadow follows where she leads.",
		"#The long night welcomes thee home.",
		"#Fade now, as all must fade, in her grace.",
		"#Thy name is whispered, then laid to rest.",
		"#Be neither fearful nor alone—she is with thee.",
		"#In her silence, thou art made eternal."
	)

	user.say(pick(necra_prayers))

	var/count = length(valid_corpses)

	to_chat(user, "I have extracted [count] strand\s of luxthread, proof of passing.")
	playsound(user, 'sound/misc/bellold.ogg', 20)

	// --- apply burial rites ---
	for(var/mob/living/corpse in valid_corpses)
		corpse.burialrited = TRUE

	// --- spawn rewards ---
	for(var/i = 1 to count)
		new /obj/item/soulthread(get_turf(user))

	SEND_SIGNAL(user, COMSIG_GRAVE_CONSECRATED, src)
	record_round_statistic(STATS_GRAVES_CONSECRATED)

/obj/structure/closet/dirthole/attackby(obj/item/attacking_item, mob/user, params)
	if(istype(attacking_item, /obj/item/rogueweapon/pick) || istype(attacking_item, /obj/item/rogueweapon/contraption/pick/drill))
		if(stage == 3 && (istype(user.used_intent, /datum/intent/pick) || istype(user.used_intent, /datum/intent/drill)))
			carve_stairs(attacking_item, user)
			return TRUE
		return ..()
	if(!istype(attacking_item, /obj/item/rogueweapon/shovel))
		return ..()
	var/obj/item/rogueweapon/shovel/attacking_shovel = attacking_item
	if(user.used_intent.type != /datum/intent/shovelscoop)
		return

	if(attacking_shovel.heldclod)
		if(stage > 2)
			visible_message(span_notice("[user] begins filling [src]."))
			if(!do_after(user, 3 SECONDS, TRUE, src, TRUE))
				return
		playsound(loc,'sound/items/empty_shovel.ogg', 100, TRUE)
		QDEL_NULL(attacking_shovel.heldclod)
		if(stage == 3) //close grave
			stage = 4
			climb_offset = 10
			locked = TRUE
			close()
			var/founds
			for(var/atom/A in contents)
				founds = TRUE
				break
			if(!founds)
				stage = 2
				climb_offset = 0
				locked = FALSE
				open()
			update_icon()
		else if(stage < 4)
			stage--
			climb_offset = 0
			update_icon()
			if(stage == 0)
				qdel(src)
		attacking_shovel.update_icon()
		return
	else
		if(stage == 3)
			dig_through(attacking_shovel, user)
			return
		var/used_str = 10
		if(iscarbon(user))
			var/mob/living/carbon/C = user
			if(C.domhand)
				used_str = C.get_str_arms(C.used_hand)
			// [SURREALIS-EDIT] - VRCOMBAT
			// C.stamina_add(max(60 - (used_str * 5), 1)) // SURREALIS-EDIT - ORIGINAL
			C.stamina_add(max(60 - (used_str * 5), 1), skill_used = /datum/skill/misc/athletics)
			// [/SURREALIS-EDIT]
		if(stage < 3)
			if(faildirt < 2)
				if(prob(used_str * 5))
					stage++
				else
					faildirt++
			else
				stage++
		if(stage == 4)
			stage = 3
			climb_offset = 0
			locked = FALSE
			open()
			for(var/obj/structure/gravemarker/G in loc)
				record_featured_stat(FEATURED_STATS_CRIMINALS, user)
				record_round_statistic(STATS_GRAVES_ROBBED)
				qdel(G)
				if(isliving(user))
					var/mob/living/L = user
					if(!HAS_TRAIT(L, TRAIT_GRAVEROBBER))
						L.apply_status_effect(/datum/status_effect/debuff/cursed)
		update_icon()
		attacking_shovel.heldclod = new(attacking_shovel)
		user.earn_stat(STATKEY_STR, GROWTH_LABOR)
		attacking_shovel.update_icon()
		playsound(loc,'sound/items/dig_shovel.ogg', 100, TRUE)
		return

/obj/structure/closet/dirthole/proc/can_dig_into(turf/below)
	if(!mastert)
		return FALSE
	var/area/rogue/hollow = below.loc
	return !istype(hollow) || !hollow.ceiling_protected

/obj/structure/closet/dirthole/proc/can_dig_through(mob/living/user)
	var/turf/below = get_step_multiz(src, DOWN)
	var/complaint
	if(!below || istype(below, /turf/closed/mineral/rogue/bedrock))
		complaint = "I've hit bedrock, it's TOO HARD!"
	else if(!can_dig_into(below))
		complaint = "I can't dig myself any deeper."
	else if(!isopenturf(below) && !ismineralturf(below))
		complaint = "Artificial material lies below, I can't dig through that."
	if(!complaint)
		return TRUE
	to_chat(user, span_warning(complaint))
	return FALSE

/obj/structure/closet/dirthole/proc/dig_through(obj/item/rogueweapon/shovel/shovel, mob/living/user)
	if(user.doing || !can_dig_through(user))
		return
	var/turf/pit = mastert
	var/turf/closed/mineral/rock = get_step_multiz(pit, DOWN)
	if(istype(rock))
		user.visible_message(span_notice("[user] starts digging through the rock at the bottom of [src]."), span_notice("I start digging through the rock at the bottom of [src]."))
		playsound(pit, 'sound/items/dig_shovel.ogg', 100, TRUE)
		if(!do_after(user, clamp(20 - user.STASTR, 4, 15) SECONDS, TRUE, src))
			return
		if(QDELETED(src) || stage != 3 || shovel.heldclod || !can_dig_through(user))
			return
		user.stamina_add(max(60 - (user.STASTR * 5), 1), skill_used = /datum/skill/misc/athletics)
		playsound(pit, 'sound/combat/hits/onstone/stonedeath.ogg', 100, TRUE)
	shovel.heldclod = new(shovel)
	user.earn_stat(STATKEY_STR, GROWTH_LABOR)
	shovel.update_icon()
	playsound(pit, 'sound/items/dig_shovel.ogg', 100, TRUE)
	pit.open_pit(user)

/obj/structure/closet/dirthole/proc/can_carve_stairs(mob/living/user)
	var/turf/below = get_step_multiz(src, DOWN)
	var/facing = get_dir(user, src)
	var/turf/way_out = below && get_step(below, facing)
	var/complaint
	if(!below || istype(below, /turf/closed/mineral/rogue/bedrock))
		complaint = "I've hit bedrock, it's TOO HARD!"
	else if(!can_dig_into(below))
		complaint = "I can't dig myself any deeper."
	else if(isopenturf(below))
		complaint = "I need something solid below to carve out a staircase."
	else if(!ismineralturf(below))
		complaint = "Artificial material lies below, I can't carve a staircase out of that."
	else if(!(facing in GLOB.cardinals) || !isfloorturf(user.loc))
		complaint = "I need to stand on solid ground adjacent to the pit to do that."
	else if(!way_out || !can_dig_into(way_out))
		complaint = "I can't carve a staircase in that direction."
	else if(istype(way_out, /turf/closed/mineral/rogue/bedrock))
		complaint = "I've hit bedrock, it's TOO HARD!"
	else if(!ismineralturf(way_out) && (!isfloorturf(way_out) || way_out.is_blocked_turf(TRUE) || (locate(/obj/structure/stairs) in way_out)))
		complaint = "Something is in the way."
	else if(locate(/mob/living) in mastert)
		complaint = "I need to empty the pit first!"
	if(!complaint)
		return TRUE
	to_chat(user, span_warning(complaint))
	return FALSE

/obj/structure/closet/dirthole/proc/carve_stairs(obj/item/rogueweapon/tool, mob/living/user)
	if(!can_carve_stairs(user))
		return
	var/obj/item/rogueweapon/contraption/pick/drill/drill = tool
	if(istype(drill) && drill.current_charge < 10)
		to_chat(user, span_warning("Not enough fuel."))
		return
	user.visible_message(span_notice("[user] starts carving a staircase down into the rock."), span_notice("I start carving a staircase down into the rock."))
	playsound(src, pick(user.used_intent.hitsound), 100, TRUE)
	if(!do_after(user, (10 - user.get_skill_level(/datum/skill/labor/mining)) SECONDS, TRUE, src))
		return
	if(QDELETED(src) || stage != 3 || !can_carve_stairs(user))
		return
	if(istype(drill))
		drill.current_charge -= 10
	else
		user.stamina_add(25, skill_used = /datum/skill/labor/mining)
	var/turf/open/floor/rogue/pit = mastert
	var/climb_dir = get_dir(pit, user)
	var/turf/way_out = get_step(get_step_multiz(pit, DOWN), REVERSE_DIR(climb_dir))
	if(ismineralturf(way_out))
		var/turf/closed/mineral/rock = way_out
		playsound(pit, rock.break_sound, 100, TRUE)
		rock.mined_by(user)
	qdel(src)
	for(var/turf/step_turf as anything in list(pit, way_out))
		var/obj/structure/stairs/stone/flight = new(step_turf)
		flight.setDir(climb_dir)
		flight.carved_pit = step_turf == pit
		var/turf/open/floor/rogue/footing = step_turf
		if(istype(footing))
			footing.mineshaft_floor = FALSE
	user.visible_message(span_notice("[user] carves a staircase down into the rock."), span_notice("I carve a staircase down into the rock."))
	log_craft("[user.real_name], ([user.ckey]) has carved stairs at [AREACOORD(pit)]")

/datum/status_effect/debuff/cursed
	id = "cursed"
	alert_type = /atom/movable/screen/alert/status_effect/debuff/cursed
	effectedstats = list(STATKEY_LCK = -3)
	duration = 10 MINUTES

/atom/movable/screen/alert/status_effect/debuff/cursed
	name = "Cursed"
	desc = "I feel... unlucky."
	icon_state = "debuff"

/obj/structure/closet/dirthole/MouseDrop_T(atom/movable/O, mob/living/user)
	var/turf/T = get_turf(src)
	if(istype(O, /obj/structure/closet/crate/coffin))
		O.forceMove(T)
	if(!istype(O) || O.anchored || istype(O, /atom/movable/screen))
		return
	if(!istype(user) || user.incapacitated() || !(user.mobility_flags & MOBILITY_STAND))
		return
	if(!Adjacent(user) || !user.Adjacent(O))
		return
	if(user == O) //try to climb onto it
		return ..()
	if(!opened)
		return
	if(!isturf(O.loc))
		return

	var/actuallyismob = 0
	if(isliving(O))
		actuallyismob = 1
	else if(!isitem(O))
		return
	var/list/targets = list(O, src)
	add_fingerprint(user)
	user.visible_message(span_warning("[user] [actuallyismob ? "tries to ":""]stuff [O] into [src]."), \
								span_warning("I [actuallyismob ? "try to ":""]stuff [O] into [src]."), \
								span_hear("I hear clanging."))
	if(actuallyismob)
		if(do_after_mob(user, targets, 40))
			user.visible_message(span_notice("[user] stuffs [O] into [src]."), \
										span_notice("I stuff [O] into [src]."), \
										span_hear("I hear a loud bang."))
			O.forceMove(T)
			user_buckle_mob(O, user)
	else
		O.forceMove(T)
	return 1

/obj/structure/closet/dirthole/take_contents()
	var/atom/L = drop_location()
	..()
	for(var/obj/structure/closet/crate/coffin/C in L)
		if(C != src && insert(C) == -1)
			break


/obj/structure/closet/dirthole/close(mob/living/user)
	if(!opened || !can_close(user))
		return FALSE
	take_contents()
	for(var/mob/A in contents)
		if((A.stat) && (istype(A, /mob/living/carbon/human)))
			var/mob/living/carbon/human/B = A
			B.buried = TRUE
	for(var/obj/structure/closet/crate/coffin/C in contents)
		for(var/mob/living/carbon/human/D in C.contents)
			D.buried = TRUE
	opened = FALSE
//	update_icon()
	return TRUE

/obj/structure/closet/dirthole/dump_contents()
	for(var/mob/A in contents)
		if((istype(A, /mob/living/carbon/human)))
			var/mob/living/carbon/human/B = A
			B.buried = FALSE
	..()

/obj/structure/closet/dirthole/open(mob/living/user)
	if(opened)
		return
	opened = TRUE
	dump_contents()
	update_icon()
	return 1


/obj/structure/closet/dirthole/update_icon()
	switch(stage)
		if(1)
			name = "hole"
			icon_state = "hole1"
			can_buckle = FALSE
		if(2)
			name = "hole"
			icon_state = "hole2"
			can_buckle = FALSE
		if(3)
			name = "pit"
			icon_state = "grave"
			can_buckle = TRUE
		if(4)
			name = "grave"
			icon_state = "gravecovered"
			can_buckle = FALSE
	QUEUE_SMOOTH(src)

/obj/structure/closet/dirthole/smooth()
	if(rim)
		cut_overlay(rim)
		rim = null
	var/turf/here = loc
	if(stage > 3 || !isturf(here))
		return
	var/tile = world.icon_size
	for(var/turf/near in orange(1, here))
		if((near.smoothing_flags & SMOOTH_QUEUED) && (near.flags_1 & INITIALIZED_1))
			near.smooth_icon()
		for(var/image/edge as anything in near.neighborlay_list)
			if(edge.pixel_x != (here.x - near.x) * tile || edge.pixel_y != (here.y - near.y) * tile)
				continue
			var/image/cover = image(edge.icon, null, edge.icon_state, layer + 0.001 + edge.layer - TURF_DECAL_LAYER)
			cover.color = near.color
			LAZYADD(rim, cover)
	if(rim)
		add_overlay(rim)

/obj/structure/closet/dirthole/Initialize(mapload)
	update_icon()
	var/turf/open/floor/rogue/soil/T = loc
	if(is_dirt_floor(T))
		mastert = T
		T.holie = src
		if(T.muddy)
			if(prob(55))
				if(prob(20))
					if(prob(5))
						new /obj/item/natural/worms/grubs(T)
					else
						new /obj/item/natural/worms/leech(T)
				else
					new /obj/item/natural/worms(T)
			if(!(locate(/obj/item/natural/clay) in T))
				if(prob(25))
					new /obj/item/natural/clay(T)
		else
			if(prob(23))
				new /obj/item/natural/stone(T)
			if(prob(18))
				new /obj/item/natural/clay(T)
	return ..()

/obj/structure/closet/dirthole/Destroy()
	if(mastert && mastert.holie == src)
		mastert.holie = null
	return ..()

/obj/structure/closet/dirthole/post_buckle_mob(mob/living/M)
	. = ..()
	RegisterSignal(M, COMSIG_MOVABLE_MOVED, PROC_REF(on_occupant_moved))
	on_occupant_moved(M)

/obj/structure/closet/dirthole/post_unbuckle_mob(mob/living/M)
	. = ..()
	UnregisterSignal(M, COMSIG_MOVABLE_MOVED)
	M.set_in_pit(FALSE)

/obj/structure/closet/dirthole/proc/on_occupant_moved(mob/living/M)
	SIGNAL_HANDLER
	M.set_in_pit(M.loc == loc)

/mob/living
	var/obj/effect/submersion_mask/pit/pit_mask

/obj/effect/submersion_mask/pit
	icon_state = ""

/obj/effect/submersion_mask/pit/Initialize(mapload)
	. = ..()
	icon = get_mask_icon()

/obj/effect/submersion_mask/pit/proc/get_mask_icon()
	var/static/icon/cutter
	if(cutter)
		return cutter
	var/tile = world.icon_size
	cutter = icon('icons/turf/roguefloor.dmi', "grave_above")
	cutter.Crop(1 - tile, 1 - tile, tile * 2, tile * 2)
	cutter.DrawBox(SUBMERSION_MASK_SOLID, 1, 1, tile * 3, tile)
	cutter.DrawBox(SUBMERSION_MASK_SOLID, 1, tile + 1, tile, tile + PIT_RIM_HEIGHT)
	cutter.DrawBox(SUBMERSION_MASK_SOLID, tile * 2 + 1, tile + 1, tile * 3, tile + PIT_RIM_HEIGHT)
	return cutter

/mob/living/proc/set_in_pit(sunken)
	if(!sunken == !pit_mask)
		return
	if(sunken)
		pit_mask = new
		pit_mask.render_target = "*[REF(pit_mask)]"
		vis_contents += pit_mask
		plane = GAME_PLANE_SUNKEN
		add_filter(PIT_FILTER_ID, 1, alpha_mask_filter(0, 0, null, pit_mask.render_target, MASK_INVERSE))
		update_pit_mask()
	else
		remove_filter(PIT_FILTER_ID)
		vis_contents -= pit_mask
		QDEL_NULL(pit_mask)
		plane = initial(plane)
	if(!QDELETED(src))
		update_vision_cone()
	if(ismob(pulledby))
		var/mob/puller = pulledby
		puller.update_vision_cone()

/mob/living/proc/update_pit_mask()
	if(!pit_mask)
		return
	var/list/size = SUBMERSION_ICON_SIZE(src)
	var/matrix/turned = transform
	var/list/frame = SUBMERSION_FRAME(turned)
	var/middle = world.icon_size / 2
	pit_mask.transform = submersion_mask_matrix(middle - size[2] / 2 - pixel_y - pixel_z, 0, frame, middle - size[1] / 2 - pixel_x - pixel_w)

#undef PIT_FILTER_ID
#undef PIT_RIM_HEIGHT
