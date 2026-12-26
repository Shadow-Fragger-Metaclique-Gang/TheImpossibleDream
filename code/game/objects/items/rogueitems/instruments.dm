/datum/looping_sound/music/instrument
	mid_length = 120000 // Unused, start_sound_loop() sets no re-fire timer and the song plays or repeats natively
	volume = 100
	extra_range = 5
	/// Uses a sound token with an allocated playback channel
	use_sound_tokens = TRUE
	/// Player-selected song repetition, applied through sound.repeat
	var/loop_song = TRUE
	/// Shared REALTIMEOFDAY anchor for band starts. Identical stamps keep members in lockstep
	var/sync_start_time
	/// Stock replacement songs for uploads, keyed by song name
	var/list/stand_in_songs
	/// Suppresses replacement songs after another band member has claimed the band's stock song.
	/// Clear after start() so later solo playback can use a replacement
	var/band_follower = FALSE

/datum/looping_sound/music/instrument/configure_token(datum/sound_token/token)
	..()
	token.on_listener_audible = null
	token.stand_in_songs = band_follower ? null : stand_in_songs
	if(sync_start_time)
		token.start_time = sync_start_time

/// One token per song and no re-fire timer. The song repeats natively when loop_song is set, or
/// ends and sits silent until stopped
/datum/looping_sound/music/instrument/start_sound_loop()
	loop_started = TRUE
	play(resolve_single_sound() || get_sound(), repeat_sound = loop_song)

/**
 * Starts instrument playback. Returns FALSE if no sound channel is available.
 *
 * For bands, callers try the leader first and assign the stock replacement song to the first member
 * that starts successfully. Set band_follower for later members, then clear it after this call so
 * subsequent solo playback can use a replacement song.
 */
/datum/looping_sound/music/instrument/start(atom/on_behalf_of, sync_anchor)
	sync_start_time = sync_anchor
	..(on_behalf_of)
	if(!sound_token_instance)
		stop()
		return FALSE
	return TRUE

/obj/item/rogue/instrument
	name = ""
	desc = ""
	icon = 'icons/roguetown/items/music.dmi'
	icon_state = ""
	slot_flags = ITEM_SLOT_HIP|ITEM_SLOT_BACK_R|ITEM_SLOT_BACK_L
	can_parry = TRUE
	force = 23
	throwforce = 7
	throw_range = 4
	var/lastfilechange = 0
	var/curvol = 100
	var/datum/looping_sound/music/instrument/soundloop
	var/list/song_list = list()
	var/note_color = "#7f7f7f"
	var/groupplaying = FALSE
	var/curfile = ""
	var/playing = FALSE
	grid_height = 64
	grid_width = 32
	// [SURREALIS-ADD] - NEW_SPECIES
	/// Instrument is in some other holder such as an organ, so it is never in the player's hands. Plays from the player instead.
	var/not_held = FALSE
	// [/SURREALIS-ADD]

/obj/item/rogue/instrument/equipped(mob/living/user, slot)
	. = ..()
	if(playing && user.get_active_held_item() != src)
		playing = FALSE
		groupplaying = FALSE
		soundloop.stop()
		user.remove_status_effect(/datum/status_effect/buff/playing_music)

/obj/item/rogue/instrument/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.4,"sx" = 0,"sy" = 2,"nx" = 1,"ny" = -4,"wx" = -1,"wy" = 2,"ex" = 7,"ey" = 1,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 0,"sturn" = 0,"wturn" = -2,"eturn" = -2,"nflip" = 8,"sflip" = 8,"wflip" = 8,"eflip" = 0)
			if("onbelt")
				return list("shrink" = 0.3,"sx" = -2,"sy" = -5,"nx" = 4,"ny" = -5,"wx" = 0,"wy" = -5,"ex" = 2,"ey" = -5,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 0,"wflip" = 0,"eflip" = 0,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0)

/obj/item/rogue/instrument/Initialize(mapload)
	soundloop = new(src, FALSE)
	// Before any upload joins song_list, so the copy holds the stock songs alone
	soundloop.stand_in_songs = song_list.Copy()
	. = ..()

/obj/item/rogue/instrument/Destroy()
	qdel(soundloop)
	. = ..()

