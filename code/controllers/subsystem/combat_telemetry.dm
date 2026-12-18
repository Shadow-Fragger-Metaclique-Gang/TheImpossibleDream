SUBSYSTEM_DEF(combat_telemetry)
	name = "Combat Telemetry"
	flags = SS_NO_INIT
	wait = 1
	var/list/open_victims = list()
	var/list/combat_skills
	var/list/labels = list()
	var/log_path
	var/log_closed = FALSE
	var/rows = 0

/datum/controller/subsystem/combat_telemetry/stat_entry(msg)
	return ..("Rows:[rows]")

/datum/controller/subsystem/combat_telemetry/fire(resumed)
	if(length(open_victims))
		close_open_hits()

/datum/controller/subsystem/combat_telemetry/proc/close_open_hits()
	for(var/mob/living/victim as anything in open_victims)
		victim.damage_record?.close_hit(victim)
	open_victims.Cut()

/datum/controller/subsystem/combat_telemetry/Recover()
	open_victims = SScombat_telemetry.open_victims
	labels = SScombat_telemetry.labels
	log_path = SScombat_telemetry.log_path
	log_closed = SScombat_telemetry.log_closed
	rows = SScombat_telemetry.rows

/datum/controller/subsystem/combat_telemetry/Shutdown()
	close_open_hits()
	if(!log_path || log_closed)
		return
	log_closed = TRUE
	rustg_log_write(log_path, "\n]\n", "false")
	fdel(unfinished_marker())

/datum/controller/subsystem/combat_telemetry/proc/unfinished_marker()
	return "[COMBAT_TELEMETRY_DIRECTORY]/unfinished_[world.port].txt"

/datum/controller/subsystem/combat_telemetry/proc/open_log()
	var/marker = unfinished_marker()
	if(fexists(marker))
		var/interrupted = trim(file2text(marker))
		if(interrupted && fexists(interrupted))
			rustg_log_write(interrupted, "\n]\n", "false")
		fdel(marker)
	var/round_name = replacetext(GLOB.rogue_round_id || "round", regex(@"[^A-Za-z0-9._-]", "g"), "_")
	log_path = "[COMBAT_TELEMETRY_DIRECTORY]/[time2text(world.realtime, "YYYY-MM-DD")]_[round_name]_[world.port].json"
	rustg_log_write(log_path, "\[\n{\"event\":\"round\",\"version\":1,\"round\":[json_encode("[GLOB.rogue_round_id]")],\"map\":[json_encode("[SSmapping.config?.map_name]")],\"started\":[json_encode(time2text(world.realtime, "YYYY-MM-DD hh:mm:ss"))]}", "false")
	rustg_file_write(log_path, marker)

/datum/controller/subsystem/combat_telemetry/proc/write_row(row)
	if(log_closed)
		return
	if(!log_path)
		open_log()
	rows++
	rustg_log_write(log_path, ",\n[row]", "false")

/datum/controller/subsystem/combat_telemetry/proc/encode_label(text)
	if(!text)
		return "null"
	. = json_encode(replacetext(replacetext("[text]", "\proper", ""), "\improper", ""))
	labels[text] = .

/datum/controller/subsystem/combat_telemetry/proc/skills_json(mob/living/fighter)
	var/list/known = fighter.skills?.known_skills
	if(!length(known))
		return
	if(!combat_skills)
		combat_skills = list()
		for(var/skill_path in subtypesof(/datum/skill/combat))
			var/datum/skill/skill = GetSkillRef(skill_path)
			if(skill)
				combat_skills[skill] = "[encode_label(skill.name)]:"
	for(var/datum/skill/skill as anything in combat_skills)
		var/level = known[skill]
		if(level)
			. = . ? "[.],[combat_skills[skill]][level]" : "[combat_skills[skill]][level]"

