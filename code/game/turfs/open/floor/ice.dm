
/turf/open/floor/rogue/dark_ice
	name = "black ice"
	desc = "A deep black rock glazed over with unnaturally cold ice."
	icon_state = "blackice"
	footstep = FOOTSTEP_STONE
	barefootstep = FOOTSTEP_HARD_BAREFOOT
	clawfootstep = FOOTSTEP_HARD_CLAW
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	landsound = 'sound/foley/jumpland/grassland.wav'
	//smooth = SMOOTH_MORE
	//canSmoothWith = list(/turf/open/floor/rogue, /turf/open/floor/rogue/underworld)
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR +  SMOOTH_GROUP_FLOOR_FROZEN
	smoothing_list = SMOOTH_GROUP_OPEN_FLOOR


/turf/open/floor/rogue/dark_ice/regular
	name = "ice"
	desc = "Cold, cold ice. Don't you want to look further within?"

/turf/open/floor/rogue/dark_ice/regular/turf_destruction(damage_flag)
	. = ..()
	visible_message(span_danger("[src] splinters and breaks away!"))
	playsound(src, 'sound/foley/waterenter.ogg', 100, FALSE)
	ChangeTurf(/turf/open/water/pond, flags = CHANGETURF_INHERIT_AIR)

/turf/open/floor/rogue/dark_ice/regular/Entered(atom/movable/AM)
	..()
	if(!ishuman(AM))
		return
	var/mob/living/carbon/human/H = AM
	if(HAS_TRAIT(H, TRAIT_LIGHT_STEP) || H.m_intent == MOVE_INTENT_SNEAK)
		return
	if(prob(25))
		to_chat(H, span_warning("[src] under you begins to crack!"))
		addtimer(CALLBACK(src, PROC_REF(ice_crack)), 2 SECONDS, TIMER_UNIQUE)
		return
	if(prob(40))
		var/list/possible_turfs = list()
		for(var/turf/T in range(1, H))
			if(isclosedturf(T) || T.density)
				continue
			possible_turfs += T
		step_towards(H, pick(possible_turfs))
		to_chat(H, span_warning("You slip on [src]!"))

/turf/open/floor/rogue/dark_ice/regular/proc/ice_crack()
	for(var/mob/living/target in contents)
		target.Knockdown(SHOVE_KNOCKDOWN_HUMAN)
	turf_destruction("blunt")
	return

// --- Seasonal ice ------------------------------------------------------------------------
// SSseason lays these over freezable /turf/open/water in Mid/Late Winter via freeze_over(),
// which pushes the original water type onto baseturfs - so thaw() is just a ScrapeAway() back
// to whatever subtype was actually there. Only ice with seasonal_freeze set thaws; anything a
// mapper places by hand is permanent, mirroring how SSseason ignores mapped grass variants.
//
// The depth rule, which is what the sprites encode: water_level 2 freezes solid (ice / light
// bogice), water_level 3 freezes thin (darkice / dark brownice). Darker and more saturated
// means more water underneath, means it can give way.
/turf/open/floor/rogue/frozen_water
	name = "ice"
	desc = "The shallows have frozen over, milky and clouded with trapped air."
	icon = 'icons/turf/roguefloor_new.dmi'
	icon_state = "ice"
	neighborlay = null
	layer = MID_TURF_LAYER
	footstep = FOOTSTEP_STONE
	barefootstep = FOOTSTEP_HARD_BAREFOOT
	clawfootstep = FOOTSTEP_HARD_CLAW
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	landsound = 'sound/foley/jumpland/grassland.wav'
	slowdown = 0
	//smooth = SMOOTH_TRUE
	// Deliberately one-directional: snow/snowrough/snowpatchy list frozen_water so snow draws an
	// ice edge onto itself at the border, but ice doesn't list them back, so it never draws a
	// snow edge onto itself in turn - two overlapping edge overlays there produced visible
	// artifacts. grass/grasscold stay listed since that pairing isn't the one that looked wrong.
	/*canSmoothWith = list(/turf/open/floor/rogue/frozen_water,
						/turf/open/floor/rogue/grass,
						/turf/open/floor/rogue/grasscold,)*/
//	smoothing_flags = SMOOTH_EDGE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR +  SMOOTH_GROUP_FLOOR_FROZEN
	smoothing_list = SMOOTH_GROUP_FLOOR_OPEN_SPACE + SMOOTH_GROUP_FLOOR_FROZEN + SMOOTH_GROUP_OPEN_FLOOR

	neighborlay = "ice"
	/// Set by freeze_over(). Only seasonally-frozen ice thaws again - mapped ice is permanent.
	var/seasonal_freeze = FALSE
	/// Ice over water_level 3. Cracks and drops you through.
	var/thin_ice = FALSE
	/// Clean ice is slick. Bog crust is not - it's hummocked and rimed, you crunch through it.
	var/slippery_ice = TRUE


/turf/open/floor/rogue/frozen_water/examine(mob/user)
	. = ..()
	if(thin_ice)
		. += span_warning("It creaks. There is a lot of water under this.")

