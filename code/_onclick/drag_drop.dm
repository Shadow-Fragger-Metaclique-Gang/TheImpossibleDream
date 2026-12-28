/*
	MouseDrop:

	Called on the atom you're dragging.	In a lot of circumstances we want to use the
	receiving object instead, so that's the default action.	This allows you to drag
	almost anything into a trash can.
*/
/atom/MouseDrop(atom/over, src_location, over_location, src_control, over_control, params)
	if(!usr || !over)
		return
	if(SEND_SIGNAL(src, COMSIG_MOUSEDROP_ONTO, over, usr) & COMPONENT_NO_MOUSEDROP)	//Whatever is receiving will verify themselves for adjacency.
		return
	if(!Adjacent(usr) || !over.Adjacent(usr))
		return // should stop you from dragging through windows
	var/list/L = params2list(params)
	if (L["right"])
		over.RightMouseDrop_T(src, usr)
	else if (L["middle"])
		over.MiddleMouseDrop_T(src, usr)
	else
		if(over == src)
			return usr.client.Click(src, src_location, src_control, params)
		over.MouseDrop_T(src,usr)
	if(isitem(src) && ((isturf(over) && loc == over) || ((istype(over, /obj/structure/table) || istype(over, /obj/structure/flora/roguetree/stump) || istype(over, /obj/structure/rack)) && loc == over.loc)) && (isliving(usr) || prob(10)))
		var/modifier = 1
		var/obj/item/I = src
		if(isdead(usr))
			modifier = 16
		if(!(I.item_flags & ABSTRACT))
			if(!L["icon-x"] || !L["icon-y"])
				return
			I.pixel_x = round(CLAMP(text2num(L["icon-x"]) - 16, -(world.icon_size/2), world.icon_size/2)/modifier, 1)
			I.pixel_y = round(CLAMP(text2num(L["icon-y"]) - 16, -(world.icon_size/2), world.icon_size/2)/modifier, 1)
			return
	return

// receive a mousedrop
/atom/proc/MouseDrop_T(atom/dropping, mob/user)
	SEND_SIGNAL(src, COMSIG_MOUSEDROPPED_ONTO, dropping, user, "left")

/atom/proc/RightMouseDrop_T(atom/dropping, mob/user)
	SEND_SIGNAL(src, COMSIG_MOUSEDROPPED_ONTO, dropping, user, "right")

/atom/proc/MiddleMouseDrop_T(atom/dropping, mob/user)
	SEND_SIGNAL(src, COMSIG_MOUSEDROPPED_ONTO, dropping, user, "middle")

/client
	var/list/atom/selected_target[2]
	var/obj/item/active_mousedown_item = null
	var/mouseParams = ""
	var/mouseLocation = null
	var/mouseObject = null
	var/mouseControlObject = null
	var/middragtime = 0
	var/atom/middragatom
	var/tcompare
	var/off_tcompare
	var/charging = 0
	var/datum/intent/main_charge
	var/datum/intent/off_charge
	var/held_buttons = 0
	var/aghost_toggle
	var/show_lobby_ooc = TRUE // Admin preference: see lobby OOC even when not in lobby
	var/last_cooldown_warn = 0
	var/charge_was_blocked_by_cooldown = FALSE
	var/blocked_lmb = FALSE
	var/blocked_offhand = FALSE

/atom
	var/blockscharging = FALSE

/atom/movable/screen
	blockscharging = TRUE

/proc/changed_mouse_button(list/modifiers)
	var/button = modifiers[BUTTON_CHANGED]
	if(button)
		return button
	if(modifiers["right"])
		return RIGHT_CLICK
	if(modifiers["middle"])
		return MIDDLE_CLICK
	if(modifiers["left"])
		return LEFT_CLICK

/proc/mouse_swing_bit(button)
	switch(button)
		if(LEFT_CLICK)
			return SWING_LEFT
		if(RIGHT_CLICK)
			return SWING_RIGHT
		if(MIDDLE_CLICK)
			return SWING_MIDDLE
	return 0