/datum/controller/subsystem/combat_telemetry/proc/fighter_json(mob/living/fighter)
	var/datum/mind/soul = fighter.mind
	if(!soul && isliving(fighter.loc))
		var/mob/living/outer_body = fighter.loc
		soul = outer_body.mind
	var/fighter_ckey = fighter.ckey || ckey(soul?.key)
	var/fighter_name = fighter.real_name || fighter.name
	var/fighter_job = fighter.job
	var/damage_taken = fighter.total_damage()
	return "{\"name\":[JSON_LABEL(fighter_name)],\"ckey\":[JSON_PLAIN(fighter_ckey)],\"player\":[JSON_BOOL(fighter_ckey)],\"type\":\"[fighter.type]\",\"job\":[JSON_LABEL(fighter_job)],\"stats\":{\"strength\":[fighter.STASTR],\"perception\":[fighter.STAPER],\"intelligence\":[fighter.STAINT],\"constitution\":[fighter.STACON],\"willpower\":[fighter.STAWIL],\"speed\":[fighter.STASPD],\"fortune\":[fighter.STALUC]},\"skills\":{[skills_json(fighter)]},\"health\":[JSON_NUMBER(fighter.health)],\"max_health\":[JSON_NUMBER(fighter.maxHealth)],\"damage\":[JSON_NUMBER(damage_taken)],\"blood\":[JSON_NUMBER(fighter.blood_volume)],\"stamina_used\":[JSON_NUMBER(fighter.stamina)],\"max_stamina\":[JSON_NUMBER(fighter.max_stamina)],\"energy\":[JSON_NUMBER(fighter.energy)],\"max_energy\":[JSON_NUMBER(fighter.max_energy)],\"combat_mode\":[JSON_BOOL(fighter.cmode)],\"prone\":[JSON_BOOL(!(fighter.mobility_flags & MOBILITY_STAND))]}"

/datum/controller/subsystem/combat_telemetry/proc/source_json(datum/harm_source/culprit)
	if(!culprit)
		return "null"
	return "{\"name\":[JSON_LABEL(culprit.name)],\"ckey\":[JSON_PLAIN(culprit.ckey)],\"player\":[JSON_BOOL(culprit.ckey)],\"type\":\"[culprit.mob_type]\"}"

/datum/controller/subsystem/combat_telemetry/proc/helper_json(datum/harm_source/helper, datum/damage_record/record)
	var/last_hit = record.last_harm_from(helper)
	return "{\"name\":[JSON_LABEL(helper.name)],\"ckey\":[JSON_PLAIN(helper.ckey)],\"player\":[JSON_BOOL(helper.ckey)],\"type\":\"[helper.mob_type]\",\"damage\":[record.harm_from(helper)],\"seconds_since_hit\":[isnull(last_hit) ? "null" : (world.time - last_hit) / 10]}"

/datum/controller/subsystem/combat_telemetry/proc/weapon_json(datum/weapon, label)
	if(label)
		return "{\"name\":[JSON_LABEL(label)],\"kind\":\"ability\"}"
	if(isitem(weapon))
		var/obj/item/held = weapon
		return "{\"name\":[JSON_LABEL(held.name)],\"kind\":\"item\",\"type\":\"[held.type]\",\"skill\":[JSON_PLAIN(held.associated_skill)],\"force\":[JSON_NUMBER(held.force_dynamic)],\"throw_force\":[JSON_NUMBER(held.throwforce)],\"two_handed\":[JSON_BOOL(held.wielded)],\"armor_penetration\":[JSON_NUMBER(held.armor_penetration)],\"damage_type\":[JSON_PLAIN(held.damtype)],\"sharpness\":[held.max_blade_int ? held.blade_int / held.max_blade_int : "null"],\"integrity\":[held.max_integrity ? held.obj_integrity / held.max_integrity : "null"]}"
	if(istype(weapon, /obj/projectile))
		var/obj/projectile/shot = weapon
		return "{\"name\":[JSON_LABEL(shot.name)],\"kind\":\"projectile\",\"type\":\"[shot.type]\",\"fired_from\":[JSON_PLAIN(shot.fired_from?.type)],\"force\":[JSON_NUMBER(shot.damage)],\"armor_penetration\":[JSON_NUMBER(shot.armor_penetration)],\"damage_type\":[JSON_PLAIN(shot.damage_type)]}"
	if(istype(weapon, /datum/action))
		var/datum/action/ability = weapon
		return "{\"name\":[JSON_LABEL(ability.name)],\"kind\":\"ability\",\"type\":\"[ability.type]\"}"
	if(isatom(weapon))
		var/atom/thing = weapon
		return "{\"name\":[JSON_LABEL(thing.name)],\"kind\":\"[istype(thing, /obj/effect/proc_holder) ? "ability" : "object"]\",\"type\":\"[thing.type]\"}"
	return "null"

