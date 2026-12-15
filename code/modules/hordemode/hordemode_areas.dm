/area/rogue/indoors/horde_lodge
	name = "The Last Lodge"
	icon_state = "tavern"
	ambientsounds = AMB_INGEN
	ambientnight = AMB_INGEN
	droning_sound = 'sound/silence.ogg'
	droning_sound_dusk = null
	droning_sound_night = null
	first_time_text = "THE LAST LODGE"

/area/rogue/outdoors/woods/horde_clearing
	name = "The Lodge Clearing"
	first_time_text = null

/obj/effect/landmark/horde_objective
	name = "horde objective"
	icon_state = "x4"

/obj/effect/landmark/horde_objective/Initialize(mapload)
	. = ..()
	SShorde.objectives += get_turf(src)
	return INITIALIZE_HINT_QDEL