/client/MouseDown(object, location, control, params)
	charge_was_blocked_by_cooldown = FALSE
	var/list/modifiers = params2list(params)
	var/held_before = held_buttons
	held_buttons |= mouse_swing_bit(changed_mouse_button(modifiers))
	var/dual = mob.offhand_click_active()
	if(dual)
		isolate_mouse_button(modifiers)
	var/lmb_blocked = FALSE

	if(modifiers["left"])
		lmb_blocked = lmb_noface(object, modifiers)
		if(!lmb_blocked && (!modifiers["shift"] || mob.BehindAtom(object, mob.dir)))
			mob.face_atom(object, location, control, params)

	if(mob.incapacitated())
		return

	var/signal_result = SEND_SIGNAL(src, COMSIG_CLIENT_MOUSEDOWN, object, location, control, params)

	if(mob.stat != CONSCIOUS)
		mob.atkswinging = null
		end_charges()
		return

	// New spell system intercepted this click — skip old cursor/intent handling
	if(signal_result & COMPONENT_CLIENT_MOUSEDOWN_INTERCEPT)
		return

	if(lmb_blocked)
		return

	if(modifiers["right"])
		off_tcompare = object
	else
		tcompare = object

	if(mouse_down_icon)
		mouse_pointer_icon = mouse_down_icon

	var/delay = mob.CanMobAutoclick(object, location, params)

	var/kept = 0
	if(dual && !modifiers["middle"])
		kept = mob.atkswinging & held_before & (modifiers["right"] ? SWING_LEFT : SWING_RIGHT)

	if(charging && !kept)
		mob.stop_attack()
		return

	mob.atkswinging = kept
	mob.reset_charge_progress()

	if(!mob.fixedeye)
		mob.tempfixeye = TRUE
		mob.nodirchange = TRUE
		// for(var/atom/movable/screen/eye_intent/eyet in mob.hud_used.static_inventory)
		//	eyet.update_icon(mob)

	if(delay)
		selected_target[1] = object
		selected_target[2] = params
		while(selected_target[1])
			Click(selected_target[1], location, control, selected_target[2])
			sleep(delay)

	active_mousedown_item = mob.canMobMousedown(object, location, params)
	if(active_mousedown_item)
		active_mousedown_item.onMouseDown(object, location, params, mob)

	if(modifiers["right"])
		handle_right_click(object, location, control, params, modifiers)
	else if(modifiers["middle"])
		handle_middle_click(object, params, modifiers)
	else if(modifiers["left"])
		handle_left_click(object, location, control, params, modifiers)

/client/proc/handle_right_click(atom/object, location, control, params, list/modifiers)
	mob.face_atom(object, location, control, params)

	mob.atkswinging |= SWING_RIGHT
	if(!mob.offhand_click_active())
		mouse_pointer_icon = 'icons/effects/mousemice/human_looking.dmi'
		return
	if(!istype(mob.o_intent) || !mob.hand_ready(mob.get_inactive_hand_index()))
		charge_was_blocked_by_cooldown = TRUE
		blocked_offhand = TRUE
		mob.atkswinging &= ~SWING_RIGHT
		return
	mob.used_intent = mob.o_intent
	if(mob.o_intent.get_chargetime() && !object.blockscharging && !mob.in_throw_mode)
		start_charge(object, mob.o_intent, TRUE)
	else
		mouse_pointer_icon = 'icons/effects/mousemice/human_attack.dmi'

/client/proc/handle_middle_click(atom/object, params, list/modifiers)
	if(mob.next_move > world.time)
		charge_was_blocked_by_cooldown = TRUE
		return

	mob.atkswinging |= SWING_MIDDLE
	if(mob.mmb_intent)
		mob.used_intent = mob.mmb_intent
		if(mob.used_intent.type == INTENT_SPELL && mob.ranged_ability)
			var/obj/effect/proc_holder/spell/S = mob.ranged_ability
			if(!S.cast_check(TRUE, mob))
				return

	if(!mob.mmb_intent)
		mouse_pointer_icon = 'icons/effects/mousemice/human_looking.dmi'
	else
		if(mob.mmb_intent.get_chargetime() && !object.blockscharging)
			start_charge(object, mob.mmb_intent, FALSE)
		else
			mouse_pointer_icon = mob.mmb_intent.pointer

