/obj/item/bodypart/proc/has_rotten_flesh()
	return !skeletonized && rotted && is_organic_limb()

/obj/item/bodypart/proc/strip_rotten_flesh()
	if(!has_rotten_flesh())
		return FALSE
	var/datum/wound/infection/infection = has_wound(/datum/wound/infection)
	if(infection && owner)
		infection.advance_to(INFECTION_STAGE_SKELETAL)
	else
		if(infection)
			infection.infection_stage = INFECTION_STAGE_SKELETAL
			infection.check_name = null
		skeletonize(FALSE)
	update_limb()
	if(owner)
		update_disabled()
		owner.update_body()
	else
		update_icon_dropped()
	return TRUE

/obj/item/bodypart/attackby(obj/item/I, mob/living/user, params)
	if(owner || user.cmode)
		return ..()
	if(istype(I, /obj/item/needle) && has_wound(/datum/wound/flesh_graft))
		var/obj/item/needle/needle = I
		needle.sew_loose_graft(src, user)
		return TRUE
	if((I.type in GLOB.flesh_graft_meats) && needs_flesh_graft())
		graft_loose_limb(I, user)
		return TRUE
	if(I.get_sharpness() && has_rotten_flesh())
		strip_loose_limb(I, user)
		return TRUE
	return ..()

/obj/item/bodypart/proc/loose_step_succeeds(datum/surgery_step/step, obj/item/tool, mob/living/user)
	var/implement_type = step.tool_check(user, tool)
	var/chance = (step.implements[implement_type] || 100) * step.get_skill_modifier(user)
	if(prob(chance))
		return TRUE
	to_chat(user, span_danger("<b>[step.name] FAILED</b> on [src]: my hands slipped. The surgery has not progressed."))
	return FALSE

/obj/item/bodypart/proc/strip_loose_limb(obj/item/tool, mob/living/user)
	var/datum/surgery_step/excise_rot/step = locate(/datum/surgery_step/excise_rot) in GLOB.surgery_steps
	if(!step.meets_skill_requirement(user))
		to_chat(user, span_warning("I don't know enough medicine to cut away rotten flesh."))
		return
	user.visible_message(span_notice("[user] begins to cut the rotten flesh from [src]."), span_notice("I begin to cut the rotten flesh from [src]..."))
	playsound(src, step.preop_sound, 75, TRUE, -2)
	if(!do_after(user, step.time, target = src))
		to_chat(user, span_danger("<b>[step.name] FAILED</b> on [src]: I was interrupted. The surgery has not progressed."))
		return
	if(!loose_step_succeeds(step, tool, user) || !strip_rotten_flesh())
		return
	playsound(src, step.success_sound, 75, TRUE, -2)
	user.visible_message(span_notice("[user] cuts the rotten flesh away from [src], down to the bone."), span_notice("I cut the rotten flesh away from [src], down to the bone."))

/obj/item/bodypart/proc/graft_loose_limb(obj/item/meat, mob/living/user)
	var/datum/surgery_step/graft_flesh/step = locate(/datum/surgery_step/graft_flesh) in GLOB.surgery_steps
	if(user.get_skill_level(/datum/skill/misc/medicine) < SKILL_LEVEL_MASTER)
		to_chat(user, span_warning("I lack the skill to build flesh back onto bare bone."))
		return
	user.visible_message(span_notice("[user] begins to lay [meat] over the bare bone of [src]."), span_notice("I begin to lay [meat] over the bare bone of [src]..."))
	playsound(src, step.preop_sound, 75, TRUE, -2)
	if(!do_after(user, step.time, target = src))
		to_chat(user, span_danger("<b>[step.name] FAILED</b> on [src]: I was interrupted. The surgery has not progressed."))
		return
	if(QDELETED(meat) || !needs_flesh_graft() || !loose_step_succeeds(step, meat, user))
		return
	LAZYADD(wounds, new /datum/wound/flesh_graft)
	qdel(meat)
	playsound(src, step.success_sound, 75, TRUE, -2)
	user.visible_message(span_notice("[user] grafts flesh onto [src]."), span_notice("I graft fresh flesh onto [src]. It must be sewn in place."))

