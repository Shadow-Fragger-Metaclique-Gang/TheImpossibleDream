/mob/living/Login()
	login_fade()
	..()
	if(client)
		for(var/mob/living/sneaker in spotted_sneakers)
			client.show_sneak_image(sneaker.sneak_seen_image)
		client.update_ooc_verb_visibility()
		if(stat == DEAD)
			add_verb(client, GLOB.ghost_verbs)
			client.init_verbs()
	//Mind updates
	sync_mind()
	mind.show_memory(src, 0)

	update_a_intents()
	preload_combat_music()
	update_damage_hud()
	update_health_hud()
//	update_tod_hud()
	update_spd()

	update_sight()
	RegisterSignal(src, GLOB.sight_trait_signals, PROC_REF(on_sight_trait_change), override = TRUE)
	watch_cartography()
//	if (client && (stat == DEAD))
//		client.ghostize()

	var/turf/T = get_turf(src)
	if (isturf(T))
		update_z(T.z)

	//Vents
//	if(ventcrawler)
//		to_chat(src, span_notice("I can ventcrawl! Use alt+click on vents to quickly travel about the station."))

	if(ranged_ability)
		ranged_ability.deactivate()

	last_logout_time = 0
	cancel_disconnected_admin_alert()

	set_ssd_indicator(FALSE)

	// [SURREALIS-ADD] - PLASMA_OPTS
	for(var/datum/status_effect/effect as anything in status_effects)
		effect.refresh_countdown()

	if(client && ishuman(src))
		var/mob/living/carbon/human/H = src
		if(H.pending_post_equipment)
			apply_character_post_equipment(H, client)
		var/list/pending = H.pending_class_setup
		if(pending)
			SSrole_class_handler.setup_class_handler(H, pending[1], pending[2])

	// [/SURREALIS-ADD]
/mob/living/proc/login_fade()
	set waitfor = FALSE
	if(!client)
		return
	var/atom/movable/screen/F = new /atom/movable/screen/fullscreen/fade()
	client.screen += F
	sleep(40)
	if(!client)
		return
	client.screen -= F
	do_time_change()