/datum/controller/subsystem/combat_telemetry/proc/intent_json(mob/living/attacker)
	var/datum/intent/used = attacker.used_intent
	if(!used)
		return "null"
	return "{\"name\":[JSON_LABEL(used.name)],\"type\":\"[used.type]\",\"blade_class\":[JSON_PLAIN(used.blade_class)],\"armor_type\":[JSON_PLAIN(used.item_d_type)],\"damage_factor\":[JSON_NUMBER(used.damfactor)],\"penetration_factor\":[JSON_NUMBER(used.penfactor)],\"stance\":[JSON_LABEL(attacker.rmb_intent?.name)]}"

/datum/controller/subsystem/combat_telemetry/proc/limb_json(mob/living/victim, zone)
	var/obj/item/bodypart/limb = iscarbon(victim) && zone && victim.get_bodypart(check_zone(zone))
	if(!limb)
		return "null"
	return "{\"name\":[JSON_LABEL(limb.name)],\"brute\":[limb.brute_dam],\"burn\":[limb.burn_dam],\"max_damage\":[limb.max_damage],\"wounds\":[length(limb.wounds)],\"bleeding\":[JSON_NUMBER(limb.bleeding)]}"

/datum/controller/subsystem/combat_telemetry/proc/armor_json(mob/living/victim, zone)
	var/obj/item/clothing/piece
	if(ishuman(victim))
		var/mob/living/carbon/human/wearer = victim
		piece = wearer.last_armor_hit?.resolve()
	else if(isanimal(victim))
		var/mob/living/simple_animal/mount = victim
		piece = mount.bbarding
	if(!piece)
		return "null"
	var/datum/armor/ratings = piece.armor
	return "{\"name\":[JSON_LABEL(piece.name)],\"type\":\"[piece.type]\",\"weight_class\":[JSON_NUMBER(piece.armor_class)],\"integrity\":[piece.max_integrity ? piece.get_zone_integrity_ratio(zone) : "null"],\"ratings\":{\"blunt\":[ratings.getRating("blunt")],\"slash\":[ratings.getRating("slash")],\"stab\":[ratings.getRating("stab")],\"piercing\":[ratings.getRating("piercing")],\"fire\":[ratings.getRating("fire")]}}"

/datum/controller/subsystem/combat_telemetry/proc/log_hit(mob/living/victim, datum/damage_record/record, killed)
	var/mob/living/attacker = record.striker
	var/described = record.described
	write_row("{\"event\":\"hit\",\"time\":[record.hit_time / 10],\"attacker\":[fighter_json(attacker)],\"credited_to\":[source_json(record.source)],\"victim\":[fighter_json(victim)],\"weapon\":[weapon_json(record.weapon, record.weapon_label)],\"intent\":[intent_json(attacker)],\"aimed_zone\":[JSON_PLAIN(attacker.zone_selected)],\"zone\":[JSON_PLAIN(record.zone)],\"limb_before\":[record.limb_text || "null"],\"armor\":[record.armor_text || "null"],\"raw_damage\":[described ? record.raw_damage : "null"],\"armor_block\":[described ? JSON_NUMBER(record.armor_block) : "null"],\"armor_penetration\":[JSON_NUMBER(record.armor_penetration)],\"blunted\":[JSON_BOOL(record.blunted)],\"stopped_by_armor\":[JSON_BOOL(described && record.raw_damage > 0 && record.reduced_damage <= 0)],\"damage\":[JSON_NUMBER(record.dealt)],\"wounds\":\[[record.wounds_text]\],\"killed\":[JSON_BOOL(killed)],\"victim_before\":{\"health\":[JSON_NUMBER(record.health_before)],\"damage\":[JSON_NUMBER(record.damage_before)],\"blood\":[JSON_NUMBER(record.blood_before)],\"conscious\":[JSON_BOOL(record.stat_before == CONSCIOUS)],\"prone\":[JSON_BOOL(record.was_prone)],\"grabbed\":[JSON_BOOL(record.was_grabbed)],\"exposed\":[JSON_BOOL(record.was_exposed)],\"vulnerable\":[JSON_BOOL(record.was_vulnerable)]},\"distance\":[get_dist(attacker, victim)],\"area\":[JSON_LABEL(get_area_name(victim))]}")

