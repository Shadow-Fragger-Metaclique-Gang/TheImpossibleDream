/proc/get_topmost_atom(atom/A)
	// Recursively traverse containment hierarchy to find the atom that sits directly on a turf
	if(!A)
		return null
	if(isturf(A.loc))
		return A
	return get_topmost_atom(A.loc)

/proc/playsound(atom/source, soundin, vol as num, vary, extrarange as num, falloff, frequency = null, channel, pressure_affected = FALSE, ignore_walls = TRUE, soundping = FALSE, animal_pref = FALSE, quiet = FALSE, pref_toggle, travel = SOUND_TRAVEL_UNRESTRICTED, floor_volume = null, erp = FALSE, use_reverb = TRUE, awake_only = FALSE)
	if(isarea(source))
		CRASH("playsound(): source is an area")
	if(travel >= SOUND_TRAVEL_LEAKING)
		floor_volume = SOUND_FLOOR_NEVER

	var/soundfile = soundin
	if(istype(soundin, /sound))
		var/sound/sound = soundin
		soundfile = sound.file
	// Voice over sound, which implies it should come from the head.
	if(isdullahan(source) && findtext("[soundfile]", @"sound/vo"))
		var/mob/living/carbon/human/human = source
		var/datum/species/dullahan/dullahan = human.dna.species
		if(dullahan.headless)
			var/obj/item/bodypart/head/dullahan/head = dullahan.my_head
			source = head

	var/turf/turf_source = get_turf(source)

	if(!turf_source)
		return

	//allocate a channel if necessary now so its the same for everyone
	channel = channel || SSsounds.random_available_channel()

	// Looping through the player list has the added bonus of working for mobs inside containers
	var/sound/S = soundin
	if(!istype(S))
		S = sound(get_sfx(soundin))
	if(isnull(extrarange))
		extrarange = 1
	var/maxdistance = SOUND_RANGE + extrarange
	var/source_z = turf_source.z
	var/list/listeners

	if(vary && !frequency)
		frequency = get_rand_frequency() // skips us having to do it per-sound later

	if(soundping)
		ping_sound(source)

	var/cross_floor = ignore_walls && floor_volume != SOUND_FLOOR_NEVER
	var/turf/above_turf = cross_floor ? GET_TURF_ABOVE(turf_source) : null
	var/turf/below_turf = cross_floor ? GET_TURF_BELOW(turf_source) : null

	if(!ignore_walls) //these sounds don't carry through walls or vertically
		listeners = get_hearers_in_view(maxdistance, turf_source, RECURSIVE_CONTENTS_CLIENT_MOBS)
	else
		listeners = get_hearers_in_range(maxdistance, turf_source, RECURSIVE_CONTENTS_CLIENT_MOBS)
		if(above_turf && SSspatial_grid.any_client_in_range(above_turf, maxdistance))
			listeners += get_hearers_in_range(maxdistance, above_turf, RECURSIVE_CONTENTS_CLIENT_MOBS)
		if(below_turf && SSspatial_grid.any_client_in_range(below_turf, maxdistance))
			listeners += get_hearers_in_range(maxdistance, below_turf, RECURSIVE_CONTENTS_CLIENT_MOBS)

	listeners += SSmobs.dead_players_by_zlevel[source_z]
	if(above_turf)
		listeners += SSmobs.dead_players_by_zlevel[above_turf.z]
	if(below_turf)
		listeners += SSmobs.dead_players_by_zlevel[below_turf.z]

	var/occlude = ignore_walls ? travel : SOUND_TRAVEL_UNRESTRICTED
	for(var/mob/M as anything in listeners)
		var/turf/turf_check = get_turf(M)
		// Check relay instead.
		if(isdullahan(M))
			var/mob/living/carbon/human = M
			var/datum/species/dullahan/dullahan = human.dna.species
			if(dullahan.headless)
				turf_check = get_turf(dullahan.my_head)
		if(!turf_check)
			continue

		if(quiet)
			if(turf_check.z != turf_source.z)
				continue
			if(get_dist(turf_check, turf_source) > 3)
				continue

		if(get_dist(turf_check, turf_source) > maxdistance)
			continue

		if(awake_only && M.IsSleeping())
			continue

		if(animal_pref)
			if(M.client?.prefs?.mute_animal_emotes)
				continue

		if(pref_toggle)	//We check for its absence, mostly because the default state of relevant prefs here is "ON" rather than off.
			if(!(M.client?.prefs?.toggles & pref_toggle))
				continue

		var/muffled = SOUND_MUFFLE_NONE
		// Manhattan: nothing fits between a source and a listener on it or orthogonally beside it.
		// A different floor is handled by the storey rule in playsound_local, and this walk is 2D
		if(occlude && turf_check.z == turf_source.z && (abs(turf_check.x - turf_source.x) + abs(turf_check.y - turf_source.y) > 1))
			muffled = occlusion_muffle_for(turf_check, turf_source, occlude, maxdistance)
			if(isnull(muffled))
				continue

		if(M.playsound_local(turf_source, soundin, vol, vary, frequency, falloff, channel, pressure_affected, S, muffled, use_reverb, travel, floor_volume, erp, emitter = source, max_distance = maxdistance))
			LAZYADD(., M)

	S.atom = null