/obj/item/bodypart/proc/rot_festering_flesh()
	var/datum/wound/infection/infection = has_wound(/datum/wound/infection)
	if(infection?.infection_stage != INFECTION_STAGE_FESTERING)
		return FALSE
	infection.advance_stage()
	return TRUE

/mob/living/proc/vermin_strip_rot()
	return FALSE

/mob/living/carbon/vermin_strip_rot()
	if(stat != DEAD)
		return FALSE
	var/stripped = 0
	for(var/obj/item/bodypart/part as anything in bodyparts)
		if(part.strip_rotten_flesh())
			stripped++
	if(stripped)
		visible_message(span_necrosis("The vermin devour the rotten flesh of [src] down to the bone!"))
	return stripped

/datum/surgery_step/excise_rot
	name = "excise rotten flesh"
	implements = list(
		/obj/item/rogueweapon/surgery/scalpel = 80,
		TOOL_KNIFE = 50,
	)
	possible_locs = list(
		BODY_ZONE_R_ARM,
		BODY_ZONE_L_ARM,
		BODY_ZONE_R_LEG,
		BODY_ZONE_L_LEG,
	)
	target_mobtypes = list(/mob/living/carbon/human)
	time = 8 SECONDS
	surgery_flags = SURGERY_INCISED
	surgery_flags_blocked = SURGERY_CONSTRUCT
	skill_min = SKILL_LEVEL_APPRENTICE
	skill_median = SKILL_LEVEL_JOURNEYMAN
	preop_sound = 'sound/surgery/scalpel1.ogg'
	success_sound = 'sound/foley/sewflesh.ogg'

/datum/surgery_step/excise_rot/validate_bodypart(mob/user, mob/living/carbon/target, obj/item/bodypart/bodypart, target_zone)
	. = ..()
	if(!.)
		return
	return bodypart.has_rotten_flesh()

/datum/surgery_step/excise_rot/preop(mob/user, mob/living/target, target_zone, obj/item/tool, datum/intent/intent)
	display_results(user, target, span_notice("I begin to cut the rotten flesh from [target]'s [parse_zone(target_zone)]..."),
		span_notice("[user] begins to cut the rotten flesh from [target]'s [parse_zone(target_zone)]."),
		span_notice("[user] begins to cut at [target]'s [parse_zone(target_zone)]."))
	return TRUE

/datum/surgery_step/excise_rot/success(mob/user, mob/living/target, target_zone, obj/item/tool, datum/intent/intent)
	var/mob/living/carbon/carbon_target = target
	var/obj/item/bodypart/part = carbon_target.get_bodypart(check_zone(target_zone))
	if(!part?.strip_rotten_flesh())
		return FALSE
	display_results(user, target, span_notice("I cut the rotten flesh away from [target]'s [part.name], down to the bone."),
		span_notice("[user] cuts the rotten flesh away from [target]'s [part.name], down to the bone."),
		span_notice("[user] cuts away at [target]'s [part.name]."))
	if(target.stat != DEAD && !HAS_TRAIT(target, TRAIT_NOPAIN) && !target.has_status_effect(/datum/status_effect/buff/ozium))
		target.emote("scream")
	return TRUE

/obj/item/bodypart/proc/miracle_regrow_flesh()
	if(!skeletonized || !owner || !is_organic_limb() || (owner.mob_biotypes & MOB_UNDEAD))
		return FALSE
	var/datum/wound/flesh_graft/graft = has_wound(/datum/wound/flesh_graft)
	if(graft)
		qdel(graft)
	cure_rot()
	update_limb()
	update_disabled()
	owner.update_body()
	owner.visible_message(span_green("Fresh flesh knits itself over the bare bone of [owner]'s [name]!"))
	return TRUE

/obj/item/bodypart/proc/miracle_restore_limb()
	. = miracle_regrow_flesh()
	if(!owner)
		return
	if(!skeletonized && (rotted || has_wound(/datum/wound/infection)) && !(owner.mob_biotypes & MOB_UNDEAD))
		cure_rot()
		update_limb()
		update_disabled()
		owner.update_body()
		owner.visible_message(span_green("The rot in [owner]'s [name] withers away!"))
		. = TRUE
	for(var/obj/item/organ/organ as anything in owner.internal_organs)
		if(check_zone(organ.zone) != body_zone || !organ.damage)
			continue
		organ.setOrganDamage(0)
		. = TRUE
