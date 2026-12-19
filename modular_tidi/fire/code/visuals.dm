/particles/smoke/burning/plume
	name = "plume"
	count = 4
	spawning = 0.0125
	scale = list(0.8, 0.8)

/obj/effect/hotspot
	light_outer_range = 2
	alpha = 160
	var/static/particles/smoke/burning/plume/plume = new

/obj/effect/hotspot/Initialize(mapload, starting_volume, starting_temperature, life, mob/living/culprit)
	if(lit_by_neighbor())
		light_outer_range = 0
	. = ..()
	animate(src, alpha = 255, time = 10 SECONDS)

/obj/effect/hotspot/vampiric/Initialize(mapload, starting_volume, starting_temperature, datum/clan/owner_clan)
	. = ..()
	if(. != INITIALIZE_HINT_QDEL)
		change_firelevel(firelevel)

/obj/effect/hotspot/Destroy()
	particles = null
	pass_on_light()
	return ..()

/obj/effect/hotspot/proc/pass_on_light()
	if(!light)
		return
	for(var/obj/effect/hotspot/H in range(1, src))
		if(H != src && H.firelevel > 0 && !H.light && !QDELETED(H) && H.light_color == light_color && !H.lit_by_neighbor(src))
			H.set_light(initial(H.light_outer_range))

/obj/effect/hotspot/proc/lit_by_neighbor(obj/effect/hotspot/leaving)
	for(var/obj/effect/hotspot/H in range(1, src))
		if(H != src && H != leaving && H.light && H.firelevel > 0 && !QDELETED(H) && H.light_color == light_color)
			return TRUE
	return FALSE

/obj/effect/hotspot/change_firelevel(level = 1)
	var/was_embers = firelevel < 0
	. = ..()
	if(firelevel < 0)
		if(was_embers)
			return
		particles = null
		icon_state = "1"
		color = "#b03a12"
		transform = matrix(1, 0, 0, 0, 0.45, -8)
		pass_on_light()
		set_light(0)
		alpha = 90
		animate(src, alpha = 150, time = 1.5 SECONDS, loop = -1, easing = SINE_EASING)
		animate(alpha = 90, time = 1.5 SECONDS, easing = SINE_EASING)
		return
	if(was_embers)
		color = null
		transform = null
		animate(src, alpha = 160, time = 0)
		if(!lit_by_neighbor())
			set_light(initial(light_outer_range))
	if(firelevel < 2)
		particles = null
		return
	particles = plume
	animate(src, alpha = 255, time = 0)
