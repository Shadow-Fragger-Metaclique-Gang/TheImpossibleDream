/particles/smoke/burning/plume
	name = "plume"
	count = 4
	spawning = 0.0125
	scale = list(0.8, 0.8)

/obj/effect/hotspot
	light_outer_range = 2
	alpha = 160
	var/static/particles/smoke/burning/plume/plume = new

/// One light per cluster is enough, and the check has to come first because the parent creates the light source.
/obj/effect/hotspot/Initialize(mapload, starting_volume, starting_temperature, life)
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
	if(light)
		for(var/obj/effect/hotspot/H in range(1, src))
			if(!H.light && !QDELETED(H) && H.light_color == light_color && !H.lit_by_neighbor())
				H.set_light(initial(H.light_outer_range))
	return ..()

/obj/effect/hotspot/proc/lit_by_neighbor()
	for(var/obj/effect/hotspot/H in range(1, src))
		if(H != src && H.light && !QDELETED(H) && H.light_color == light_color)
			return TRUE
	return FALSE

/obj/effect/hotspot/change_firelevel(level = 1)
	. = ..()
	if(firelevel < 2)
		particles = null
		return
	particles = plume
	animate(src, alpha = 255, time = 0)