/**
 * Plays ERP audio with explicit barrier and floor rules.
 *
 * CONTAINED stops at walls and closed openings. LEAKING permits muffled sound one tile beyond a
 * single closed opening on the direct line. Neither class crosses floors.
 *
 * Omitting extrarange uses SOUND_RANGE, unlike playsound()'s additional tile.
 */
/proc/playsound_erp(atom/source, soundin, vol, vary, extrarange = 0, frequency = null, channel = 0, travel = SOUND_TRAVEL_CONTAINED)
	return playsound(source, soundin, vol, vary, extrarange, frequency = frequency, channel = channel, travel = travel, floor_volume = SOUND_TRAVEL_FLOOR(travel), erp = TRUE)


/proc/ping_sound(atom/A)
	var/image/I = image(icon = 'icons/effects/effects.dmi', loc = A, icon_state = "emote", layer = ABOVE_MOB_LAYER)
	if(!I)
		return
	I.pixel_y = 6
	I.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	I.appearance_flags = RESET_COLOR
	flick_overlay_view(I, A, 6)

/proc/ping_sound_through_walls(turf/T)
	new /obj/effect/temp_visual/soundping(T)

/obj/effect/temp_visual/soundping
	plane = FULLSCREEN_PLANE
	layer = FLASH_LAYER
	icon = 'icons/effects/ore_visuals.dmi'
	icon_state = "zz"
	appearance_flags = 0 //to avoid having TILE_BOUND in the flags, so that the 480x480 icon states let you see it no matter where you are
	duration = 6
	pixel_x = -224
	pixel_y = -218

/mob/proc/playsound_local(atom/turf_source, soundin, vol as num, vary, frequency, falloff, channel, pressure_affected = TRUE, sound/S, muffled = SOUND_MUFFLE_NONE, use_reverb = TRUE, travel = SOUND_TRAVEL_UNRESTRICTED, floor_volume = null, erp = FALSE, volume_pref = null, atom/emitter = null, max_distance = null, storey_loss = ZSOUND_DRYLOSS_PER_Z)
	if(!client || !can_hear())
		return FALSE

	if(!S)
		S = sound(get_sfx(soundin))

	if(!build_local_sound(S, turf_source, vol, vary, frequency, falloff, channel, muffled, use_reverb, travel, floor_volume, erp, emitter, max_distance, storey_loss))
		return FALSE

	// Apply preferences after attenuation so they scale the entire volume curve
	if(client.prefs)
		S.volume *= (isnull(volume_pref) ? client.prefs.at_overall(client.prefs.mastervol) : volume_pref) * 0.01
	S.volume = min(S.volume, 100)

	if(S.volume <= 0)
		return FALSE //No sound

	SEND_SOUND(src, S)

	return S.volume