/obj/item/rogue/instrument/dropped(mob/living/user, silent)
	..()
	groupplaying = FALSE
	playing = FALSE
	if(soundloop)
		soundloop.stop()
		user.remove_status_effect(/datum/status_effect/buff/playing_music)

/obj/item/rogue/instrument/attack_self(mob/living/user)
	var/stressevent = /datum/stressevent/music
//[SURREALIS-ADD] - Offhand music.
	var/can_play_with_occupied_offhand = FALSE
	if(ishuman(user))
		var/mob/living/carbon/human/bard = user
		can_play_with_occupied_offhand = bard.inspiration?.level >= BARD_T2
//[/SURREALIS-ADD]
	. = ..()
	if(.)
		return
	user.changeNext_move(CLICK_CD_MELEE)
	if(playing)
		playing = FALSE
		groupplaying = FALSE
		soundloop.stop()
		user.remove_status_effect(/datum/status_effect/buff/playing_music)
		// [SURREALIS-ADD] - NEW_SPECIES
		if(not_held)
			user.remove_status_effect(/datum/status_effect/buff/harpy_sing)
		// [/SURREALIS-ADD]
		return
	else
		var/playdecision = alert(user, "Would you like to start a band?", "Band Play", "Nay", "Yea")
		switch(playdecision)
			if("Nay")
				groupplaying = FALSE
			if("Yea")
				groupplaying = TRUE
			else
				return

		if(user.mind)
			switch(user.get_skill_level(/datum/skill/misc/music))
				if(1)
					note_color = "#ffffff"
					stressevent = /datum/stressevent/music/novice
				if(2)
					note_color = "#ffffff"
					stressevent = /datum/stressevent/music/apprentice
				if(3)
					note_color = "#1eff00"
					stressevent = /datum/stressevent/music/journeyman
				if(4)
					note_color = "#0070dd"
					stressevent = /datum/stressevent/music/expert
				if(5)
					note_color = "#a335ee"
					stressevent = /datum/stressevent/music/master
				if(6)
					note_color = "#ff8000"
					stressevent = /datum/stressevent/music/legendary
				else
					note_color = initial(note_color)
					stressevent = /datum/stressevent/music
		soundloop.stress2give = stressevent

		if(!groupplaying)
			var/list/options = song_list.Copy()
			if(user.mind && user.get_skill_level(/datum/skill/misc/music) >= 4)
				options["Upload New Song"] = "upload"

			var/choice = input(user, "Which song?", "Music", name) as null|anything in options
			if(!choice || !user)
				return
//[SURREALIS-EDIT] - Offhand music.
			if(playing || !(src in user.held_items) && !not_held || user.get_inactive_held_item() && !can_play_with_occupied_offhand && !not_held) // SURREALIS-EDIT - NEW_SPECIES
//[/SURREALIS-EDIT]
				return

			if(choice == "Upload New Song")
				if(lastfilechange && world.time < lastfilechange + 3 MINUTES)
					to_chat(user, span_warning("It is not ready yet, wait [max(0, ceil((lastfilechange + 3 MINUTES - world.time) / 10))] seconds."))
					user.playsound_local(user, 'sound/misc/beep.ogg', 100, FALSE)
					return
				var/newfile = music_upload(user, src)
				if(!newfile)
					return
				// [SURREALIS-EDIT] - NEW_SPECIES
				// if(playing || !(src in user.held_items) || user.get_inactive_held_item()) // SURREALIS-EDIT - ORIGINAL
				if(playing || !(src in user.held_items) && !not_held || user.get_inactive_held_item() && !not_held)
				// [/SURREALIS-EDIT]
					return

				lastfilechange = world.time
				curfile = newfile

				var/path = "[curfile]"
				var/entry = input(user, "Name your song:", "Song Name") as text|null
				if(QDELETED(src))
					return
				var/songname = strip_html(entry, MAX_NAME_LEN)
				if(!songname || songname == "Upload New Song")
					songname = copytext(path, findlasttext(path, "/") + 1)
				song_list[songname] = newfile
				return

			curfile = song_list[choice]
			// [SURREALIS-EDIT] - NEW_SPECIES
			// if(!user || playing || !(src in user.held_items)) // SURREALIS-EDIT - ORIGINAL
			if(!user || playing || !(src in user.held_items) && !not_held)
			// [/SURREALIS-EDIT]
				return
