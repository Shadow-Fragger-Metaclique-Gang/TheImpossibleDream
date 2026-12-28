/mob/living/regenerate_icons()
	if(notransform)
		return 1
	update_inv_hands()
	update_inv_handcuffed()
	update_inv_legcuffed()

/mob/living
	var/shown_fire_overlay
	var/shown_fire_icon
	var/shown_fire_divine

/mob/living/cut_overlays()
	shown_fire_overlay = FALSE
	return ..()

/mob/living/update_fire(fire_icon = "Generic_mob_burning")
	var/divine = FALSE
	if(on_fire || islava(loc))
		var/datum/status_effect/fire_handler/fire_stacks/fire_status = has_status_effect(/datum/status_effect/fire_handler/fire_stacks)
		var/datum/status_effect/fire_handler/fire_stacks/divine_status = has_status_effect(/datum/status_effect/fire_handler/fire_stacks/divine)
		divine = divine_status?.stacks > fire_status?.stacks
	else
		fire_icon = null
	if(overlays_standing[FIRE_LAYER] == shown_fire_overlay && fire_icon == shown_fire_icon && divine == shown_fire_divine)
		return
	remove_overlay(FIRE_LAYER)
	if(fire_icon)
		var/mutable_appearance/new_fire_overlay = mutable_appearance('icons/mob/OnFire.dmi', fire_icon, -FIRE_LAYER)
		if(divine)
			new_fire_overlay.color = list(0,0,0, 0,0,0, 0,0,0, 1,1,1)
		new_fire_overlay.appearance_flags = RESET_COLOR
		overlays_standing[FIRE_LAYER] = new_fire_overlay
	shown_fire_overlay = overlays_standing[FIRE_LAYER]
	shown_fire_icon = fire_icon
	shown_fire_divine = divine

	apply_overlay(FIRE_LAYER)

/mob/living/proc/update_turflayer(input)
	return

/mob/living/update_turflayer(input)
	return // RTCHANGE