/turf/open/floor/rogue/frozen_water/get_mechanics_examine(mob/user)
	. = ..()
	. += span_info("You can break this ice by using your bare hands, or a tool with Chop intent, on combat mode.")

/// Melts back to whatever water this was laid over. Returns the new turf, or null if this ice
/// wasn't seasonal (mapper-placed) and shouldn't thaw at all.
/turf/open/floor/rogue/frozen_water/proc/thaw()
	if(!seasonal_freeze)
		return null
	return open_up()

/turf/open/floor/rogue/frozen_water/proc/open_up()
	var/turf/open/transparent/openspace/water = ScrapeAway(flags = CHANGETURF_INHERIT_AIR)
	if(istype(water))
		water.lose_ice()
	return water

/turf/open/floor/rogue/frozen_water/turf_destruction(damage_flag)
	. = ..()
	// Drop through to the water on our baseturf stack. Ice mapped straight onto the ground
	// has nothing underneath to fall into, so leave it be rather than scraping to bedrock.
	if(length(baseturfs) <= 1)
		return
	visible_message(span_danger("[src] splinters and gives way!"))
	playsound(src, 'sound/foley/waterenter.ogg', 100, FALSE)
	open_up()

// Chopping or picking a hole in the ice puts the water back for the rest of the round -
// SSseason only re-freezes on a season change, so a hole you cut stays a hole. This is what
// keeps the fisher employed in winter: a fishing spot needs a real /turf/open/water
// underfoot, and the thaw-through leaves exactly the subtype that was there.
//
// (axe/chop, sword/chop, dagger/chop/cleaver, etc), not just axes.
/turf/open/floor/rogue/frozen_water/attackby(obj/item/C, mob/user, params)
	if(length(baseturfs) > 1 && (user.used_intent?.blade_class == BCLASS_CHOP || istype(user.used_intent, /datum/intent/pick)))
		playsound(src, 'sound/foley/hit_rock.ogg', 100, TRUE)
		user.visible_message(span_notice("[user] starts cutting a hole in [src]."), span_notice("I start cutting a hole in [src]."))
		if(do_after(user, 5 SECONDS, target = src))
			user.changeNext_move(CLICK_CD_MELEE)
			turf_destruction("blunt")
		return
	. = ..()

/turf/open/floor/rogue/frozen_water/attack_hand(mob/user)
	. = ..()
	if(.)
		return
	if(length(baseturfs) <= 1)
		return
	user.changeNext_move(CLICK_CD_MELEE)
	user.visible_message(span_notice("[user] starts punching through [src]."), span_notice("I start punching through [src]."))
	if(do_after(user, 10 SECONDS, target = src))
		playsound(src, 'sound/foley/hit_rock.ogg', 100, TRUE)
		turf_destruction("blunt")

/turf/open/floor/rogue/frozen_water/proc/ice_crack()
	for(var/mob/living/target in contents)
		target.Knockdown(SHOVE_KNOCKDOWN_HUMAN)
	turf_destruction("blunt")

/turf/open/floor/rogue/frozen_water/Entered(atom/movable/AM)
	. = ..()
	if(!ishuman(AM))
		return
	var/mob/living/carbon/human/H = AM
	if(H.is_floor_hazard_immune())
		return
	if(HAS_TRAIT(H, TRAIT_LIGHT_STEP) || H.m_intent == MOVE_INTENT_SNEAK)
		return
	if(thin_ice && prob(25))
		to_chat(H, span_warning("The [src] under me begins to crack!"))
		addtimer(CALLBACK(src, PROC_REF(ice_crack)), 2 SECONDS, TIMER_UNIQUE)
		return
	if(slippery_ice && prob(20))
		var/list/possible_turfs = list()
		for(var/turf/T in range(1, H))
			if(T == src || T.density)
				continue
			possible_turfs += T
		if(!length(possible_turfs))
			return
		step_towards(H, pick(possible_turfs))
		to_chat(H, span_warning("I slip on [src]!"))

/turf/open/floor/rogue/frozen_water/deep
	name = "thin ice"
	desc = "Dark blue ice over deep water. You can see straight down through it."
	icon_state = "darkice"
	neighborlay = "darkice"
	thin_ice = TRUE
	icon = 'icons/turf/roguefloor.dmi'
/turf/open/floor/rogue/frozen_water/mire
	name = "frozen mire"
	desc = "The bog has set into a rimed, hummocked crust, dead reeds still standing through it."
	icon_state = "bogice"
	neighborlay = "bogice"
	slowdown = 1
	slippery_ice = FALSE
	icon = 'icons/turf/roguefloor.dmi'
/turf/open/floor/rogue/frozen_water/mire/deep
	name = "thin mire crust"
	desc = "A dark, sodden crust over deep bog. It sags underfoot."
	icon_state = "brownice"
	neighborlay = "brownice"
	thin_ice = TRUE
	icon = 'icons/turf/roguefloor.dmi'