/mob/proc/build_local_sound(sound/S, atom/turf_source, vol, vary, frequency, falloff, channel, muffled = SOUND_MUFFLE_NONE, use_reverb = TRUE, travel = SOUND_TRAVEL_UNRESTRICTED, floor_volume = null, erp = FALSE, atom/emitter = null, max_distance = null, storey_loss = ZSOUND_DRYLOSS_PER_Z)
	S.wait = 0 //No queue
	S.channel = channel || SSsounds.random_available_channel()

	// A headless dullahan listens from the head. A head shut in a container is muffled
	var/obj/item/bodypart/head/dullahan/user_head
	if(isdullahan(src))
		var/mob/living/carbon/human = src
		var/datum/species/dullahan/dullahan = human.dna.species
		if(dullahan.headless)
			user_head = dullahan.my_head
			// Preserve any wall muffling already selected by playsound()
			if(istype(user_head.loc, /obj/structure/closet) || istype(user_head.loc, /obj/item/storage/))
				muffled ||= SOUND_MUFFLE_SOFT

	// Check distance to relay instead.
	var/atom/movable/tocheck = user_head ? user_head : src
	var/turf/hearing_turf = get_turf(tocheck)
	var/turf/source_turf = isturf(turf_source) ? turf_source : null
	var/positional = source_turf && hearing_turf
	var/storeys = positional ? abs(source_turf.z - hearing_turf.z) : 0
	// Enforce ERP floor containment for direct playsound_local() callers too
	if(storeys && (travel >= SOUND_TRAVEL_LEAKING || floor_volume == SOUND_FLOOR_NEVER))
		return FALSE
	var/storey_rules = !!(storeys && max_distance && max_distance < SOUND_RANGE_LONG)

	if(!falloff)
		falloff = FALLOFF_SOUNDS
	if(muffled)
		falloff /= SOUND_MUFFLE_FALLOFF_MULT
		vol *= (muffled == SOUND_MUFFLE_WALL) ? SOUND_MUFFLE_WALL_VOLUME_MULT : SOUND_MUFFLE_VOLUME_MULT

	S.volume = vol

	var/area/A = get_area(get_turf(src))
	if(A && A.soundenv && A.soundenv != SOUND_ENVIRONMENT_NONE)
		// Truthy, not just "not NONE": soundenv defaults to 0, BYOND's generic preset
		S.environment = A.soundenv
	else if(positional)
		// Unpositioned sounds have no area acoustics
		S.environment = SOUND_DEFAULT_ENVIRONMENT
	else
		S.environment = SOUND_ENVIRONMENT_NONE
	// [SURREALIS-ADD] - LIQUIDS
	if(isliving(src))
		var/mob/living/listener = src
		if(listener.submersion_level == SUBMERSION_FULL)
			S.environment = ENV_UNDERWATER
	// [/SURREALIS-ADD]

	if(vary)
		S.frequency = get_rand_frequency()
	if(frequency)
		S.frequency = frequency

	if(!positional)
		S.atom = null
		S.transform = null
		S.x = 0
		S.y = 0
		S.z = 0
		S.echo = null
		return TRUE

	var/dry_room = !use_reverb || S.environment == SOUND_ENVIRONMENT_NONE
	var/atom/placed = emitter || source_turf
	if(source_turf == hearing_turf)
		placed = src
	position_sound(S, placed, source_turf, hearing_turf, falloff, muffled, dry_room, storey_rules, storey_loss)

	var/cap
	if(muffled == SOUND_MUFFLE_ENCLOSED && !storeys)
		cap = SOUND_TRAVEL_LEAK_VOLUME
	if(storeys && !isnull(floor_volume))
		cap = isnull(cap) ? floor_volume : min(cap, floor_volume)
	if(!isnull(cap))
		var/gain = sound_engine_gain(S.falloff, source_turf.x - hearing_turf.x, source_turf.y - hearing_turf.y, storey_rules ? source_turf.z - hearing_turf.z : 0)
		S.volume = min(S.volume, cap / gain)
	return TRUE

/mob/proc/position_sound(sound/S, atom/source, turf/source_turf, turf/hearing_turf, falloff, muffled, dry_room, storey_rules = TRUE, storey_loss = ZSOUND_DRYLOSS_PER_Z)
	var/turf/eye_turf = hearing_turf
	if(client?.eye && client.eye != src)
		eye_turf = get_turf(client.eye) || hearing_turf
	place_sound(S, source, source_turf, hearing_turf, eye_turf, client?.pixel_x, client?.pixel_y, falloff, muffled, dry_room, src, storey_rules, storey_loss)

/proc/sound_engine_gain(falloff, dx, dy, dz)
	var/distance = sqrt((dx * STEREO_PANNING_STRENGTH) ** 2 + dy * dy + (dz * ZSOUND_DISTANCE_PER_Z) ** 2)
	if(distance <= falloff)
		return 1
	return falloff / distance