/client/proc/handle_left_click(atom/object, location, control, params, list/modifiers)
	if(modifiers["right"])
		return

	if(!mob.hand_ready(mob.active_hand_index))
		charge_was_blocked_by_cooldown = TRUE
		blocked_lmb = TRUE
		return

	mob.atkswinging |= SWING_LEFT
	mob.used_intent = mob.a_intent
	if(mob.used_intent.get_chargetime() && !object.blockscharging && !mob.in_throw_mode)
		start_charge(object, mob.a_intent, FALSE)
	else
		mouse_pointer_icon = 'icons/effects/mousemice/human_attack.dmi'

/client/proc/lmb_noface(atom/object, list/modifiers)
	if(!modifiers["left"])
		return FALSE
	if(blocked_lmb)
		return TRUE
	if(modifiers["right"])
		return FALSE
	if(!mob.hand_ready(mob.active_hand_index))
		charge_was_blocked_by_cooldown = TRUE
		blocked_lmb = TRUE
		return TRUE
	return FALSE

/mob
	var/datum/intent/curplaying
	var/obj/effect/spell_rune_under/spell_rune

/atom/proc/should_click_on_mouse_up(atom/original_object)
	return TRUE

/client/MouseUp(object, location, control, params)
	var/list/modifiers = params2list(params)
	held_buttons &= ~mouse_swing_bit(changed_mouse_button(modifiers))
	var/dual = mob?.offhand_click_active()
	if(dual)
		isolate_mouse_button(modifiers)
	if(modifiers["left"])
		blocked_lmb = FALSE
	if(modifiers["right"])
		blocked_offhand = FALSE

	if(SEND_SIGNAL(src, COMSIG_CLIENT_MOUSEUP, object, location, control, params) & COMPONENT_CLIENT_MOUSEUP_INTERCEPT)
		click_intercept_time = world.time

	if(mob?.channeling_spell?.currently_charging)
		charging = 0
		return

	if(dual)
		release_charge(modifiers["right"])
	else
		release_charge(FALSE)
		release_charge(TRUE)

	if(!charging)
		mouse_pointer_icon = 'icons/effects/mousemice/human.dmi'

	if(mob.curplaying && !mob.curplaying.charging)
		mob.curplaying.on_mouse_up()

	if(!mob.targetting)
		mob.tempfixeye = FALSE

	if(!mob.fixedeye && !mob.tempfixeye)
		mob.nodirchange = FALSE

	// if(mob.hud_used)
	//	for(var/atom/movable/screen/eye_intent/eyet in mob.hud_used.static_inventory)
	//		eyet.update_icon(mob) //Update eye icon

	if(!mob.atkswinging)
		return

	var/partner = 0
	if(dual)
		partner = mob.atkswinging & (modifiers["right"] ? SWING_LEFT : SWING_RIGHT)
	if(modifiers["left"] && !(mob.atkswinging & SWING_LEFT))
		mob.atkswinging = partner
		return
	if(modifiers["right"] && dual && !(mob.atkswinging & SWING_RIGHT))
		mob.atkswinging = partner
		return

	if(mob.stat != CONSCIOUS)
		mob.reset_charge_progress()
		mob.atkswinging = null
		mouse_pointer_icon = 'icons/effects/mousemice/human.dmi'
		return

	if (mouse_up_icon)
		mouse_pointer_icon = mouse_up_icon
	selected_target[1] = null

	var/atom/pressed_on = modifiers["right"] ? off_tcompare : tcompare
	if(pressed_on)
		var/atom/target_atom = object
		var/datum/intent/released_intent = mob.used_intent
		if(dual && !modifiers["middle"])
			released_intent = modifiers["right"] ? mob.o_intent : mob.a_intent
		if(istype(target_atom) && pressed_on != mob && ((mob.atkswinging & SWING_MIDDLE) || (istype(released_intent) && released_intent.tranged) || (mob.atkswinging && object != pressed_on)))
			target_atom.Click(location, control, params)
		if(modifiers["right"])
			off_tcompare = null
		else
			tcompare = null

	if(active_mousedown_item)
		active_mousedown_item.onMouseUp(object, location, params, mob)
		active_mousedown_item = null

	if(!isliving(mob))
		return