/datum/controller/subsystem/combat_telemetry/proc/means_json(means)
	if(!means)
		return "null"
	var/means_name = means
	var/kind = "cause"
	if(ispath(means, /atom))
		var/atom/template = means
		means_name = initial(template.name)
		kind = ispath(means, /obj/projectile) ? "projectile" : (ispath(means, /obj/item) ? "item" : (ispath(means, /mob) ? "creature" : (ispath(means, /obj/effect/proc_holder) ? "ability" : "object")))
	else if(ispath(means, /datum/action))
		var/datum/action/template = means
		means_name = initial(template.name)
		kind = "ability"
	return "{\"name\":[JSON_LABEL(means_name)],\"kind\":\"[kind]\",\"type\":[ispath(means) ? "\"[means]\"" : "null"]}"

/datum/controller/subsystem/combat_telemetry/proc/entry_json(datum/harm_entry/entry)
	if(!entry)
		return "null"
	return "{\"source\":[means_json(entry.means)],\"dealt_by\":[source_json(entry.source)],\"toxin_damage\":[entry.amounts[HARM_TOXIN]],\"suffocation_damage\":[entry.amounts[HARM_SUFFOCATION]],\"surface_damage\":[entry.amounts[HARM_SURFACE]],\"seconds_since_hit\":[(world.time - entry.last_hit) / 10]}"

/datum/controller/subsystem/combat_telemetry/proc/wound_json(datum/wound/wound)
	if(!wound)
		return "null"
	return "{\"name\":[JSON_LABEL(wound.name)],\"type\":\"[wound.type]\",\"limb\":[JSON_PLAIN(wound.bodypart_owner?.body_zone)],\"critical\":[JSON_BOOL(wound.critical)],\"bleed_rate\":[JSON_NUMBER(wound.bleed_rate)],\"blood_spilled\":[JSON_NUMBER(wound.blood_spilled)],\"age_seconds\":[wound.harmed_at ? (world.time - wound.harmed_at) / 10 : "null"],\"made_by\":[source_json(wound.harm_source)],\"made_with\":[means_json(wound.harm_means)]}"

/datum/controller/subsystem/combat_telemetry/proc/log_death(mob/living/victim, datum/damage_record/record)
	var/helpers = ""
	for(var/datum/harm_source/helper as anything in record.assists)
		helpers += "[helpers ? "," : ""][helper_json(helper, record)]"
	var/breakdown = ""
	for(var/datum/harm_entry/entry as anything in record.entries)
		breakdown += "[breakdown ? "," : ""][entry_json(entry)]"
	var/open_wounds = ""
	for(var/datum/wound/wound as anything in victim.get_wounds())
		if(wound && (wound.critical || wound.bleed_rate || wound.blood_spilled))
			open_wounds += "[open_wounds ? "," : ""][wound_json(wound)]"
	write_row("{\"event\":\"death\",\"time\":[world.time / 10],\"victim\":[fighter_json(victim)],\"cause\":[JSON_LABEL(record.death_cause)],\"killed_with\":[means_json(record.killed_with)],\"delivered_by\":[means_json(record.delivered_by)],\"death_type\":\"[record.death_type]\",\"largest_source\":[means_json(record.largest_means)],\"damage_sources\":\[[breakdown]\],\"fatal_wound\":[wound_json(record.fatal_wound)],\"wounds\":\[[open_wounds]\],\"self_kill\":[JSON_BOOL(record.self_kill)],\"killer\":[record.killer ? helper_json(record.killer, record) : "null"],\"dealt_by\":[record.hit_open ? source_json(record.striker.get_harm_source()) : "null"],\"assists\":\[[helpers]\],\"area\":[JSON_LABEL(get_area_name(victim))]}")