/proc/sound_link_atom(atom/source, turf/source_turf, turf/eye_turf, atom/listener)
	if(source && !isturf(source) && !isturf(source.loc))
		// Get topmost atom if source is nested in containers
		source = get_topmost_atom(source)
	if(source && (source == listener || (source in listener?.contents)))
		return null
	if(!source)
		source = source_turf
	else if(ismovable(source) && source.invisibility)
		var/mob/seeing = listener
		if(!istype(seeing) || source.invisibility > seeing.see_invisible)
			source = source_turf
	if(source_turf.z != eye_turf.z)
		return locate(source_turf.x, source_turf.y, eye_turf.z)
	return source

/proc/place_sound(sound/S, atom/source, turf/source_turf, turf/hearing_turf, turf/eye_turf, pixel_x, pixel_y, falloff, muffled, dry_room, atom/listener, storey_rules = TRUE, storey_loss = ZSOUND_DRYLOSS_PER_Z)
	S.falloff = falloff
	S.x = 0
	S.y = 0
	S.z = 0

	var/dz = storey_rules ? source_turf.z - hearing_turf.z : 0
	S.echo = sound_echo_for(abs(dz), muffled, dry_room, storey_loss)

	var/atom/sound_atom = sound_link_atom(source, source_turf, eye_turf, listener)
	if(!sound_atom)
		S.atom = null
		S.transform = null
		return

	var/distance = max(abs(source_turf.x - eye_turf.x), abs(source_turf.y - eye_turf.y))

	// Spatial offsets for the sound source
	// This is only necessary for sounds that play from
	// outside the viewport, since sound.atom won't properly
	// track their position relative to the client.

	// Note: world.view + 2 is not a magic number here - BYOND tracks atoms
	// up to 2 turfs outside the viewport. Offsetting manually like this
	// is unlikely to be necessary for most sounds, but sounds with a massive range
	// require it or they will always be played with infinite falloff (volume = 0)

	if(distance > SOUND_TRACKED_RANGE)
		S.atom = null
		S.transform = null
		S.x = (source_turf.x - hearing_turf.x) * STEREO_PANNING_STRENGTH
		S.y = source_turf.y - hearing_turf.y
		S.z = dz * ZSOUND_DISTANCE_PER_Z
		return

	// Use sound.atom for positional audio and let the engine handle volume falloff
	S.atom = sound_atom

	// OFFSET COMPENSATION using projection matrices
	var/ex = pixel_x ? (pixel_x / world.icon_size) : 0
	var/ey = pixel_y ? (pixel_y / world.icon_size) : 0
	if(!ex && !ey)
		S.transform = sound_transform_for(dz)
		return

	var/xx = STEREO_PANNING_STRENGTH // Reduce left-right panning strength
	var/xy = 0
	var/xz = 0
	var/yx = 0
	var/yy = 1
	var/yz = 0

	// Combine camera compensation with spatial offsets
	var/cx = xx*ex + yx*ey
	var/cy = xy*ex + yy*ey
	var/cz = xz*ex + yz*ey + dz * ZSOUND_DISTANCE_PER_Z
	S.transform = list(xx,xy,xz,  yx,yy,yz,  cx,cy,cz)

/proc/sound_transform_for(dz)
	var/static/list/transforms = list()
	var/key = dz + 6
	if(key < 1 || key > 11)
		return list(STEREO_PANNING_STRENGTH, 0, 0,  0, 1, 0,  0, 0, dz * ZSOUND_DISTANCE_PER_Z)
	if(length(transforms) < key)
		transforms.len = key
	var/list/transform = transforms[key]
	if(!transform)
		transform = list(STEREO_PANNING_STRENGTH, 0, 0,  0, 1, 0,  0, 0, dz * ZSOUND_DISTANCE_PER_Z)
		transforms[key] = transform
	return transform