/client/proc/start_charge(atom/clicked_object, datum/intent/held, offhand)
	if(!isliving(mob))
		return
	var/mob/living/L = mob
	if(!held.can_charge(clicked_object))
		return
	held.prewarning()
	if(offhand ? off_charge : main_charge)
		return
	if(offhand)
		off_charge = held
	else
		main_charge = held
	charging = 1
	held.begin_charge()
	held.on_charge_start()
	L.update_charging_movespeed()
	show_charge('icons/effects/mousemice/swang/acharging.dmi')
	START_PROCESSING(SSmousecharge, src)

/client/proc/show_charge(cursor)
	if(main_charge && off_charge)
		if(mob.active_hand_index % 2)
			cursor = SSmousecharge.paired_cursor(main_charge.paired_gauge_step(), off_charge.paired_gauge_step())
		else
			cursor = SSmousecharge.paired_cursor(off_charge.paired_gauge_step(), main_charge.paired_gauge_step())
	if(mouse_pointer_icon != cursor)
		mouse_pointer_icon = cursor

/client/proc/release_charge(offhand)
	var/datum/intent/held = offhand ? off_charge : main_charge
	if(!held)
		return
	if(isliving(mob))
		tick_charge(mob, held, offhand)
	if((offhand ? off_charge : main_charge) != held)
		return
	drop_charge(offhand)
	if(held.chargedloop)
		held.on_mouse_up()

/client/proc/drop_charge(offhand)
	var/datum/intent/held = offhand ? off_charge : main_charge
	if(offhand)
		off_charge = null
	else
		main_charge = null
	if(held)
		held.charging = FALSE
	charging = (main_charge || off_charge) ? 1 : 0
	if(isliving(mob))
		var/mob/living/L = mob
		L.update_charging_movespeed()

/client/proc/end_charges()
	drop_charge(FALSE)
	drop_charge(TRUE)
	charging = 0
	tcompare = null
	off_tcompare = null
	mouse_pointer_icon = 'icons/effects/mousemice/human.dmi'
	STOP_PROCESSING(SSmousecharge, src)

/client/proc/cancel_charges()
	main_charge?.on_charge_cancel()
	off_charge?.on_charge_cancel()
	end_charges()
	mob?.reset_charge_progress()

/mob/proc/reset_charge_progress()
	if(istype(a_intent) && !a_intent.charging)
		a_intent.chargedprog = 0
	if(istype(o_intent) && !o_intent.charging)
		o_intent.chargedprog = 0
	if(mmb_intent && !mmb_intent.charging)
		mmb_intent.chargedprog = 0
	if(used_intent && !used_intent.charging)
		used_intent.chargedprog = 0

/client/Destroy()
	STOP_PROCESSING(SSmousecharge, src)
	if(mob?.listed_turf)
		LAZYREMOVE(mob.listed_turf.panel_listeners, src)
	clear_listedturf_appearances()
	return ..()

/client/process(seconds_per_tick)
	if(!isliving(mob))
		return PROCESS_KILL
	var/mob/living/L = mob
	if(!L?.client || !update_to_mob(L, seconds_per_tick))
		if(L.curplaying)
			L.curplaying.on_mouse_up()
		L.update_charging_movespeed()
		return PROCESS_KILL

/client/proc/handle_charge_strain(mob/living/L, datum/intent/held, instability, offhand)
	held.charge_hold_instability = instability
	show_charge(SSmousecharge.access(100 - (instability * 100)))
	if(!held.charge_strain_warned)
		held.charge_strain_warned = TRUE
		to_chat(L, span_warning("My arm begins to tremble."))
		L.emote("strain", forced = TRUE)

/client/proc/update_to_mob(mob/living/L, seconds_per_tick)
	if(!charging)
		return FALSE
	if(main_charge)
		tick_charge(L, main_charge, FALSE)
	if(off_charge)
		tick_charge(L, off_charge, TRUE)
	return TRUE