//[SURREALIS-EDIT] - Offhand music.
//			if(user.get_inactive_held_item())
			if(user.get_inactive_held_item() && !can_play_with_occupied_offhand && !not_held) // SURREALIS-EDIT - NEW_SPECIES: not_held
//[/SURREALIS-EDIT]

				playing = FALSE
				soundloop.stop()
				user.remove_status_effect(/datum/status_effect/buff/playing_music)
				return
			if(curfile)
				soundloop.set_mid_sounds(list(curfile))
				// [SURREALIS-EDIT] - NEW_SPECIES
				// soundloop.start() // SURREALIS-EDIT - ORIGINAL
				if(!soundloop.start(not_held ? user : null)) // an instrument inside an organ sits in nullspace, so the singer is the source
					to_chat(user, span_warning("Could not play - no sound channels available. Try again in a moment."))
					return
				// [/SURREALIS-EDIT]
				playing = TRUE
				user.apply_status_effect(/datum/status_effect/buff/playing_music, stressevent, note_color)
				// [SURREALIS-ADD] - NEW_SPECIES
				if(not_held)
					user.apply_status_effect(/datum/status_effect/buff/harpy_sing)
				// [/SURREALIS-ADD]
				record_round_statistic(STATS_SONGS_PLAYED)
			else
				playing = FALSE
				groupplaying = FALSE
				soundloop.stop()
				user.remove_status_effect(/datum/status_effect/buff/playing_music)

		if(groupplaying)
			var/list/pplnearby = view(7,loc)
			var/list/instrumentsintheband = list()
			var/list/bandmates = list()
			for(var/mob/living/carbon/human/potentialbandmates in pplnearby)
				var/obj/item/rogue/instrument/theirinstrument = potentialbandmates.get_active_held_item()
				if(!istype(theirinstrument))
					continue
				if(theirinstrument.playing)
					continue
				if(potentialbandmates != user)
					if(alert(potentialbandmates, "Would you like to perform in a band?", "Band Play", "Nay", "Yea") != "Yea")
						continue
				var/songchoice = input(potentialbandmates, "Which song shall [potentialbandmates] perform?", "Music", name) as null|anything in theirinstrument.song_list
				if(!songchoice)
					continue
				theirinstrument.curfile = theirinstrument.song_list[songchoice]
				bandmates += potentialbandmates
				instrumentsintheband += theirinstrument
			if(do_after(user, 1))
				var/sync_anchor = REALTIMEOFDAY // token playback clocks run on real time
				// Try the leader first, but only a successful start claims the band's stand in.
				var/leader_index = instrumentsintheband.Find(src)
				if(leader_index > 1)
					instrumentsintheband.Swap(1, leader_index)
				var/stand_in_assigned = FALSE
				for(var/obj/item/rogue/instrument/bandinstrumentsband in instrumentsintheband)
					if(!bandinstrumentsband.curfile)
						continue
					bandinstrumentsband.soundloop.stress2give = stressevent
					bandinstrumentsband.soundloop.set_mid_sounds(list(bandinstrumentsband.curfile))
					bandinstrumentsband.soundloop.band_follower = stand_in_assigned
					var/started = bandinstrumentsband.soundloop.start(null, sync_anchor)
					// The token is configured by now, and a later solo play must not inherit the flag
					bandinstrumentsband.soundloop.band_follower = FALSE
					if(!started)
						var/mob/band_holder = bandinstrumentsband.loc
						if(isliving(band_holder))
							to_chat(band_holder, span_warning("Could not play [bandinstrumentsband.name] - no sound channels available."))
						continue
					stand_in_assigned = TRUE
					bandinstrumentsband.playing = TRUE
					bandinstrumentsband.groupplaying = TRUE
				for(var/mob/living/carbon/human/A in bandmates)
					A.apply_status_effect(/datum/status_effect/buff/playing_music, stressevent, note_color)