/proc/sound_echo_for(storeys, muffled, dry_room, storey_loss = ZSOUND_DRYLOSS_PER_Z)
	muffled = !!muffled
	if(!storeys && !muffled && !dry_room)
		return null
	var/static/list/echo_sets = list()
	var/set_index = round(-storey_loss) + 1
	if(length(echo_sets) < set_index)
		echo_sets.len = set_index
	var/list/echoes = echo_sets[set_index]
	if(!echoes)
		echoes = list()
		echo_sets[set_index] = echoes
	storeys = min(storeys, 5)
	var/key = SOUND_ECHO_KEY(storeys, muffled, dry_room)
	if(length(echoes) < key)
		echoes.len = key
	var/list/echo_list = echoes[key]
	if(echo_list)
		return echo_list
	echo_list = new(18) // EAX has 18(!) echo channels, but only channels 1 & 2 actually work without a soundblaster.
	echo_list[ECHO_DIRECT] = max(storeys * storey_loss + (muffled ? SOUND_MUFFLE_DIRECT : 0), -10000)
	if(storeys)
		echo_list[ECHO_ROOM] = 0
	if(dry_room)
		echo_list[ECHO_ROOM] = -10000
		echo_list[ECHO_ROOMHF] = -10000
	echoes[key] = echo_list
	return echo_list

/// Plays a sound to every player in the round, unpositioned
/proc/sound_to_playing_players(soundin, volume = 100, vary = FALSE, frequency = 0, falloff = FALSE, channel = 0, pressure_affected = FALSE, sound/S)
	if(!S)
		S = sound(get_sfx(soundin))
	for(var/m in GLOB.player_list)
		if(ismob(m) && !isnewplayer(m))
			var/mob/M = m
			M.playsound_local(M, null, volume, vary, frequency, falloff, channel, pressure_affected, S)

/mob/proc/stop_sound_channel(chan)
	SHOULD_NOT_SLEEP(TRUE)
	SEND_SOUND(src, sound(null, repeat = 0, wait = 0, channel = chan))

/mob/proc/set_sound_channel_volume(channel, volume)
	var/sound/S = sound(null, FALSE, FALSE, channel, volume)
	S.status = SOUND_UPDATE
	SEND_SOUND(src, S)

/mob/proc/mute_sound_channel(chan)
	if(!client)
		return
	for(var/sound/S in client.SoundQuery())
		if(S.channel == chan)
			S.status |= SOUND_MUTE | SOUND_UPDATE
			SEND_SOUND(src, S)
			S.status &= ~SOUND_UPDATE

/mob/proc/unmute_sound_channel(chan)
	if(!client)
		return
	for(var/sound/S in client.SoundQuery())
		if(S.channel == chan)
			S.status |= SOUND_UPDATE
			S.status &= ~SOUND_MUTE
			SEND_SOUND(src, S)
			S.status &= ~SOUND_UPDATE

/// Scales a channel's slider volume by the Master preference
/datum/preferences/proc/at_overall(slider_volume)
	return slider_volume * overallvol * 0.01

/// Returns effective Point Ambience volume, optionally scaled by Master
/datum/preferences/proc/point_ambience_volume()
	return POINT_AMBIENCE_VOLUME(src)

/**
 * Scales a direct sound by the target's Master preference.
 *
 * Used for sounds without a dedicated slider. Targets without preferences retain the supplied
 * volume.
 */
/proc/overall_volume(target, volume = 100)
	var/client/listener = target
	if(ismob(target))
		var/mob/target_mob = target
		listener = target_mob.client
	if(!istype(listener) || !listener.prefs)
		return volume
	return listener.prefs.at_overall(volume)

/mob/proc/update_music_volume(chan, vol)
	if(!client)
		return
	if(client.musicfading)
		if(vol > client.musicfading)
			return
	if(vol)
		for(var/sound/S in client.SoundQuery())
			if(S.channel == chan)
				unmute_sound_channel(chan)
				S.volume = vol
				S.status |= SOUND_UPDATE
				SEND_SOUND(src, S)
				S.status &= ~SOUND_UPDATE
	else
		mute_sound_channel(chan)

/mob/proc/update_channel_volume(chan, vol)
	if(!client)
		return
	if(vol)
		for(var/sound/S in client.SoundQuery())
			if(S.channel == chan)
				unmute_sound_channel(chan)
				S.volume = vol
				S.status |= SOUND_UPDATE
				SEND_SOUND(src, S)
				S.status &= ~SOUND_UPDATE
	else
		mute_sound_channel(chan)

