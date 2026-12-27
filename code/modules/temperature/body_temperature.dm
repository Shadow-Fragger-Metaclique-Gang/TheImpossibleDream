/mob/living
	var/cold_slowdown = 0
	var/datum/harm_source/chilled_by

/mob/living/carbon/human
	var/last_temperature_tick = 0

/mob/living/proc/feels_temperature()
	return !(mob_biotypes & MOB_UNDEAD) && !HAS_TRAIT(src, TRAIT_DEADITE) && !ARTIFICIAL_BODY(src)

/mob/living/proc/handle_temperature()
	if(bodytemperature == BODYTEMP_NORMAL && !cold_slowdown)
		return
	drift_temperature(BODYTEMP_NORMAL, BODYTEMP_RECOVERY)

/mob/living/carbon/human/handle_temperature()
	var/turf/spot = get_turf(src)
	if(!spot || !feels_temperature())
		return ..()
	var/area/surroundings = spot.loc
	var/air = surroundings.get_air_temperature()
	var/radiant = on_fire ? BURNING_TILE_HEAT : spot.get_radiant_heat()
	var/swimming = is_in_cold_water(spot)
	var/rained_on = !swimming && is_rained_on(spot)
	var/drying = (swimming || rained_on) ? 0 : max(0.1, air * DRYING_PER_DEGREE) + radiant * DRYING_PER_RADIANT_DEGREE
	var/insulation = get_worn_warmth(drying)
	skin_wetness = max(0, skin_wetness - drying * 4)
	if(rained_on && (!client || SSParticleWeather.runningWeather.target_trait == PARTICLEWEATHER_SNOW))
		wet_gear(FULL_BODY, SSParticleWeather.runningWeather.soaking)

	var/slope = BODYTEMP_PER_DEGREE
	var/drift = BODYTEMP_DRIFT
	var/lowest = BODYTEMP_NATURAL_MIN
	var/highest = (on_fire || IS_SCORCHING(spot)) ? BODYTEMP_HIGHEST : BODYTEMP_NATURAL_MAX
	var/felt
	if(swimming)
		var/outside = spot.water_meets_winter()
		felt = (outside ? SSclimate.water : CAVE_TEMPERATURE) + insulation * WATER_WARMTH_KEPT
		drift = BODYTEMP_DRIFT_WATER
		if(outside && SSseason.waters_should_freeze())
			slope = BODYTEMP_PER_DEGREE_WATER
			lowest = BODYTEMP_LOWEST
	else
		felt = air + radiant + insulation - skin_wetness * WET_SKIN_COOLING

	var/target = BODYTEMP_NORMAL
	if(felt < COMFORT_COLD)
		if(lowest < BODYTEMP_NATURAL_MIN || !HAS_TRAIT(src, TRAIT_RESISTCOLD))
			target = max(lowest, target - (COMFORT_COLD - felt) * slope)
	else if(felt > COMFORT_HOT && !HAS_TRAIT(src, TRAIT_RESISTHEAT))
		target = min(highest, target + (felt - COMFORT_HOT) * slope)
	var/elapsed = client ? TEMPERATURE_TICK : world.time - last_temperature_tick
	last_temperature_tick = world.time
	if(elapsed > TEMPERATURE_TICK * 2 && target >= BODYTEMP_NATURAL_MIN)
		drift = 1 - (1 - drift) ** (elapsed / TEMPERATURE_TICK)
	drift_temperature(target, drift)
	if(QDELETED(src) || stat == DEAD)
		return
	if(bodytemperature > BODYTEMP_SWEATING)
		sweat(bodytemperature - BODYTEMP_SWEATING)
	if(client)
		feel_temperature()

/mob/living/carbon/human/proc/is_in_cold_water(turf/spot)
	if(is_floor_hazard_immune() || istype(spot, /turf/open/water/bath) || PLATFORM_OVER_LIQUID(spot))
		return FALSE
	var/tier = spot.water_tier()
	if(!tier || (tier < 2 && !lying))
		return FALSE
	if(!HAS_TRAIT(src, TRAIT_WATERBREATHING) && !HAS_TRAIT(src, TRAIT_ABYSSOR_SWIM))
		return TRUE
	return spot.water_meets_winter() && SSseason.waters_should_freeze()

/mob/living/carbon/human/proc/is_rained_on(turf/spot)
	var/datum/particle_weather/weather = SSParticleWeather.runningWeather
	if(!weather?.running || !weather.soaking || HAS_TRAIT(src, TRAIT_WEATHER_PROTECTED))
		return FALSE
	return spot.outdoor_effect && !spot.outdoor_effect.weatherproof

/mob/living/proc/drift_temperature(target, rate)
	var/gap = target - bodytemperature
	if(abs(target - BODYTEMP_NORMAL) < abs(bodytemperature - BODYTEMP_NORMAL))
		rate = max(rate, BODYTEMP_RECOVERY)
	bodytemperature = abs(gap) < 0.02 ? target : bodytemperature + gap * rate
	update_temperature_effects()
	if(bodytemperature < BODYTEMP_FREEZING && feels_temperature())
		freeze_flesh(BODYTEMP_FREEZING - bodytemperature)

