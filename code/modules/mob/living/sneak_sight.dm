#define SNEAK_SIGHT_RANGE 7
#define SNEAK_FADE_RANGE 12
#define SNEAK_FADE_LEVELS 2

/client
	var/list/sneak_images

/client/proc/show_sneak_image(image/shown)
	if(!shown || (shown in sneak_images))
		return
	LAZYADD(sneak_images, shown)
	images += shown

/client/proc/drop_sneak_image(image/shown)
	if(!shown || !(shown in sneak_images))
		return
	LAZYREMOVE(sneak_images, shown)
	images -= shown

/mob/proc/hidden_from(mob/viewer)
	return FALSE

/mob/living
	var/list/sneak_spotters
	var/list/spotted_sneakers
	var/sneak_slate
	var/image/sneak_seen_image
	var/image/sneak_fade_image
	var/sneak_fade_timer

/mob/living/hidden_from(mob/viewer)
	return rogue_sneaking && viewer != src && !sneak_spotters?[viewer]

/mob/living/proc/new_sneak_image(shown_alpha)
	var/image/shown = image(loc = src)
	shown.render_source = sneak_slate
	shown.appearance_flags = KEEP_APART|RESET_TRANSFORM|RESET_COLOR|RESET_ALPHA|PIXEL_SCALE
	shown.layer = FLOAT_LAYER
	shown.alpha = shown_alpha
	return shown

/mob/living/proc/sneak_fade_reaches(mob/watcher, turf/here)
	var/turf/there = get_turf(watcher)
	return here && there && abs(there.z - here.z) <= SNEAK_FADE_LEVELS && abs(there.x - here.x) <= SNEAK_FADE_RANGE && abs(there.y - here.y) <= SNEAK_FADE_RANGE

/mob/living/proc/start_hiding(fade_time = 0)
	if(rogue_sneaking)
		return
	rogue_sneaking = TRUE
	deltimer(sneak_fade_timer)
	sneak_fade_timer = null
	if(!sneak_slate)
		sneak_slate = "*sneak[REF(src)]"
		render_target = sneak_slate
		sneak_seen_image = new_sneak_image(255)
		sneak_fade_image = new_sneak_image(255)
		if(client)
			update_cone()
	var/turf/here = get_turf(src)
	for(var/client/watcher in GLOB.clients)
		if(sneak_spotters?[watcher.mob])
			watcher.show_sneak_image(sneak_seen_image)
		else if(sneak_fade_reaches(watcher.mob, here))
			watcher.show_sneak_image(sneak_fade_image)
	if(fade_time <= 0)
		finish_hiding()
		return
	animate(sneak_fade_image, alpha = 0, time = fade_time)
	sneak_fade_timer = addtimer(CALLBACK(src, PROC_REF(finish_hiding)), fade_time, TIMER_STOPPABLE)

/mob/living/proc/finish_hiding()
	sneak_fade_timer = null
	if(!sneak_fade_image)
		return
	sneak_fade_image.alpha = 0
	for(var/client/watcher in GLOB.clients)
		watcher.drop_sneak_image(sneak_fade_image)

/mob/living/proc/stop_hiding(fade_time = 0)
	if(!rogue_sneaking)
		return
	rogue_sneaking = FALSE
	deltimer(sneak_fade_timer)
	sneak_fade_timer = null
	if(fade_time <= 0 || !sneak_slate)
		finish_revealing()
		return
	var/turf/here = get_turf(src)
	for(var/client/watcher in GLOB.clients)
		if(!(sneak_seen_image in watcher.sneak_images) && sneak_fade_reaches(watcher.mob, here))
			watcher.show_sneak_image(sneak_fade_image)
	animate(sneak_fade_image, alpha = 255, time = fade_time)
	sneak_fade_timer = addtimer(CALLBACK(src, PROC_REF(finish_revealing)), fade_time, TIMER_STOPPABLE)

/mob/living/proc/finish_revealing()
	sneak_fade_timer = null
	if(!sneak_slate)
		return
	render_target = initial(render_target)
	for(var/client/watcher in GLOB.clients)
		watcher.drop_sneak_image(sneak_seen_image)
		watcher.drop_sneak_image(sneak_fade_image)
	sneak_slate = null
	sneak_seen_image = null
	sneak_fade_image = null
	if(client)
		update_cone()

/mob/living/proc/add_sneak_spotter(mob/living/watcher)
	if(watcher == src || QDELETED(watcher) || sneak_spotters?[watcher])
		return
	LAZYSET(sneak_spotters, watcher, TRUE)
	LAZYSET(watcher.spotted_sneakers, src, TRUE)
	if(!sneak_slate || !watcher.client)
		return
	watcher.client.drop_sneak_image(sneak_fade_image)
	watcher.client.show_sneak_image(sneak_seen_image)

/mob/living/proc/remove_sneak_spotter(mob/living/watcher)
	LAZYREMOVE(sneak_spotters, watcher)
	LAZYREMOVE(watcher.spotted_sneakers, src)
	if(rogue_sneaking)
		watcher.client?.drop_sneak_image(sneak_seen_image)

/mob/living/proc/prune_sneak_spotters()
	var/kept = rogue_sneaking || m_intent == MOVE_INTENT_SNEAK
	for(var/mob/living/watcher in sneak_spotters)
		if(!kept || !watcher.keeps_sight_of(src))
			remove_sneak_spotter(watcher)

/mob/living/proc/keeps_sight_of(mob/living/sneaker)
	if(stat != CONSCIOUS || eyesclosed || is_blind(src))
		return FALSE
	var/turf/here = get_turf(src)
	var/turf/there = get_turf(sneaker)
	if(!here || !there || here.z != there.z || get_dist(here, there) > SNEAK_SIGHT_RANGE)
		return FALSE
	return opacity_between(here, there, SNEAK_SIGHT_RANGE, TRUE) == OCCLUSION_CLEAR

/mob/living/proc/note_sneak_watchers()
	for(var/mob/living/watcher in GLOB.player_list)
		if(watcher != src && watcher.lighting_alpha < LIGHTING_PLANE_ALPHA_VISIBLE && watcher.keeps_sight_of(src) && watcher.can_see_cone(src))
			add_sneak_spotter(watcher)

/mob/living/proc/clear_sneak_sight()
	deltimer(sneak_fade_timer)
	sneak_fade_timer = null
	rogue_sneaking = FALSE
	finish_revealing()
	for(var/mob/living/watcher in sneak_spotters)
		remove_sneak_spotter(watcher)
	for(var/mob/living/sneaker in spotted_sneakers)
		sneaker.remove_sneak_spotter(src)

#undef SNEAK_SIGHT_RANGE
#undef SNEAK_FADE_RANGE
#undef SNEAK_FADE_LEVELS