/**
 * Updates listed active channels using one SoundQuery(), which waits for the client.
 *
 * channel_volumes maps text channel IDs to volumes. Numeric keys would index the list instead. Zero
 * mutes a channel. Nonzero values unmute and set its volume.
 */
/mob/proc/set_channel_volumes(list/channel_volumes)
	if(!client || !length(channel_volumes))
		return
	for(var/sound/playing as anything in client.SoundQuery())
		var/volume = channel_volumes["[playing.channel]"]
		if(isnull(volume))
			continue
		if(volume)
			playing.volume = volume
			playing.status &= ~SOUND_MUTE
		else
			playing.status |= SOUND_MUTE
		playing.status |= SOUND_UPDATE
		SEND_SOUND(src, playing)

/client/proc/playtitlemusic()
	set waitfor = FALSE
	UNTIL(SSticker.login_music) //wait for SSticker init to set the login music

	if(prefs && (prefs.toggles & SOUND_LOBBY))
		SEND_SOUND(src, sound(SSticker.login_music, repeat = 1, wait = 0, volume = prefs.at_overall(prefs.lobbymusicvol), channel = CHANNEL_LOBBYMUSIC)) // MAD JAMS

/// Refreshes instrument tokens for this listener after the Instruments volume changes
/client/proc/sync_instrument_volume()
	if(!prefs || !mob)
		return

	for(var/datum/sound_token/token as anything in mob.sound_tokens)
		if(token.respect_instrument_pref)
			token.update_listener(mob, force = TRUE)

/// Refreshes playing uploads or their substitutes after the uploaded-song preference changes
/client/proc/sync_uploaded_songs()
	if(!prefs || !mob)
		return

	for(var/datum/sound_token/token as anything in mob.sound_tokens)
		if(token.uploaded)
			token.update_listener(mob, force = TRUE)

/**
 * Refreshes this listener's sound tokens and active weather loop after a Master or Sound Effects change.
 *
 * These sounds apply volume preferences when sent, so a stationary listener can otherwise keep
 * hearing the old volume until another update or replay. Instrument tokens retain their separate
 * Instruments setting under Master. The weather loop retains its current severity-adjusted volume.
 */
/client/proc/resend_effect_sounds()
	set waitfor = FALSE
	if(!prefs || !mob)
		return
	for(var/datum/sound_token/token as anything in mob.sound_tokens)
		token.update_listener(mob, force = TRUE)
	var/datum/particle_weather/weather = SSParticleWeather.runningWeather
	if(!weather)
		return
	var/datum/looping_sound/weather_loop = weather.currentSounds[mob]
	weather_loop?.set_volume(weather_loop.volume)

/client/proc/restart_positional_sounds()
	if(!mob)
		return
	SSpoint_ambience.listener_prefs_changed(src, TRUE)
	for(var/datum/sound_token/token as anything in mob.sound_tokens)
		token.restart_listener(mob)

/proc/get_rand_frequency()
	return rand(43100, 45100) //Frequency stuff only works with 45kbps oggs.

