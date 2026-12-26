/proc/is_surface(turf/T, path)
	return isturf(T) && ispath(SURFACE_OF(T), path)

/proc/is_dirt_floor(turf/T)
	return is_surface(T, /turf/open/floor/rogue/dirt)

/proc/is_grass_floor(turf/T)
	return is_surface(T, /turf/open/floor/rogue/grass)

/proc/is_snow_floor(turf/T)
	return is_surface(T, /turf/open/floor/rogue/snow)

/proc/is_natural_floor(turf/T)
	return is_dirt_floor(T) || is_grass_floor(T) || is_snow_floor(T) || istype(T, /turf/open/water/swamp)

/turf/open/floor/rogue/soil
	substrate = /turf/open/floor/rogue/soil
	var/muddy = FALSE
	var/bloodiness = 20
	var/obj/structure/closet/dirthole/holie
	var/dirt_amt = 3

/turf/open/floor/rogue/soil/Destroy()
	if(holie)
		QDEL_NULL(holie)
	return ..()

/turf/open/floor/rogue/soil/set_surface(path, seasonal = FALSE)
	if(SURFACE_OF(src) == path)
		return src
	var/was_dirt = is_dirt_floor(src)
	var/now_dirt = ispath(path, /turf/open/floor/rogue/dirt)
	var/keep_mud = seasonal && muddy && now_dirt
	if(holie && !now_dirt)
		QDEL_NULL(holie)
	if(!now_dirt)
		mineshaft_floor = FALSE
	muddy = FALSE
	if(!seasonal)
		wetness = 0
		dirt_amt = initial(dirt_amt)
		bloodiness = initial(bloodiness)
		color = null
	. = ..()
	if(keep_mud)
		wear_mud()
	else if(now_dirt && !seasonal)
		update_water()
	if(now_dirt && !was_dirt)
		bury_truffles()

/turf/open/floor/rogue/soil/get_slowdown(mob/user)
	. = ..()
	if(!is_dirt_floor(src))
		return
	if((user.movement_type & FLYING) || HAS_TRAIT(user, TRAIT_LONGSTRIDER))
		. -= 2
	return max(., 0)

/turf/open/floor/rogue/soil/attack_right(mob/user)
	if(snowy || !is_dirt_floor(src))
		return ..()
	if(is_surface(src, /turf/open/floor/rogue/dirt/road))
		return
	if(isliving(user))
		var/mob/living/L = user
		if(L.stat != CONSCIOUS)
			return
		var/obj/item/I = new /obj/item/natural/dirtclod(src)
		if(L.put_in_active_hand(I))
			L.visible_message(span_warning("[L] picks up some dirt."))
			dirt_amt--
			if(dirt_amt <= 0)
				set_surface(/turf/open/floor/rogue/dirt/road)
		else
			qdel(I)
	return ..()

/turf/open/floor/rogue/soil/attackby(obj/item/I, mob/user, params)
	if(istype(I, /obj/item/natural/snowball) && is_surface(src, /turf/open/floor/rogue/snow))
		for(var/obj/effect/decal/cleanable/blood/footprints/mud/print in contents)
			qdel(print)
			to_chat(user, span_notice("You pad out any footprints in [src].."))
			qdel(I)
	return ..()

/turf/open/floor/rogue/soil/Crossed(atom/movable/O)
	..()
	if(!ishuman(O))
		return
	var/ground = SURFACE_OF(src)
	var/mob/living/carbon/human/H = O
	if(!ispath(ground, /turf/open/floor/rogue/dirt))
		return
	if(H.shoes && !HAS_TRAIT(H, TRAIT_LIGHT_STEP))
		var/obj/item/clothing/shoes/S = H.shoes
		if(!istype(S) || !S.can_be_bloody)
			return
		S.bloody_shoes[BLOOD_STATE_MUD] = min(MAX_SHOE_BLOODINESS, S.bloody_shoes[BLOOD_STATE_MUD] + min(bloodiness, BLOOD_GAIN_PER_STEP))
		S.blood_state = BLOOD_STATE_MUD
		H.update_inv_shoes()

/turf/open/floor/rogue/soil/update_water()
	if(!ispath(SURFACE_OF(src), /turf/open/floor/rogue/dirt))
		return ..()
	if(!ispath(SURFACE_OF(src), /turf/open/floor/rogue/dirt/road))
		color = wetness > 10 ? "#95776a" : null
		return TRUE
	for(var/D in GLOB.cardinals)
		if(istype(get_step(src, D), /turf/open/water))
			become_muddy()
			return TRUE
	if(wetness > 10)
		become_muddy()
	if(muddy && wetness <= 0)
		muddy = FALSE
		wear_surface(SURFACE_OF(src))
	return TRUE

/turf/open/floor/rogue/soil/proc/become_muddy()
	if(muddy)
		return
	wetness = max(wetness - 100, 0)
	bloodiness = 20
	wear_mud()

/turf/open/floor/rogue/soil/proc/wear_mud()
	muddy = TRUE
	icon_state = "mud[rand(1, 3)]"
	name = "mud"
	slowdown = 1
	footstep = FOOTSTEP_MUD
	barefootstep = FOOTSTEP_MUD
	heavyfootstep = FOOTSTEP_MUD
	track_prob = 20
