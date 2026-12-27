/atom/movable/fire_smoke
	name = "smoke"
	icon = 'icons/effects/96x96.dmi'
	icon_state = "smoke"
	plane = SMOKE_PLANE
	layer = FLY_LAYER
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	appearance_flags = TILE_BOUND|PIXEL_SCALE|RESET_COLOR
	pixel_x = -32
	pixel_y = -32
	color = "#b5afa8"
	alpha = 45
	var/drift = 6

/atom/movable/fire_smoke/medium
	dir = NORTH
	color = "#8a847d"
	alpha = 105
	drift = 8

/atom/movable/fire_smoke/thick
	dir = EAST
	color = "#4f4a46"
	alpha = 165
	drift = 10

/atom/movable/fire_smoke/Initialize(mapload)
	. = ..()
	transform = matrix().Scale(0.7)
	animate(src, pixel_w = drift, pixel_z = drift / 2, time = 4 SECONDS, easing = SINE_EASING, loop = -1)
	animate(pixel_w = 0, pixel_z = drift, time = 4 SECONDS, easing = SINE_EASING)
	animate(pixel_w = -drift, pixel_z = drift / 2, time = 4 SECONDS, easing = SINE_EASING)
	animate(pixel_w = 0, pixel_z = 0, time = 4 SECONDS, easing = SINE_EASING)

/atom/movable/screen/plane_master/smoke
	name = "smoke plane master"
	plane = SMOKE_PLANE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/atom/movable/screen/plane_master/smoke/backdrop(mob/mymob)
	filters = list()
	filters += filter(type = "wave", x = 48, y = 16, size = 3, offset = 0)
	filters += filter(type = "wave", x = -16, y = 56, size = 3, offset = 0, flags = WAVE_SIDEWAYS)
	filters += GAUSSIAN_BLUR(5)
	animate(filters[1], offset = 1, time = 12 SECONDS, loop = -1)
	animate(filters[2], offset = 1, time = 17 SECONDS, loop = -1)

/turf
	var/smoke_band = 0

/turf/proc/set_smoke_band(band)
	if(smoke_band)
		vis_contents -= SSfire.smoke_looks[smoke_band]
	smoke_band = band
	if(band)
		vis_contents += SSfire.smoke_looks[band]

/mob/living/carbon/human/proc/filters_smoke()
	if(istype(wear_mask, /obj/item/clothing/mask/rogue/facemask/steel/confessor) && !istype(wear_mask, /obj/item/clothing/mask/rogue/facemask/steel/confessor/mrsaxyman))
		return TRUE
	if(wear_mask && (wear_mask.clothing_flags & BLOCK_GAS_SMOKE_EFFECT))
		return TRUE
	var/obj/item/clothing/helmet = head
	return istype(helmet) && (helmet.clothing_flags & BLOCK_GAS_SMOKE_EFFECT)

/mob/living/carbon/human/proc/smoke_exposure()
	var/turf/T = isturf(loc) ? loc : get_turf(src)
	var/band = T?.smoke_band
	if(!band || submersion_level == SUBMERSION_FULL)
		return 0
	if(lying && stat == CONSCIOUS)
		band--
	if(band > 0 && filters_smoke())
		band--
	return band

/mob/living/carbon/human/proc/breathe_smoke(band)
	if(band >= SMOKE_BAND_MEDIUM)
		apply_status_effect(/datum/status_effect/debuff/smoke_haze)
		blur_eyes(SMOKE_BLUR * (band - 1))
	if(stat != CONSCIOUS || HAS_TRAIT(src, TRAIT_NOBREATH) || is_holding_breath())
		return
	if(prob(band == SMOKE_BAND_THIN ? 15 : 45))
		INVOKE_ASYNC(src, PROC_REF(emote), "cough")
		if(band >= SMOKE_BAND_MEDIUM)
			to_chat(src, span_warning("The smoke stings my eyes and claws at my throat!"))

/datum/status_effect/debuff/smoke_haze
	id = "smoke_haze"
	alert_type = /atom/movable/screen/alert/status_effect/debuff/smoke_haze
	effectedstats = list(STATKEY_PER = -4)
	duration = SMOKE_HAZE_DURATION

/atom/movable/screen/alert/status_effect/debuff/smoke_haze
	name = "Smoke in My Eyes"
	desc = "My eyes stream and I can hardly see. I should get low, or get out."
	icon_state = "blind"