/obj/item/rogue/instrument/lute
	name = "lute"
	desc = "Its graceful curves were designed to weave joyful melodies."
	icon_state = "lute"
	song_list = list("A Knight's Return" = 'sound/music/instruments/lute (1).ogg',
	"Amongst Fare Friends" = 'sound/music/instruments/lute (2).ogg',
	"The Road Traveled by Few" = 'sound/music/instruments/lute (3).ogg',
	"Tip Thine Tankard" = 'sound/music/instruments/lute (4).ogg',
	"A Reed On the Wind" = 'sound/music/instruments/lute (5).ogg',
	"Jests On Steel Ears" = 'sound/music/instruments/lute (6).ogg',
	"Merchant in the Mire" = 'sound/music/instruments/lute (7).ogg',
	"The Power" = 'sound/music/instruments/lute (8).ogg', //Baldur's Gate 3 Song
	"Bard Dance" = 'sound/music/instruments/lute (9).ogg', //Baldur's Gate 3 Song
	"Old Time Battles" = 'sound/music/instruments/lute (10).ogg') //Baldur's Gate 3 Song

/obj/item/rogue/instrument/accord
	name = "accordion"
	desc = "A harmonious vessel of nostalgia and celebration."
	icon_state = "accordion"
	song_list = list("Her Healing Tears" = 'sound/music/instruments/accord (1).ogg',
	"Peddler's Tale" = 'sound/music/instruments/accord (2).ogg',
	"We Toil Together" = 'sound/music/instruments/accord (3).ogg',
	"Just One More, Tavern Wench" = 'sound/music/instruments/accord (4).ogg',
	"Moonlight Carnival" = 'sound/music/instruments/accord (5).ogg',
	"\"Ye Best Be Goin\"" = 'sound/music/instruments/accord (6).ogg',
	"Beloved Blue" = 'sound/music/instruments/accord (7).ogg')

/obj/item/rogue/instrument/guitar
	name = "guitar"
	desc = "This is a guitar, chosen instrument of wanderers and the heartbroken." // YIPPEE I LOVE GUITAR
	icon_state = "guitar"
	song_list = list("Fire-Cast Shadows" = 'sound/music/instruments/guitar (1).ogg',
	"The Forced Hand" = 'sound/music/instruments/guitar (2).ogg',
	"Regrets Unpaid" = 'sound/music/instruments/guitar (3).ogg',
	"\"Took the Mammon and Ran\"" = 'sound/music/instruments/guitar (4).ogg',
	"Poor Man's Tithe" = 'sound/music/instruments/guitar (5).ogg',
	"In His Arms Ye'll Find Me" = 'sound/music/instruments/guitar (6).ogg',
	"El Odio" = 'sound/music/instruments/guitar (7).ogg',
	"Danza De Las Lanzas" = 'sound/music/instruments/guitar (8).ogg',
	"The Feline, Forever Returning" = 'sound/music/instruments/guitar (9).ogg',
	"El Beso Carmesí" = 'sound/music/instruments/guitar (10).ogg',
	"The Queen's High Seas" = 'sound/music/instruments/guitar (11).ogg',
	"Harsh Testimony" = 'sound/music/instruments/guitar (12).ogg',
	"Someone Fair" = 'sound/music/instruments/guitar (13).ogg',
	"Daisies in Bloom" = 'sound/music/instruments/guitar (14).ogg')

/obj/item/rogue/instrument/harp
	name = "harp"
	desc = "A harp of elven craftsmanship."
	icon_state = "harp"
	song_list = list("Through Thine Window, He Glanced" = 'sound/music/instruments/harb (1).ogg',
	"The Lady of Red Silks" = 'sound/music/instruments/harb (2).ogg',
	"Eora Doth Watches" = 'sound/music/instruments/harb (3).ogg',
	"On the Breeze" = 'sound/music/instruments/harb (4).ogg',
	"Never Enough" = 'sound/music/instruments/harb (5).ogg',
	"Sundered Heart" = 'sound/music/instruments/harb (6).ogg',
	"Corridors of Time" = 'sound/music/instruments/harb (7).ogg',
	"Determination" = 'sound/music/instruments/harb (8).ogg')

