/obj/effect/liquid_glow
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	invisibility = INVISIBILITY_ABSTRACT
	var/turf/holder
	var/turf/warmed
	var/datum/liquid/shown

/obj/effect/liquid_glow/proc/shine(datum/liquid/fluid)
	if(shown == fluid)
		return
	shown = fluid
	set_light(fluid.glow_range, 0, fluid.glow_power, l_color = fluid.glow_color)

/obj/effect/liquid_glow/proc/warm(turf/site)
	if(warmed == site)
		return
	warmed?.radiate(GLOB.lava_radiance, -1)
	warmed = site
	site?.radiate(GLOB.lava_radiance, 1)

/obj/effect/liquid_glow/Destroy()
	warm(null)
	if(SSliquid.glows[holder] == src)
		SSliquid.glows -= holder
	holder = null
	return ..()

/datum/controller/subsystem/liquid
	var/list/glows = list()

/datum/controller/subsystem/liquid/proc/update_glow(turf/T)
	var/obj/effect/liquid_glow/lit = glows[T]
	var/datum/liquid_cell/cell = T.liquid_cell
	if(!lit && !cell)
		return
	var/level = T.liquid_art || isopenspace(T) ? FLUID_EMPTY : get_vis_fluid_level(T)
	var/datum/liquid/fluid = level > FLUID_EMPTY ? cell_vis_liquid(cell) : null
	if(!fluid?.glow_range && !fluid?.radiates_heat)
		if(lit)
			qdel(lit)
		return
	var/turf/above = level >= FLUID_FULL ? GET_TURF_ABOVE(T) : null
	var/turf/site = above?.liquid_bed_below() == T ? above : T
	if(!lit)
		lit = new(site)
		lit.holder = T
		glows[T] = lit
	else if(lit.loc != site)
		lit.forceMove(site)
	lit.shine(fluid)
	lit.warm(fluid.radiates_heat ? site : null)
