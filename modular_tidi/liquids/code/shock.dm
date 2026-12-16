/turf/proc/conducts_shock()
	if(istype(src, /turf/open/water))
		return fluid_depth() >= SHOCK_CONDUCT_MIN_DEPTH
	var/turf/holder = src
	if(isopenspace(src) && LIQUID_DEPTH(src) < SHOCK_CONDUCT_MIN_DEPTH)
		holder = liquid_bed_below()
	if(!holder || LIQUID_DEPTH(holder) < SHOCK_CONDUCT_MIN_DEPTH)
		return FALSE
	var/list/amounts = holder.liquid_amounts()
	for(var/path in amounts)
		var/datum/liquid/fluid = GLOB.liquid_types[path]
		if((fluid?.fluid_flags & FLUID_CONDUCTIVE) && amounts[path] > 0)
			return TRUE
	return FALSE

/proc/conduct_shock(mob/living/source_mob, turf/start, shock_damage, siemens_coeff)
	if(!start || shock_damage < SHOCK_CONDUCT_MIN_POWER || !start.conducts_shock() || PLATFORM_OVER_LIQUID(start))
		return FALSE
	var/list/queue = list(start)
	var/list/power = list()
	power[start] = shock_damage
	var/shocked = FALSE
	var/i = 1
	while(i <= length(queue))
		var/turf/current = queue[i++]
		var/strength = power[current]
		var/held_up = PLATFORM_OVER_LIQUID(current)
		for(var/mob/living/target in current)
			if(held_up || target == source_mob || target.throwing)
				continue
			var/adjusted = round(min(strength * ((target.resting || target.lying) ? 1.25 : 1), shock_damage))
			if(adjusted < SHOCK_CONDUCT_MIN_POWER)
				continue
			target.electrocute_act(adjusted, source_mob, ishuman(target) ? 1 : siemens_coeff, SHOCK_CONDUCTED)
			shocked = TRUE
		var/next_strength = strength * SHOCK_TILE_CONDUCTIVITY
		if(next_strength < SHOCK_CONDUCT_MIN_POWER)
			continue
		for(var/direction in GLOB.cardinals)
			var/turf/neighbor = get_step(current, direction)
			if(!neighbor || !isnull(power[neighbor]) || !neighbor.conducts_shock())
				continue
			power[neighbor] = next_strength
			queue += neighbor
	return shocked

/mob/living/electrocute_act(shock_damage, source, siemens_coeff = 1, flags = NONE)
	. = ..()
	if(. && !(flags & (SHOCK_CONDUCTED | SHOCK_ILLUSION | SHOCK_VISUAL_ONLY)))
		conduct_shock(src, get_turf(src), ., siemens_coeff)
