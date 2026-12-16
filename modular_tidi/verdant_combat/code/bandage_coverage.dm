/datum/wound
	var/bandaged_over = FALSE

/obj/item/natural/cloth
	var/rancid = FALSE
	var/rancid_progress = 0
	var/last_soak_tick = 0
	var/rancid_infection_due = 0

/obj/item/natural/cloth/wash_act()
	. = ..()
	clear_rancid()

/obj/item/natural/cloth/proc/clear_rancid()
	rancid_progress = 0
	last_soak_tick = 0
	rancid_infection_due = 0
	rancid = FALSE
	refresh_condition_name()

/obj/item/natural/cloth/proc/turn_rancid()
	rancid = TRUE
	refresh_condition_name()

/obj/item/natural/cloth/Initialize(mapload)
	. = ..()
	RegisterSignal(src, COMSIG_COMPONENT_CLEAN_ACT, PROC_REF(on_clean_act))

/obj/item/natural/cloth/proc/on_clean_act(datum/source, strength)
	SIGNAL_HANDLER
	if(strength >= CLEAN_STRENGTH_BLOOD)
		refresh_condition_name(FALSE)

/obj/item/natural/cloth/add_blood_DNA(list/dna, from_splatter = FALSE, extreme = FALSE)
	. = ..()
	refresh_condition_name()

/obj/item/natural/cloth/get_examine_name(mob/user)
	return "\a [src]"

/obj/item/natural/cloth/proc/condition_suffix(bloody)
	if(isnull(bloody))
		bloody = HAS_BLOOD_DNA(src)
	var/list/conditions = list()
	if(bloody)
		conditions += "bloody"
	if(rancid)
		conditions += "rancid"
	if(!length(conditions))
		return ""
	return " ([conditions.Join(", ")])"

/obj/item/natural/cloth/proc/refresh_condition_name(bloody)
	name = "[initial(name)][condition_suffix(bloody)]"

/obj/item/natural/cloth/get_bundle_state()
	var/list/blood = return_blood_DNA()
	if(!length(blood) && !rancid && !rancid_progress)
		return null
	var/datum/component/decal/blood/decal = GetComponent(/datum/component/decal/blood)
	return list("blood" = length(blood) ? blood.Copy() : null, "blood_color" = decal?.blood_color, "rancid" = rancid, "rancid_progress" = rancid_progress)

/obj/item/natural/cloth/apply_bundle_state(list/state)
	var/list/blood = state["blood"]
	if(length(blood))
		add_blood_DNA(blood)
		var/datum/component/decal/blood/decal = GetComponent(/datum/component/decal/blood)
		decal?.set_blood_color(state["blood_color"])
	rancid_progress = state["rancid_progress"]
	if(state["rancid"])
		turn_rancid()
	refresh_condition_name()

/obj/item/natural/bundle/cloth/update_bundle()
	. = ..()
	var/bloody = FALSE
	var/is_rancid = FALSE
	for(var/list/state as anything in unit_states)
		bloody ||= length(state["blood"])
		is_rancid ||= state["rancid"]
	var/list/conditions = list()
	if(bloody)
		conditions += "bloody"
	if(is_rancid)
		conditions += "rancid"
	name = length(conditions) ? "[initial(name)] ([conditions.Join(", ")])" : initial(name)

/obj/item/natural/bundle/cloth/examine(mob/user)
	. = ..()
	var/bloody = 0
	var/rancid_count = 0
	for(var/list/state as anything in unit_states)
		if(length(state["blood"]))
			bloody++
		if(state["rancid"])
			rancid_count++
	if(bloody)
		. += span_warning("[bloody] of the [stackname] [bloody == 1 ? "is" : "are"] bloody.")
	if(rancid_count)
		. += span_warning("[rancid_count] of the [stackname] [rancid_count == 1 ? "is" : "are"] rancid.")

/obj/item/bodypart/proc/has_open_bleed()
	for(var/datum/wound/wound as anything in wounds)
		if(wound.bleed_rate > 0 && !wound.is_hidden_bleed())
			return TRUE
	return FALSE

/obj/item/bodypart/proc/can_catch_bandage_infection()
	if(!owner || HAS_TRAIT(owner, TRAIT_NOMETABOLISM) || HAS_TRAIT(owner, TRAIT_DEADITE) || HAS_TRAIT(owner, TRAIT_ROTMAN))
		return FALSE
	return !has_wound(/datum/wound/infection)

/obj/item/bodypart/proc/resists_bandage_infection()
	return rand(1, 20) + STAT_MOD(owner.STACON) >= BANDAGE_INFECTION_DC

/obj/item/bodypart/proc/on_bandage_applied(obj/item/natural/cloth/cloth)
	if(!istype(cloth))
		return
	cloth.rancid_infection_due = 0
	cloth.last_soak_tick = 0
	if(!HAS_BLOOD_DNA(cloth) && !cloth.rancid)
		return
	if(!has_open_bleed() || !can_catch_bandage_infection())
		return
	if(!resists_bandage_infection())
		add_wound(/datum/wound/infection, silent = TRUE)

/obj/item/bodypart/proc/process_bloody_bandage()
	var/obj/item/natural/cloth/cloth = bandage
	if(!istype(cloth) || !owner || owner.stat == DEAD)
		return
	if(cloth.rancid_infection_due)
		if(world.time < cloth.rancid_infection_due)
			return
		cloth.rancid_infection_due = 0
		if(can_catch_bandage_infection())
			add_wound(/datum/wound/infection, silent = TRUE)
		return
	if(cloth.rancid)
		return
	if(!has_open_bleed())
		cloth.last_soak_tick = 0
		return
	if(cloth.last_soak_tick)
		cloth.rancid_progress += min(world.time - cloth.last_soak_tick, BANDAGE_SOAK_TICK_CAP)
	cloth.last_soak_tick = world.time
	if(cloth.rancid_progress < BANDAGE_RANCID_TIME)
		return
	cloth.turn_rancid()
	to_chat(owner, span_warning("The bandage on my [name] has gone rancid."))
	if(can_catch_bandage_infection() && !resists_bandage_infection())
		cloth.rancid_infection_due = world.time + rand(1, 6) MINUTES
