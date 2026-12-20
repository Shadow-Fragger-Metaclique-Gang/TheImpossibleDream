/obj/item/splint
	name = "splint"
	desc = "A straight stick with ties, to hold a broken arm or leg still."
	icon = 'icons/roguetown/items/surgery.dmi'
	icon_state = "splint"
	w_class = WEIGHT_CLASS_SMALL
	resistance_flags = FLAMMABLE
	force = 0
	throwforce = 0

/obj/item/splint/attack(mob/living/carbon/human/patient, mob/living/user)
	if(!ishuman(patient))
		return
	var/obj/item/bodypart/limb = patient.get_bodypart(check_zone(user.zone_selected))
	if(!limb?.can_splint())
		to_chat(user, span_warning("I can only splint an arm or a leg."))
		return
	if(limb.splint)
		to_chat(user, span_warning("It is already splinted."))
		return
	playsound(patient, 'sound/foley/bandage.ogg', 100, FALSE)
	if(!do_after(user, 5 SECONDS, target = patient))
		return
	if(QDELETED(limb) || limb.owner != patient || limb.splint)
		return
	user.dropItemToGround(src)
	limb.apply_splint(src)
	playsound(patient, 'sound/foley/bandage.ogg', 100, FALSE)
	user.visible_message(span_notice("[user] splints [patient == user ? user.p_their() : "[patient]'s"] [limb.name]."), span_notice("I splint [patient == user ? "my" : "[patient]'s"] [limb.name]."))

/obj/item/bodypart
	var/obj/item/splint/splint

/obj/item/bodypart/proc/can_splint()
	var/static/list/splint_zones = list(BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_L_LEG, BODY_ZONE_R_LEG)
	return body_zone in splint_zones

/obj/item/bodypart/proc/apply_splint(obj/item/splint/new_splint)
	splint = new_splint
	new_splint.forceMove(src)
	update_splint()

/obj/item/bodypart/proc/remove_splint()
	if(!splint)
		return
	. = splint
	var/drop_location = owner?.drop_location() || drop_location()
	if(drop_location)
		splint.forceMove(drop_location)
	else
		qdel(splint)
	splint = null
	update_splint()

/obj/item/bodypart/proc/update_splint()
	for(var/datum/wound/fracture/bone in wounds)
		if(splint)
			bone.stop_hampering(src)
		else
			bone.hamper_limb(src)
		bone.update_mending()
	if(!owner)
		return
	update_disabled()
	owner.hud_used?.zone_select?.update_limb(body_zone)

/obj/item/bodypart/proc/get_loose_bone()
	if(!can_splint())
		return
	for(var/datum/wound/fracture/bone in wounds)
		if(bone.can_set)
			return bone
	for(var/datum/wound/dislocation/joint in wounds)
		if(joint.can_relocate)
			return joint

/obj/item/bodypart/proc/force_bone_into_place(datum/wound/loose)
	var/datum/wound/fracture/bone = loose
	var/datum/wound/dislocation/joint = loose
	if(istype(bone))
		if(!bone.set_bone(TRUE))
			return
		playsound(owner, "wetbreak", 100, FALSE)
	else if(istype(joint))
		if(!joint.relocate_bone())
			return
		playsound(owner, "fracturedry", 100, FALSE)
	add_wound(/datum/wound/wrenched, TRUE)
	var/mob/living/carbon/patient = owner
	if(!istype(patient) || !patient.feels_pain())
		return
	patient.emote("agony", forced = TRUE)
	patient.flash_fullscreen("redflash3")
	shake_camera(patient, 2, 2)

/obj/item/grabbing/proc/set_loose_bone(mob/living/patient, mob/living/user)
	if(user.doing)
		return
	var/obj/item/bodypart/limb = limb_grabbed
	var/datum/wound/loose = limb.get_loose_bone()
	var/broken = istype(loose, /datum/wound/fracture)
	var/whose = patient == user ? user.p_their() : "[patient]'s"
	user.visible_message(span_warning("[user] starts forcing the [broken ? "bone" : "joint"] in [whose] [limb.name] back into place."), span_warning("I start forcing the [broken ? "bone" : "joint"] in [patient == user ? "my" : whose] [limb.name] back into place."))
	if(!do_after(user, broken ? 6 SECONDS : 3 SECONDS, target = patient))
		return
	if(QDELETED(src) || QDELETED(loose) || QDELETED(limb) || loose.bodypart_owner != limb)
		return
	limb.force_bone_into_place(loose)