/client/proc/tick_charge(mob/living/L, datum/intent/held, offhand)
	held.charge_progress = min(max(world.time - held.charge_start_time, REALTIMEOFDAY - held.charge_start_timeofday), held.charge_goal)
	if(held.charge_progress < held.charge_goal)
		held.chargedprog = ((held.charge_progress / held.charge_goal) * 100)
		show_charge(SSmousecharge.access(held.chargedprog))
		return
	if(!held.charge_done)
		held.charge_done = TRUE
		held.charge_done_time = world.time
		held.charge_hold_instability = 0
		held.charge_strain_warned = FALSE
		if(held.warnie == "aimwarn")
			L.stop_sound_channel(CHANNEL_WEAPON_DRAW)
		var/charge_ready_sound = held.get_ready_sound()
		if(charge_ready_sound)
			L.playsound_local(L, charge_ready_sound, 70, TRUE)
		if(held.chargedloop && !held.keep_looping)
			held.on_mouse_up()
		held.chargedprog = 100
		show_charge('icons/effects/mousemice/swang/acharged.dmi')
		return
	var/held_for = world.time - held.charge_done_time
	if(held_for < held.get_hold_grace())
		return
	if(held.hold_ramp)
		handle_charge_strain(L, held, held.get_hold_instability(held_for), offhand)
	// [SURREALIS-EDIT] - VRCOMBAT
	// if(!L.stamina_add(held.get_chargedrain(held_for))) // SURREALIS-EDIT - ORIGINAL
	if(!L.stamina_add(held.get_chargedrain(held_for), skill_used = L.fatigue_skill_for(offhand ? L.get_inactive_held_item() : L.get_active_held_item())))
	// [/SURREALIS-EDIT]
		L.stop_attack()

/mob/proc/CanMobAutoclick(object, location, params)
	pass()

/mob/living/carbon/CanMobAutoclick(atom/object, location, params)
	if(!object.IsAutoclickable())
		return
	var/obj/item/h = get_active_held_item()
	if(h)
		. = h.CanItemAutoclick(object, location, params)

/mob/proc/canMobMousedown(atom/object, location, params)

/mob/living/carbon/canMobMousedown(atom/object, location, params)
	var/obj/item/H = get_active_held_item()
	if(H)
		. = H.canItemMouseDown(object, location, params)

/obj/item/proc/CanItemAutoclick(object, location, params)

/obj/item/proc/canItemMouseDown(object, location, params)
	if(canMouseDown)
		return src

/obj/item/proc/onMouseDown(object, location, params, mob)
	return

/obj/item/proc/onMouseUp(object, location, params, mob)
	return

/obj/item/gun/CanItemAutoclick(object, location, params)
	. = automatic

/atom/proc/IsAutoclickable()
	. = 1

/atom/movable/screen/IsAutoclickable()
	. = 0

/atom/movable/screen/click_catcher/IsAutoclickable()
	. = 1

/client/MouseDrag(src_object,atom/over_object,src_location,over_location,src_control,over_control,params)

	if(mob.incapacitated())
		return

	var/list/L = params2list(params)
	if (L["middle"])
		if (src_object && src_location != over_location)
			middragtime = world.time
			middragatom = src_object
		else
			middragtime = 0
			middragatom = null

	var/block_lmb_facing = lmb_noface(over_object, L)
	if(!block_lmb_facing)
		if(mob.buckled)
			mob.buckled.face_atom(over_object, over_location, over_control, params)
		else
			mob.face_atom(over_object, over_location, over_control, params)

	mouseParams = params
	mouseLocation = over_location
	mouseObject = over_object
	mouseControlObject = over_control
	if(selected_target[1] && over_object && over_object.IsAutoclickable())
		selected_target[1] = over_object
		selected_target[2] = params
	if(active_mousedown_item)
		active_mousedown_item.onMouseDrag(src_object, over_object, src_location, over_location, params, mob)
	SEND_SIGNAL(src, COMSIG_CLIENT_MOUSEDRAG, src_object, over_object, src_location, over_location, src_control, over_control, params)


/obj/item/proc/onMouseDrag(src_object, over_object, src_location, over_location, params, mob)
	return

/client/MouseDrop(src_object, over_object, src_location, over_location, src_control, over_control, params)
	if (middragatom == src_object)
		middragtime = 0
		middragatom = null
	..()
