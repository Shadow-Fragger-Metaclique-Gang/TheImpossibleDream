/datum/action/cooldown/spell/raise_undead_formation
	name = "Raise Undead Formation"
	desc = "Invoke forbidden magicka to summon a cohort of mindless, shambling skeletons.\nMindless skeletons can be given orders to guard, patrol, and attack by their summoner.\nThese skeletons are weaker than their more complex-jointed counterparts."
	background_icon = 'icons/mob/actions/zizomiracles.dmi'
	button_icon = 'icons/mob/actions/zizomiracles.dmi'
	button_icon_state = "skeleton_formation"

	spell_color = PATRON_COLOR_ZIZO
	cast_range = 7
	sound = 'sound/magic/magnet.ogg'
	primary_resource_cost = 40
	primary_resource_type = SPELL_COST_STAMINA
	charge_required = TRUE
	charge_time = 3 SECONDS //Quick for combat, useless outside of it mostly.
	charge_slowdown = 1
	associated_skill = /datum/skill/magic/arcane
	cooldown_time = 25 SECONDS
	zizo_spell = TRUE
	invocation_type = INVOCATION_SHOUT
	invocations = list("Evoca skeletos!")
	var/to_spawn = 4
	var/spawn_lifespan
	var/list/formation_loadouts = list(
		/datum/outfit/job/roguetown/undead_formation/axe = 30,
		/datum/outfit/job/roguetown/undead_formation/spear = 10,
		/datum/outfit/job/roguetown/undead_formation/guard = 60,
	)

/datum/action/cooldown/spell/raise_undead_formation/cast(atom/cast_on)
	. = ..()

	if(!owner)
		return FALSE

	if(istype(get_area(owner), /area/rogue/indoors/ravoxarena))
		to_chat(owner, span_userdanger("I reach for outer help, but something rebukes me! This challenge is only for me to overcome!"))
		reset_spell_cooldown()
		return FALSE

	var/turf/T = get_turf(cast_on)
	if(!isopenturf(T))
		to_chat(owner, span_warning("The targeted location is blocked. My summon fails to come forth."))
		return FALSE

	for(var/i = 1 to to_spawn)
		var/turf/spawn_turf = T

		if(i > 1)
			if(owner.dir == NORTH || owner.dir == SOUTH)
				spawn_turf = get_step(T, prob(50) ? EAST : WEST)
			else
				spawn_turf = get_step(T, prob(50) ? NORTH : SOUTH)

		if(!isopenturf(spawn_turf) || spawn_turf.is_blocked_turf())
			continue

		new /obj/effect/temp_visual/bluespace_fissure(spawn_turf)

		var/mob/living/carbon/human/species/skeleton/conjured/undead/formation/S = new(spawn_turf)
		S.loadout = pickweight(formation_loadouts)
		S.serve(owner)

		var/aggro_range = 8

		for(var/mob/living/M in view(aggro_range, S))
			if(M == S)
				continue
			if(M.stat == DEAD)
				continue
			if(M.mind)
				continue
			if(!M.has_ai_brain())
				continue
			if(M.faction_check_mob(S))
				continue
			if(M.faction_check_mob(owner))
				continue

			M.ai_bb_set(AIBLK_BASIC_MOB_CURRENT_TARGET, S)
			M.ai_bb_set(AIBLK_HIGHEST_THREAT_MOB, S)

			var/datum/component/ai_aggro_system/aggro = M.GetComponent(/datum/component/ai_aggro_system)

			if(aggro)
				aggro.add_threat_to_mob(S, 1000)
				aggro.add_threat_to_mob(owner, -1000)

		apply_mob_lifespan(S, owner, spawn_lifespan)

	return TRUE
