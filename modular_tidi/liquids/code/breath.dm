/mob/living/carbon
	var/breath_remaining = -1
	var/holding_breath = FALSE
	var/drowning_active = FALSE
	var/breath_hold_auto = FALSE
	var/foul_air_until = 0

/mob/living/carbon/proc/get_breath_max()
	return max(BREATH_FLOOR, BREATH_BASE_TIME + get_skill_level(/datum/skill/misc/swimming) * BREATH_PER_SWIM_LEVEL + (STAWIL - 10) * BREATH_PER_ENDURANCE)

/mob/living/carbon/proc/get_drown_damage()
	. = clamp(DROWN_DAMAGE_BASE - STACON, DROWN_DAMAGE_MIN, DROWN_DAMAGE_BASE)
	if(has_world_trait(/datum/world_trait/abyssor_rage))
		. += DROWN_DAMAGE_ABYSSOR_BONUS

/mob/living/carbon/proc/is_holding_breath()
	return holding_breath && breath_remaining > 0 && stat == CONSCIOUS && !IsSleeping() && !IsUnconscious()

/mob/living/carbon/proc/hold_breath(automatic = FALSE)
	if(holding_breath || stat != CONSCIOUS || IsSleeping() || IsUnconscious() || HAS_TRAIT(src, TRAIT_NOBREATH))
		return FALSE
	if(breath_remaining < 0)
		breath_remaining = get_breath_max()
	if(!breath_remaining)
		if(!automatic)
			to_chat(src, span_warning("I have no breath left to hold."))
		return FALSE
	holding_breath = TRUE
	breath_hold_auto = automatic
	if(automatic)
		to_chat(src, span_notice("I hold my breath."))
	else
		visible_message(span_notice("[src] begins to hold [p_their()] breath."), span_notice("I begin to hold my breath."))
	return TRUE

/mob/living/carbon/proc/toggle_breath()
	if(!holding_breath)
		return hold_breath()
	holding_breath = FALSE
	breath_hold_auto = FALSE
	visible_message(span_notice("[src] stops holding [p_their()] breath."), span_notice("I stop holding my breath."))
	return TRUE

/mob/living/carbon/human/toggle_breath()
	. = ..()
	update_breath_meter()

/mob/living/carbon/proc/keeps_out_fumes()
	return is_holding_breath()

/mob/living/carbon/human/keeps_out_fumes()
	foul_air_until = world.time + FOUL_AIR_LINGER
	if(mind && hold_breath(TRUE))
		update_breath_meter()
	return ..()

/mob/living/carbon/proc/drown_tick(in_smoke = FALSE)
	face_hazard(in_smoke ? "smoke" : "drowning")
	if(in_smoke)
		adjustChokeOxyLoss(clamp(DROWN_DAMAGE_BASE - STACON, DROWN_DAMAGE_MIN, DROWN_DAMAGE_BASE) * SMOKE_CHOKE_MULT)
		pause_harm()
		INVOKE_ASYNC(src, PROC_REF(emote), "choke")
		return
	adjustChokeOxyLoss(get_drown_damage())
	pause_harm()
	if(stat == DEAD && client)
		record_round_statistic(STATS_PEOPLE_DROWNED)
	INVOKE_ASYNC(src, PROC_REF(emote), "drown")

/mob/living/carbon/human/handle_roguebreath()
	. = ..()
	handle_breath()