/proc/get_sfx(soundin)
	if(islist(soundin))
		soundin = pick(soundin)
	if(istext(soundin))
		switch(soundin)
			if ("rustle")
				soundin = pick('sound/foley/equip/rummaging-01.ogg','sound/foley/equip/rummaging-02.ogg','sound/foley/equip/rummaging-03.ogg')
			if ("bodyfall")
				soundin = pick('sound/foley/bodyfall (1).ogg','sound/foley/bodyfall (2).ogg','sound/foley/bodyfall (3).ogg','sound/foley/bodyfall (4).ogg')
			if ("clothwipe")
				soundin = pick('sound/foley/cloth_wipe (1).ogg','sound/foley/cloth_wipe (2).ogg','sound/foley/cloth_wipe (3).ogg')
			if ("glassbreak")
				soundin = pick('sound/combat/hits/onglass/glassbreak (1).ogg','sound/combat/hits/onglass/glassbreak (2).ogg','sound/combat/hits/onglass/glassbreak (3).ogg')
			if ("parrywood")
				soundin = pick('sound/combat/parry/wood/parrywood (1).ogg', 'sound/combat/parry/wood/parrywood (2).ogg', 'sound/combat/parry/wood/parrywood (3).ogg')
			if ("unarmparry")
				soundin = pick('sound/combat/parry/pugilism/unarmparry (1).ogg','sound/combat/parry/pugilism/unarmparry (2).ogg','sound/combat/parry/pugilism/unarmparry (3).ogg')
			if ("dagger")
				soundin = pick('sound/combat/parry/bladed/bladedsmall (1).ogg', 'sound/combat/parry/bladed/bladedsmall (2).ogg', 'sound/combat/parry/bladed/bladedsmall (3).ogg')
			if ("rapier")
				soundin = pick('sound/combat/parry/bladed/bladedthin (1).ogg', 'sound/combat/parry/bladed/bladedthin (2).ogg', 'sound/combat/parry/bladed/bladedthin (3).ogg')
			if ("sword")
				soundin = pick('sound/combat/parry/bladed/bladedmedium (1).ogg', 'sound/combat/parry/bladed/bladedmedium (2).ogg', 'sound/combat/parry/bladed/bladedmedium (3).ogg')
			if ("largeblade")
				soundin = pick('sound/combat/parry/bladed/bladedlarge (1).ogg', 'sound/combat/parry/bladed/bladedlarge (2).ogg', 'sound/combat/parry/bladed/bladedlarge (3).ogg')
			if ("unsheathe_sword")
				soundin = pick('sound/foley/equip/swordsmall1.ogg', 'sound/foley/equip/swordsmall2.ogg')
			if ("brandish_blade")
				soundin = pick('sound/foley/equip/swordlarge1.ogg', 'sound/foley/equip/swordlarge2.ogg')
			if ("burn")
				soundin = pick('sound/combat/hits/burn (1).ogg','sound/combat/hits/burn (2).ogg')
			if ("nodmg")
				soundin = pick('sound/combat/hits/nodmg (1).ogg','sound/combat/hits/nodmg (2).ogg')
			if ("plantcross")
				soundin = pick('sound/foley/plantcross1.ogg','sound/foley/plantcross2.ogg','sound/foley/plantcross3.ogg','sound/foley/plantcross4.ogg')
			if ("smashlimb")
				soundin = pick('sound/combat/hits/smashlimb (1).ogg','sound/combat/hits/smashlimb (2).ogg','sound/combat/hits/smashlimb (3).ogg')
			if("genblunt")
				soundin = pick('sound/combat/hits/blunt/genblunt (1).ogg','sound/combat/hits/blunt/genblunt (2).ogg','sound/combat/hits/blunt/genblunt (3).ogg')
			if("wetbreak")
				soundin = pick('sound/combat/fracture/fracturewet (1).ogg',
'sound/combat/fracture/fracturewet (2).ogg',
'sound/combat/fracture/fracturewet (3).ogg')
			if("fracturedry")
				soundin = pick('sound/combat/fracture/fracturedry (1).ogg',
'sound/combat/fracture/fracturedry (2).ogg',
'sound/combat/fracture/fracturedry (3).ogg')
			if("headcrush")
				soundin = pick('sound/combat/fracture/headcrush (1).ogg',
'sound/combat/fracture/headcrush (2).ogg',
'sound/combat/fracture/headcrush (3).ogg',
'sound/combat/fracture/headcrush (4).ogg')
			if("punch")
				soundin = pick('sound/combat/hits/punch/punch (1).ogg','sound/combat/hits/punch/punch (2).ogg','sound/combat/hits/punch/punch (3).ogg')
			if("punch_hard")
				soundin = pick('sound/combat/hits/punch/punch_hard (1).ogg','sound/combat/hits/punch/punch_hard (2).ogg','sound/combat/hits/punch/punch_hard (3).ogg')
			if("smallslash")
				soundin = pick('sound/combat/hits/bladed/smallslash (1).ogg', 'sound/combat/hits/bladed/smallslash (2).ogg', 'sound/combat/hits/bladed/smallslash (3).ogg')
			if("woodimpact")
				soundin = pick('sound/combat/hits/onwood/woodimpact (1).ogg','sound/combat/hits/onwood/woodimpact (2).ogg')
			if("bubbles")
				soundin = pick('sound/foley/bubb (1).ogg','sound/foley/bubb (2).ogg','sound/foley/bubb (3).ogg','sound/foley/bubb (4).ogg','sound/foley/bubb (5).ogg')
			if("parrywood")
				soundin = pick('sound/combat/parry/wood/parrywood (1).ogg','sound/combat/parry/wood/parrywood (2).ogg','sound/combat/parry/wood/parrywood (3).ogg')
			if("whiz")
				soundin = pick('sound/foley/whiz (1).ogg','sound/foley/whiz (2).ogg','sound/foley/whiz (3).ogg','sound/foley/whiz (4).ogg')
			if("genslash")
				soundin = pick('sound/combat/hits/bladed/genslash (1).ogg','sound/combat/hits/bladed/genslash (2).ogg','sound/combat/hits/bladed/genslash (3).ogg')
			if("bladewooshsmall")
				soundin = pick('sound/combat/wooshes/bladed/wooshsmall (1).ogg','sound/combat/wooshes/bladed/wooshsmall (2).ogg','sound/combat/wooshes/bladed/wooshsmall (3).ogg')
			if("bladewooshmed")
				soundin = pick(BLADEWOOSH_MED)
			if("bladewooshlarge")
				soundin = pick(BLADEWOOSH_LARGE)
			if("bladewooshhuge")
				soundin = pick(BLADEWOOSH_HUGE)
			if("bluntwooshmed")
				soundin = pick('sound/combat/wooshes/blunt/wooshmed (1).ogg','sound/combat/wooshes/blunt/wooshmed (2).ogg','sound/combat/wooshes/blunt/wooshmed (3).ogg')
			if("bluntwooshlarge")
				soundin = pick('sound/combat/wooshes/blunt/wooshlarge (1).ogg','sound/combat/wooshes/blunt/wooshlarge (2).ogg','sound/combat/wooshes/blunt/wooshlarge (3).ogg')
			if("bluntwooshhuge")
				soundin = pick(BLUNTWOOSH_HUGE)
			if("whipwoosh")
				soundin = pick(WHIPWOOSH)
			if("punchwoosh")
				soundin = pick('sound/combat/wooshes/punch/punchwoosh (1).ogg','sound/combat/wooshes/punch/punchwoosh (2).ogg','sound/combat/wooshes/punch/punchwoosh (3).ogg')
			if(SFX_CHAIN_STEP)
				soundin = pick(
							'sound/foley/footsteps/armor/chain (1).ogg',
							'sound/foley/footsteps/armor/chain (2).ogg',
							'sound/foley/footsteps/armor/chain (3).ogg',
							)
			if(SFX_PLATE_STEP)
				soundin = pick(
							'sound/foley/footsteps/armor/plate (1).ogg',
							'sound/foley/footsteps/armor/plate (2).ogg',
							'sound/foley/footsteps/armor/plate (3).ogg',
							)
			if(SFX_PLATE_COAT_STEP)
				soundin = pick(
							'sound/foley/footsteps/armor/coatplates (1).ogg',
							'sound/foley/footsteps/armor/coatplates (2).ogg',
							'sound/foley/footsteps/armor/coatplates (3).ogg',
							)
			if(SFX_JINGLE_BELLS)
				soundin = pick(
							'sound/items/jinglebell1.ogg',
							'sound/items/jinglebell2.ogg',
							'sound/items/jinglebell3.ogg',
							'sound/items/jinglebell4.ogg',
							)
			if(SFX_WOOD_ARMOR)
				soundin = pick(
							'sound/foley/footsteps/armor/woodarmor (1).ogg',
							'sound/foley/footsteps/armor/woodarmor (2).ogg',
							'sound/foley/footsteps/armor/woodarmor (3).ogg',
							)
			if(SFX_HEELS)
				soundin = pick(
							'sound/foley/footsteps/highheel1.ogg',
							'sound/foley/footsteps/highheel2.ogg',
							'sound/foley/footsteps/highheel3.ogg',
							'sound/foley/footsteps/highheel4.ogg',
							)
			if(SFX_TRICK)
				soundin = pick(
							'sound/misc/trick/trick1.ogg',
							'sound/misc/trick/trick2.ogg',
							'sound/misc/trick/trick3.ogg',
							'sound/misc/trick/trick4.ogg',
							'sound/misc/trick/trick5.ogg',
							'sound/misc/trick/trick6.ogg',
							'sound/misc/trick/trick7.ogg',
							'sound/misc/trick/trick8.ogg',
							)
	return soundin