/obj/item/rogue/instrument/flute
	name = "flute"
	desc = "A row of slender hollow tubes of varying lengths that produce a light airy sound when blown across."
	icon_state = "flute"
	song_list = list("Half-Dragon's Ten Mammon" = 'sound/music/instruments/flute (1).ogg',
	"'The Local Favorite'" = 'sound/music/instruments/flute (2).ogg',
	"Rous in the Cellar" = 'sound/music/instruments/flute (3).ogg',
	"Her Boots, So Incandescent" = 'sound/music/instruments/flute (4).ogg',
	"Moondust Minx" = 'sound/music/instruments/flute (5).ogg',
	"Quest to the Ends" = 'sound/music/instruments/flute (6).ogg',
	"Spit Shine" = 'sound/music/instruments/flute (7).ogg',
	"The Power" = 'sound/music/instruments/flute (8).ogg', //Baldur's Gate 3 Song
	"Bard Dance" = 'sound/music/instruments/flute (9).ogg', //Baldur's Gate 3 Song
	"Old Time Battles" = 'sound/music/instruments/flute (10).ogg') //Baldur's Gate 3 Song

/obj/item/rogue/instrument/drum
	name = "drum"
	desc = "Fashioned from taut skins across a sturdy frame, pulses like a giant heartbeat."
	icon_state = "drum"
	song_list = list("Barbarian's Moot" = 'sound/music/instruments/drum (1).ogg',
	"Muster the Wardens" = 'sound/music/instruments/drum (2).ogg',
	"The Earth That Quakes" = 'sound/music/instruments/drum (3).ogg',
	"The Power" = 'sound/music/instruments/drum (4).ogg', //BG3 Song
	"Bard Dance" = 'sound/music/instruments/drum (5).ogg', // BG3 Song
	"Old Time Battles" = 'sound/music/instruments/drum (6).ogg') // BG3 Song

/obj/item/rogue/instrument/hurdygurdy
	name = "hurdy-gurdy"
	desc = "A knob-driven, wooden string instrument that reminds you of the oceans far."
	icon_state = "hurdygurdy"
	song_list = list("Ruler's One Ring" = 'sound/music/instruments/hurdy (1).ogg',
	"Tangled Trod" = 'sound/music/instruments/hurdy (2).ogg',
	"Motus" = 'sound/music/instruments/hurdy (3).ogg',
	"Becalmed" = 'sound/music/instruments/hurdy (4).ogg',
	"The Bloody Throne" = 'sound/music/instruments/hurdy (5).ogg',
	"We Shall Sail Together" = 'sound/music/instruments/hurdy (6).ogg')

/obj/item/rogue/instrument/viola
	name = "viola"
	desc = "The prim and proper Viola, every prince's first instrument taught."
	icon_state = "viola"
	song_list = list("Far Flung Tale" = 'sound/music/instruments/viola (1).ogg',
	"G Major Cello Suite No. 1" = 'sound/music/instruments/viola (2).ogg',
	"Ursine's Home" = 'sound/music/instruments/viola (3).ogg',
	"Mead, Gold and Blood" = 'sound/music/instruments/viola (4).ogg',
	"Gasgow's Reel" = 'sound/music/instruments/viola (5).ogg',
	"The Power" = 'sound/music/instruments/viola (6).ogg', //BG3 Song, I KNOW THIS ISNT A VIOLIN, LEAVE ME ALONE
	"Bard Dance" = 'sound/music/instruments/viola (7).ogg', // BG3 Song
	"Old Time Battles" = 'sound/music/instruments/viola (8).ogg') // BG3 Song

/obj/item/rogue/instrument/vocals
	name = "vocalist's talisman"
	desc = "This talisman emanates a soft shimmer of light. When held, it can amplify and even change a bard's voice."
	icon_state = "vtalisman"
	song_list = list("Harpy's Call (Feminine)" = 'sound/music/instruments/vocalsf (1).ogg',
	"Necra's Lullaby (Feminine)" = 'sound/music/instruments/vocalsf (2).ogg',
	"Death Touched Aasimar (Feminine)" = 'sound/music/instruments/vocalsf (3).ogg',
	"Our Mother, Our Divine (Feminine)" = 'sound/music/instruments/vocalsf (4).ogg',
	"Wed, Forever More (Feminine)" = 'sound/music/instruments/vocalsf (5).ogg',
	"Paper Boats (Feminine + Vocals)" = 'sound/music/instruments/vocalsf (6).ogg',
	"The Dragon's Blood Surges (Masculine)" = 'sound/music/instruments/vocalsm (1).ogg',
	"Timeless Temple (Masculine)" = 'sound/music/instruments/vocalsm (2).ogg',
	"Angel's Earnt Halo (Masculine)" = 'sound/music/instruments/vocalsm (3).ogg',
	"A Fabled Choir (Masculine)" = 'sound/music/instruments/vocalsm (4).ogg',
	"A Pained Farewell (Masculine + Feminine)" = 'sound/music/instruments/vocalsx (1).ogg',
	"The Power (Whistling)" = 'sound/music/instruments/vocalsx (2).ogg',
	"Bard Dance (Whistling)" = 'sound/music/instruments/vocalsx (3).ogg',
	"Old Time Battles (Whistling)" = 'sound/music/instruments/vocalsx (4).ogg')

