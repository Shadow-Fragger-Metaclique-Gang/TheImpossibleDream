#define HIRED_LINES_FILE "rt/hired_lines.json"

GLOBAL_LIST_INIT(hired_foe_kinds, list(
	/mob/living/carbon/human/species/npc/deadite = "deadite",
	/mob/living/carbon/human/species/skeleton = "skeleton",
	/mob/living/carbon/human/species/dwarfskeleton = "skeleton",
	/mob/living/simple_animal/hostile/rogue/dragger = "haunt",
	/mob/living/simple_animal/hostile/rogue/haunt = "haunt",
	/mob/living/simple_animal/hostile/retaliate/rogue/mudcrab/cabbit/undead = "dead_beast",
	/mob/living/simple_animal/hostile/retaliate/rogue/bigrat/undead = "dead_beast",
	/mob/living/simple_animal/hostile/retaliate/rogue/fox/undead = "dead_beast",
	/mob/living/simple_animal/hostile/retaliate/rogue/wolf_undead = "dead_beast",
	/mob/living/simple_animal/hostile/retaliate/rogue/saiga/undead = "dead_beast",
	/mob/living/simple_animal/hostile/retaliate/rogue/boar/undead = "dead_beast",
	/mob/living/simple_animal/hostile/retaliate/rogue/troll/undead = "dead_beast",
	/mob/living/carbon/human/species/human/northern/searaider = "searaider",
	/mob/living/carbon/human/species/human/northern/highwayman = "highwayman",
	/mob/living/carbon/human/species/elf/dark/drowraider = "drow",
	/mob/living/carbon/human/species/goblin = "goblin",
	/mob/living/carbon/human/species/hobgoblin = "goblin",
	/mob/living/carbon/human/species/orc = "orc",
	/mob/living/simple_animal/hostile/retaliate/rogue/troll = "troll",
	/mob/living/simple_animal/hostile/retaliate/rogue/spider = "spider",
	/mob/living/simple_animal/hostile/retaliate/rogue/mirespider = "spider",
	/mob/living/simple_animal/hostile/rogue/mirespider_paralytic = "spider",
	/mob/living/simple_animal/hostile/rogue/mirespider_lurker = "spider",
	/mob/living/simple_animal/hostile/retaliate/rogue/bigrat = "beast",
	/mob/living/simple_animal/hostile/retaliate/rogue/wolf = "beast",
	/mob/living/simple_animal/hostile/retaliate/rogue/mole = "beast",
	/mob/living/simple_animal/hostile/retaliate/rogue/mossback = "beast",
	/mob/living/simple_animal/hostile/retaliate/rogue/direbear = "beast",
	/mob/living/simple_animal/hostile/retaliate/rogue/elemental = "elemental",
	/mob/living/simple_animal/hostile/retaliate/rogue/fae = "fae",
	/mob/living/simple_animal/hostile/retaliate/rogue/infernal = "infernal",
))

GLOBAL_LIST_EMPTY(hired_foe_kind_by_type)

/proc/hired_foe_kind(foe_type)
	if(!foe_type)
		return "foe"
	. = GLOB.hired_foe_kind_by_type[foe_type]
	if(.)
		return
	. = "foe"
	for(var/family in GLOB.hired_foe_kinds)
		if(ispath(foe_type, family))
			. = GLOB.hired_foe_kinds[family]
			break
	GLOB.hired_foe_kind_by_type[foe_type] = .

/mob/living/carbon/human/species/human/northern/hired
	bt_tree = /datum/behavior_tree/node/selector/human_npc_tree
	faction = list(FACTION_NEUTRAL, FACTION_STATION)
	ambushable = FALSE
	dodgetime = 30
	d_intent = INTENT_PARRY
	var/voice = "soldier"

/mob/living/carbon/human/species/human/northern/hired/man_at_arms
	npc_archetype = /datum/npc_archetype/hired/man_at_arms

/mob/living/carbon/human/species/human/northern/hired/knight
	npc_archetype = /datum/npc_archetype/hired/knight
	voice = "knight"

/mob/living/carbon/human/species/human/northern/hired/proc/lines(key)
	return strings(HIRED_LINES_FILE, "[voice]_[key]")

/mob/living/carbon/human/species/human/northern/hired/configure_ai_root()
	. = ..()
	ai_root.can_idle = FALSE
	ai_root.blackboard[AIBLK_OBSTACLE_TARGETING_WHITELIST] = list()

/mob/living/carbon/human/species/human/northern/hired/after_creation(mob/dead/new_player/new_player)
	..()
	AddComponent(/datum/component/npc_death_line, lines("death"), 50)
	take_post()
	say(pick(lines("hired")))

/mob/living/carbon/human/species/human/northern/hired/proc/take_post()
	var/list/rooms = SShorde.patrol_rooms()
	if(!length(rooms))
		return
	post_area = rooms
	post = pick(SShorde.objectives)

/mob/living/carbon/human/species/human/northern/hired/npc_is_posted()
	return !!post

/mob/living/carbon/human/species/human/northern/hired/npc_in_post(turf/spot)
	return !post || SShorde.near_haven(spot)

/mob/living/carbon/human/species/human/northern/hired/npc_loot_wanted(obj/item/candidate)
	return FALSE

/mob/living/carbon/human/species/human/northern/hired/npc_lines_against(atom/foe)
	return lines(hired_foe_kind(foe?.type))

#undef HIRED_LINES_FILE
