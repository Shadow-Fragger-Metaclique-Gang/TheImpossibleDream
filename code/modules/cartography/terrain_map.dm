/obj/item/terrain_map
	name = "hand-drawn map"
	desc = "A sheet of parchment for charting the land."
	icon = 'icons/roguetown/items/books.dmi'
	icon_state = "hunt_map"
	w_class = WEIGHT_CLASS_TINY
	throwforce = 0
	resistance_flags = FLAMMABLE
	drop_sound = 'sound/foley/dropsound/paper_drop.ogg'
	var/datum/terrain_chart/sheet/sheet

/obj/item/terrain_map/Initialize(mapload)
	. = ..()
	sheet = new(src)

/obj/item/terrain_map/Destroy()
	QDEL_NULL(sheet)
	return ..()

/obj/item/terrain_map/get_mechanics_examine(mob/user)
	. = ..()
	. += span_info("Use the map in your hand to read it.")
	. += span_info("To copy another map, hold this one in one hand and a feather or thorn in the other, then left-click the other map.")
	if(HAS_TRAIT(user, TRAIT_CARTOGRAPHER))
		. += span_info("Left-click this map with a feather or thorn to draw the land you remember on it. Reading a map adds it to your memory. Use the Recall Map verb to see what you remember.")

/obj/item/terrain_map/dropped(mob/user, silent = FALSE)
	. = ..()
	SStgui.close_uis(sheet)

/obj/item/terrain_map/attack_self(mob/user)
	. = ..()
	if(is_blind(user))
		to_chat(user, span_warning("I can't see the map."))
		return
	memorize(user)
	sheet.ui_interact(user)

/obj/item/terrain_map/proc/memorize(mob/living/user)
	if(isliving(user) && HAS_TRAIT(user, TRAIT_CARTOGRAPHER))
		user.terrain_memory?.copy_from(sheet)

/obj/item/terrain_map/proc/is_quill(obj/item/tool)
	return istype(tool, /obj/item/natural/feather) || istype(tool, /obj/item/natural/thorn)

/obj/item/terrain_map/attackby(obj/item/tool, mob/living/user, params)
	var/obj/item/other = user.get_inactive_held_item()
	var/obj/item/terrain_map/copy = is_quill(tool) ? other : tool
	if(!is_quill(tool) && !istype(copy))
		return ..()
	if(is_blind(user))
		to_chat(user, span_warning("I can't see the map."))
		return TRUE
	if(!istype(copy) || copy == src)
		draw_memory(user)
		return TRUE
	if(!is_quill(tool) && !is_quill(other))
		to_chat(user, span_warning("I need a feather or thorn in my other hand to copy the map."))
		return TRUE
	if(copy.sheet.copy_from(sheet))
		to_chat(user, span_notice("I copy [src] onto my map."))
	else
		to_chat(user, span_notice("There is nothing new to copy from [src]."))
	return TRUE

/obj/item/terrain_map/proc/draw_memory(mob/living/user)
	if(!HAS_TRAIT(user, TRAIT_CARTOGRAPHER))
		to_chat(user, span_warning("I don't know how to draw a map of the land. I could copy another map."))
		return
	if(sheet.copy_from(user.terrain_memory))
		to_chat(user, span_notice("I draw the land I remember on [src]."))
		user.earn_stat(STATKEY_PER, GROWTH_FIND)
	else
		to_chat(user, span_notice("I remember nothing that [src] doesn't already show."))

/obj/item/terrain_map/topographic
	name = "topographic map"
	desc = "A surveyor's map of the surrounding land. Nothing underground is marked."

/obj/item/terrain_map/topographic/Initialize(mapload)
	. = ..()
	SSticker.OnRoundstart(CALLBACK(src, PROC_REF(await_terrain)))

/obj/item/terrain_map/topographic/proc/await_terrain()
	SSnav.when_loaded(CALLBACK(src, PROC_REF(draw_surface)))

/obj/item/terrain_map/topographic/proc/draw_surface()
	if(QDELETED(src) || !sheet.ready_chart())
		return
	var/turf/level = sheet.surface_turf(src)
	while(level)
		SSnav.chart_reveal(sheet.chart, level.z)
		level = get_step_multiz(level, UP)