/mob/living/proc/update_temperature_effects()
	var/slow = 0
	if(bodytemperature < BODYTEMP_COLD && !HAS_TRAIT(src, TRAIT_IGNORESLOWDOWN))
		slow = min(round((BODYTEMP_COLD - bodytemperature) * COLD_SLOWDOWN_PER_DEGREE, 0.25), COLD_SLOWDOWN_MAX)
	if(slow != cold_slowdown)
		if(!slow || !add_movespeed_modifier(MOVESPEED_ID_COLD, override = TRUE, multiplicative_slowdown = slow, blacklisted_movetypes = FLOATING|FLYING))
			remove_movespeed_modifier(MOVESPEED_ID_COLD)
			slow = 0
		cold_slowdown = slow
	if(bodytemperature < BODYTEMP_FREEZING)
		if(!has_status_effect(/datum/status_effect/debuff/freezing))
			apply_status_effect(/datum/status_effect/debuff/freezing)
	else if(bodytemperature > BODYTEMP_NATURAL_MIN - 0.1)
		chilled_by = null
		if(has_status_effect(/datum/status_effect/debuff/freezing))
			remove_status_effect(/datum/status_effect/debuff/freezing)

/mob/living/proc/freeze_flesh(depth)
	var/blamed = !live_harm_source() && (resume_harm(chilled_by, "cold") || face_hazard("cold"))
	take_cold_damage(depth * COLD_DAMAGE_PER_DEGREE)
	if(blamed && !QDELETED(src))
		pause_harm()

/mob/living/proc/take_cold_damage(amount)
	adjustFireLoss(amount)

/mob/living/carbon/take_cold_damage(amount)
	var/obj/item/bodypart/limb = get_bodypart(pick(BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_L_LEG, BODY_ZONE_R_LEG)) || get_bodypart(BODY_ZONE_CHEST)
	if(!limb)
		return
	apply_damage(amount, BURN, limb.body_zone)
	if(QDELETED(src) || QDELETED(limb) || limb.owner != src)
		return
	if(bodytemperature < BODYTEMP_FROSTBITE && prob(FROSTBITE_CHANCE) && !limb.has_wound(/datum/wound/burn/frostbite))
		limb.add_wound(/datum/wound/burn/frostbite)

/mob/living/proc/chill(stacks = 1)
	if(stat == DEAD || QDELETED(src))
		return
	chilled_by = live_harm_source() || chilled_by
	bodytemperature = max(BODYTEMP_LOWEST, bodytemperature - stacks * CHILL_PER_STACK * get_insulation())
	update_temperature_effects()

/mob/living/proc/thaw(stacks = 1)
	if(bodytemperature >= BODYTEMP_NORMAL)
		return
	bodytemperature = min(BODYTEMP_NORMAL, bodytemperature + stacks * CHILL_PER_STACK)
	update_temperature_effects()

/mob/living/carbon/human/proc/sweat(excess)
	if(hydration <= 0)
		return
	adjust_hydration(-excess * SWEAT_THIRST)
	var/amount = excess * SWEAT_SOAK
	skin_wetness = min(100, skin_wetness + amount * 4)
	wear_shirt?.soak(amount)
	wear_pants?.soak(amount)
	wear_armor?.soak(amount)

/mob/living/carbon/human/proc/feel_temperature()
	if(bodytemperature < BODYTEMP_COLD)
		if(has_status_effect(/datum/status_effect/debuff/freezing))
			clear_alert("temperature")
		else
			throw_alert("temperature", /atom/movable/screen/alert/cold)
		if(bodytemperature < BODYTEMP_CHILLED)
			add_stress(/datum/stressevent/freezing_cold)
		else if(bodytemperature < BODYTEMP_SHIVERING)
			add_stress(/datum/stressevent/cold)
		if(bodytemperature < BODYTEMP_SHIVERING && stat == CONSCIOUS && prob(3))
			emote("shiver")
	else if(bodytemperature > BODYTEMP_SWEATING)
		if(bodytemperature > BODYTEMP_SWELTERING)
			throw_alert("temperature", /atom/movable/screen/alert/hot/sweltering)
			add_stress(/datum/stressevent/sweltering)
		else
			throw_alert("temperature", /atom/movable/screen/alert/hot)
			add_stress(/datum/stressevent/sweaty)
	else
		clear_alert("temperature")

/datum/stressevent/cold
	timer = 20 SECONDS
	stressadd = 1
	desc = span_red("I am cold.")

/datum/stressevent/freezing_cold
	timer = 20 SECONDS
	stressadd = 3
	desc = span_boldred("I am freezing!")

/datum/stressevent/sweaty
	timer = 20 SECONDS
	stressadd = 1
	desc = span_red("I am sweating through my clothes.")

/datum/stressevent/sweltering
	timer = 20 SECONDS
	stressadd = 3
	desc = span_boldred("The heat is unbearable!")

/datum/status_effect/debuff/freezing
	id = "freezing"
	duration = -1
	alert_type = /atom/movable/screen/alert/status_effect/debuff/freezing
	effectedstats = list(STATKEY_SPD = -2)

/atom/movable/screen/alert/status_effect/debuff/freezing
	name = "Freezing"
	desc = "The cold has reached my bones. I need warmth, now."
	icon_state = "chilled"

/datum/status_effect/debuff/freezing/on_apply()
	. = ..()
	owner.add_atom_colour("#88BFFF", TEMPORARY_COLOUR_PRIORITY)
	owner.update_vision_cone()

/datum/status_effect/debuff/freezing/on_remove()
	owner.remove_atom_colour(TEMPORARY_COLOUR_PRIORITY, "#88BFFF")
	owner.update_vision_cone()
	. = ..()

/datum/status_effect/debuff/freezing/nextmove_modifier()
	return 1.2