/obj/item/rogue/instrument/shamisen
	name = "shamisen"
	desc = "The shamisen, or simply «three strings», is an Kazengunese stringed instrument with a washer, which is usually played with the help of a bachi."
	icon_state = "shamisen"
	lefthand_file = 'icons/mob/inhands/items_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/items_righthand.dmi'
	song_list = list(
	"A Rambling Tongue" = 'sound/music/instruments/shamisen A Rambling Tongue.ogg',
	"Ashitaka" = 'sound/music/instruments/shamisen The Legend of Ashitaka.ogg',
	"Daimyo Dreamwalker" = 'sound/music/instruments/shamisen Daimyo Dreamwalker.ogg',
	"Fire Phoenix" = 'sound/music/instruments/shamisen Fire Phoenix.ogg',
	"Kaiju Islands" = 'sound/music/instruments/shamisen Kaiju Islands.ogg',
	"Lavender Village" = 'sound/music/instruments/shamisen Lavender Village.ogg',
	"Morning Is Coming" = 'sound/music/instruments/shamisen Morning Is Coming.ogg',
	"Pouncing Shadow" = 'sound/music/instruments/shamisen Pouncing Shadow.ogg',
	"Rising Sun" = 'sound/music/instruments/shamisen Rising Sun.ogg',
	"Those Who Fight" = 'sound/music/instruments/shamisen Those Who Fight.ogg',
	"Village in the Mountains" = 'sound/music/instruments/shamisen Village in the Mountains.ogg',
	"Winning the Soul" = 'sound/music/instruments/shamisen Winning the Soul.ogg',
	"Cursed Apple" = 'sound/music/instruments/shamisen (1).ogg',
	"Fire Dance" = 'sound/music/instruments/shamisen (2).ogg',
	"Lute" = 'sound/music/instruments/shamisen (3).ogg',
	"Tsugaru Ripple" = 'sound/music/instruments/shamisen (4).ogg',
	"Tsugaru" = 'sound/music/instruments/shamisen (5).ogg',
	"Season" = 'sound/music/instruments/shamisen (6).ogg',
	"Parade" = 'sound/music/instruments/shamisen (7).ogg',
	"Koshiro" = 'sound/music/instruments/shamisen (8).ogg')

/obj/item/rogue/instrument/psyaltery
	name = "psyaltery"
	desc = "A traditional form of boxed zither or box-harp that may be played plucked, with a plectrum or with hammers. They are particularly associated with divine beings, aasimars and liturgies."
	icon_state = "psyaltery"
	song_list = list(
	"Disciples Tower" = 'sound/music/instruments/psyaltery (1).ogg',
	"Green Sleeves" = 'sound/music/instruments/psyaltery (2).ogg',
	"Midyear Melancholy" = 'sound/music/instruments/psyaltery (3).ogg',
	"Santa Psydonia" = 'sound/music/instruments/psyaltery (4).ogg',
	"Le Venardine" = 'sound/music/instruments/psyaltery (5).ogg',
	"Azurea Fair" = 'sound/music/instruments/psyaltery (6).ogg',
	"Amoroso" = 'sound/music/instruments/psyaltery (7).ogg',
	"Lupian's Lullaby" = 'sound/music/instruments/psyaltery (8).ogg',
	"White Wine Before Breakfast" = 'sound/music/instruments/psyaltery (9).ogg',
	"Chevalier de Naledi" = 'sound/music/instruments/psyaltery (10).ogg')