/mob/living/carbon/human/proc/handle_breath()
	var/max_breath = get_breath_max()
	var/smoke = smoke_exposure()
	var/airless = smoke >= SMOKE_BAND_THICK
	if(airless)
		keeps_out_fumes()
	if(smoke)
		breathe_smoke(smoke)
	var/fouled = world.time < foul_air_until
	if(HAS_TRAIT(src, TRAIT_NOBREATH) || (!fouled && HAS_TRAIT(src, TRAIT_WATERBREATHING)))
		breath_remaining = max_breath
		drowning_active = FALSE
		hud_used?.shutdown_breath_meter()
		return
	if(breath_remaining < 0)
		breath_remaining = max_breath
	var/underwater = submersion_level == SUBMERSION_FULL
	var/awake = stat == CONSCIOUS && !IsSleeping() && !IsUnconscious()
	if(holding_breath && !awake)
		holding_breath = FALSE
		breath_hold_auto = FALSE
	else if(underwater)
		hold_breath(TRUE)
	else if(!fouled && holding_breath && breath_hold_auto)
		holding_breath = FALSE
		breath_hold_auto = FALSE
	if(holding_breath)
		var/had = breath_remaining
		breath_remaining = max(0, breath_remaining - BREATH_DRAIN_PER_TICK)
		if(had > 0 && breath_remaining <= 0)
			holding_breath = FALSE
			if(!underwater)
				INVOKE_ASYNC(src, PROC_REF(emote), "gasp")
				to_chat(src, span_userdanger("I can't hold my breath any longer!"))
	else if(airless)
		breath_remaining = max(0, breath_remaining - BREATH_DRAIN_PER_TICK * SMOKE_GASPING_DRAIN)
	if(underwater ? !is_holding_breath() : (airless && breath_remaining <= 0))
		if(!drowning_active)
			drowning_active = TRUE
			INVOKE_ASYNC(src, PROC_REF(emote), "gasp")
			if(airless)
				to_chat(src, span_userdanger("There is no air in this smoke, I'm choking!"))
			else
				playsound(src, 'sound/foley/waterenter.ogg', 100, TRUE)
				to_chat(src, span_userdanger("Water floods my lungs!"))
		drown_tick(airless)
	else
		drowning_active = FALSE
	if(!holding_breath && !underwater && !fouled)
		breath_remaining = min(max_breath, breath_remaining + BREATH_REGEN_PER_TICK)
	update_breath_meter(max_breath)

/mob/living/carbon/human/proc/update_breath_meter(max_breath = get_breath_max())
	if(!hud_used)
		return
	if(submersion_level == SUBMERSION_NONE && !holding_breath && breath_remaining >= max_breath)
		hud_used.shutdown_breath_meter()
		return
	hud_used.initialize_breath_meter()
	var/atom/movable/screen/bloodpool/breath/meter = hud_used.breath_meter
	meter.set_value(breath_remaining / max_breath, 5)
	var/target_state = drowning_active ? BREATH_METER_DROWNING : (holding_breath ? BREATH_METER_HOLDING : BREATH_METER_IDLE)
	if(meter.color_state == target_state)
		return
	meter.color_state = target_state
	switch(target_state)
		if(BREATH_METER_DROWNING)
			meter.set_fill_color("#E04A3C")
		if(BREATH_METER_HOLDING)
			meter.set_fill_color("#3CC7E0")
		if(BREATH_METER_IDLE)
			meter.set_fill_color("#2A7A8C")

/client
	var/underwater_loop = FALSE

/mob/living/proc/refresh_ambient_loop()
	if(stat != DEAD && !IsSleeping())
		SSdroning.play_loop(get_area(src), client)

/mob/living/Login()
	. = ..()
	if(client && client.underwater_loop != (submersion_level == SUBMERSION_FULL))
		refresh_ambient_loop()

/mob/living/proc/cure_holdbreath()
	if(!iscarbon(src))
		return
	var/mob/living/carbon/C = src
	C.holding_breath = FALSE
	C.breath_remaining = C.get_breath_max()

/datum/hud
	var/atom/movable/screen/bloodpool/breath/breath_meter

/datum/hud/Destroy()
	QDEL_NULL(breath_meter)
	return ..()

/datum/hud/proc/initialize_breath_meter()
	if(breath_meter)
		return
	breath_meter = new /atom/movable/screen/bloodpool/breath(null, src)
	breath_meter.hud = src
	if(bloodpool)
		infodisplay -= bloodpool
	infodisplay += breath_meter
	show_hud(hud_version)

/datum/hud/proc/shutdown_breath_meter()
	if(!breath_meter)
		return
	infodisplay -= breath_meter
	QDEL_NULL(breath_meter)
	if(bloodpool)
		infodisplay += bloodpool
	show_hud(hud_version)

/atom/movable/screen/bloodpool/breath
	name = "Breath"
	desc = "Click to hold your breath, or click again to release it."
	var/color_state = BREATH_METER_HOLDING

/atom/movable/screen/bloodpool/breath/Initialize(mapload, ...)
	. = ..()
	set_fill_color("#3CC7E0")
	overlays += image('modular_tidi/liquids/icons/breath.dmi', "breath_marker")

/atom/movable/screen/bloodpool/breath/Click(location, control, params)
	if(params2list(params)["shift"])
		return ..()
	var/mob/living/carbon/C = hud?.mymob
	if(!iscarbon(C) || C != usr || C.stat != CONSCIOUS)
		return
	C.toggle_breath()
