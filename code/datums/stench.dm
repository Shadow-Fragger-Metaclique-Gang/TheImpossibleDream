/particles/putrid_cloud
	name = "putrid_cloud"
	icon = 'icons/effects/particles/smoke.dmi'
	icon_state = list("steam_cloud_1" = 1, "steam_cloud_2" = 1, "steam_cloud_3" = 1, "steam_cloud_4" = 1, "steam_cloud_5" = 1)
	width = 160
	height = 160
	count = 9
	spawning = 0.2
	lifespan = generator(GEN_NUM, 4.5 SECONDS, 7 SECONDS)
	fadein = 1.4 SECONDS
	fade = 2.5 SECONDS
	position = generator(GEN_BOX, list(-13, -9, 0), list(13, 7, 0), NORMAL_RAND)
	velocity = generator(GEN_BOX, list(-0.35, 0.02, 0), list(0.35, 0.18, 0), UNIFORM_RAND)
	drift = generator(GEN_BOX, list(-0.02, -0.02, 0), list(0.02, 0.02, 0), UNIFORM_RAND)
	gravity = list(0, 0.004)
	friction = 0.02
	scale = generator(GEN_VECTOR, list(0.5, 0.5), list(0.8, 0.8), UNIFORM_RAND)
	grow = 0.011
	var/list/hues = list("#a3a5526b", "#8e94456b", "#7a84386b")

/particles/putrid_cloud/New()
	. = ..()
	color = pick(hues)

/particles/putrid_cloud/ripe
	name = "putrid_cloud_ripe"
	width = 224
	height = 224
	count = 20
	spawning = 0.3
	lifespan = generator(GEN_NUM, 6 SECONDS, 9.5 SECONDS)
	fadein = 1.6 SECONDS
	fade = 3.5 SECONDS
	position = generator(GEN_BOX, list(-16, -11, 0), list(16, 9, 0), NORMAL_RAND)
	velocity = generator(GEN_BOX, list(-0.9, -0.1, 0), list(0.9, 0.4, 0), UNIFORM_RAND)
	friction = 0.012
	scale = generator(GEN_VECTOR, list(0.6, 0.6), list(1, 1), UNIFORM_RAND)
	grow = 0.013
	hues = list("#9a94406b", "#7a7d306b", "#59651f6b")

/particles/putrid_cloud/wisps
	name = "putrid_cloud_wisps"
	count = 4
	spawning = 0.06
	hues = list("#a3a55257", "#8e944557", "#7a843857")

/obj/effect/abstract/particle_holder/cached/stench
	icon = 'icons/roguetown/mob/rotten.dmi'
	icon_state = "rotten"
	vis_flags = NONE
	appearance_flags = KEEP_APART|KEEP_TOGETHER|TILE_BOUND|PIXEL_SCALE|LONG_GLIDE|RESET_TRANSFORM|RESET_COLOR|RESET_ALPHA

/obj/effect/abstract/particle_holder/cached/stench/Destroy(force)
	var/mob/living/corpse = parent
	if(istype(corpse))
		corpse.vis_contents -= src
	return ..()

/datum/stench
	var/mob/living/corpse
	var/level = STENCH_NONE
	var/obj/effect/abstract/particle_holder/cached/stench/cloud

/datum/stench/New(mob/living/new_corpse)
	corpse = new_corpse
	START_PROCESSING(SSpollutants, src)

/datum/stench/Destroy()
	STOP_PROCESSING(SSpollutants, src)
	QDEL_NULL(cloud)
	corpse = null
	return ..()

/datum/stench/proc/set_level(new_level)
	if(level == new_level)
		return
	level = new_level
	QDEL_NULL(cloud)
	if(reeking())
		show_cloud()

/datum/stench/proc/reeking()
	return (corpse.stat == DEAD || corpse.rots_on_its_feet()) && isopenturf(corpse.loc) && !corpse.is_submerged()

/datum/stench/proc/show_cloud()
	if(corpse.rogue_sneaking)
		QDEL_NULL(cloud)
		return
	if(QDELETED(cloud) && !shares_cloud())
		cloud = new(corpse, cloud_type(), NONE, 4)

/datum/stench/proc/cloud_type()
	if(level >= STENCH_PUTRID)
		return /particles/putrid_cloud/ripe
	return corpse.stat == DEAD ? /particles/putrid_cloud : /particles/putrid_cloud/wisps

/datum/stench/proc/shares_cloud()
	for(var/mob/living/other in range(1, corpse))
		if(other != corpse && (locate(/obj/effect/abstract/particle_holder/cached/stench) in other.vis_contents))
			return TRUE
	return FALSE

/datum/stench/proc/nose_near(turf/ground)
	for(var/mob/living/smeller in GLOB.player_list)
		if(smeller.stat != DEAD && smeller.z == ground.z && get_dist(smeller, ground) <= STENCH_REACH)
			return TRUE
	return FALSE

/datum/stench/process()
	if(!reeking())
		QDEL_NULL(cloud)
		return
	show_cloud()
	var/turf/open/ground = corpse.loc
	if(!nose_near(ground))
		return
	if(level >= STENCH_PUTRID)
		ground.pollute_turf(/datum/pollutant/rot, 40, 160)
	else
		ground.pollute_turf(/datum/pollutant/rot, 15, 60)

/mob/living
	var/datum/stench/stench
	var/reeks_alive = FALSE

/mob/living/proc/set_stench(level)
	if(!level && reeks_alive && stat != DEAD)
		level = STENCH_ROTTING
	if(!level)
		QDEL_NULL(stench)
		return
	if(!stench)
		stench = new(src)
	stench.set_level(level)

/mob/living/proc/start_reeking()
	reeks_alive = TRUE
	set_stench(STENCH_ROTTING)

/mob/living/proc/stop_reeking()
	reeks_alive = FALSE
	set_stench(STENCH_NONE)

/mob/living/proc/rots_on_its_feet()
	return reeks_alive

/mob/living/carbon/rots_on_its_feet()
	if(!reeks_alive)
		return FALSE
	for(var/obj/item/bodypart/part as anything in bodyparts)
		if(part.has_rotten_flesh())
			return TRUE
	return FALSE

/mob/living/carbon
	var/next_gag = 0

/mob/living/carbon/can_smell()
	return !is_holding_breath() && ..()

/mob/living/carbon/proc/sickened_by_rot()
	if(stat != CONSCIOUS || !mind || !can_smell() || ARTIFICIAL_BODY(src))
		return FALSE
	if(HAS_TRAIT(src, TRAIT_NOSTINK) || HAS_TRAIT(src, TRAIT_NOBREATH) || HAS_TRAIT(src, TRAIT_ROTMAN) || HAS_TRAIT(src, TRAIT_DEADITE))
		return FALSE
	return !physician_mask_check(src)

/mob/living/carbon/proc/breathe_rot(amount)
	if(!sickened_by_rot())
		return
	add_stress(/datum/stressevent/miasmagas)
	if(cmode || in_combat_until > world.time)
		return
	var/foul = amount >= ROT_STENCH_FOUL
	if(!mob_timers["puke"] || world.time > mob_timers["puke"] + ROT_PUKE_INTERVAL)
		add_nausea(foul ? 5 : 2)
	if(world.time < next_gag)
		return
	next_gag = world.time + rand(15 SECONDS, 30 SECONDS)
	if(foul)
		INVOKE_ASYNC(src, PROC_REF(emote), "gag")
	else
		visible_message(span_notice("[src] wrinkles [p_their()] nose."), span_warning("The stench turns my stomach."))
