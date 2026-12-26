#define AI_STATUS_ON		1
#define AI_STATUS_OFF		2
#define AI_STATUS_IDLE		3

#define AI_PAUSE_ALONE (1<<0)
#define AI_PAUSE_HORDE (1<<1)
#define AI_PAUSE_RIDDEN (1<<2)
#define AI_ORDER_SLACK 3

/// INT baseline at which NPC tactical chances are at 100%. Below scales down, above stays capped.
#define AI_INT_BASELINE 10
/// Scales a probability by the pawn's INT relative to baseline. INT 4 = 40%, INT 10 = 100%. Capped at 100%.
#define AI_INT_SCALE_PROB(pawn, chance) prob(min(chance, chance * pawn.STAINT / AI_INT_BASELINE))

///Carbon checks
#define SHOULD_RESIST(source) (source.on_fire || (source.buckled && !source.npc_steed()) || HAS_TRAIT(source, TRAIT_RESTRAINED) || (source.pulledby && !source.npc_led()))
#define SHOULD_STAND(source) (source.resting)

// How far should we, by default, be looking for interesting things to de-idle?
#define AI_DEFAULT_INTERESTING_DIST 10

/// Signal sent when a blackboard key is set to a new value
#define COMSIG_AI_BLACKBOARD_KEY_SET(blackboard_key) "ai_blackboard_key_set_[blackboard_key]"
#define COMSIG_AI_BLACKBOARD_KEY_CLEARED(blackboard_key) "ai_blackboard_key_clear_[blackboard_key]"

//Move then recheck ai
#define MOVEMENT_LOOP_START_FAST (1<<0)

#define SPT_PROB_RATE(prob_per_second, seconds_per_tick) (1 - (1 - (prob_per_second)) ** (seconds_per_tick))
#define SPT_PROB(prob_per_second_percent, seconds_per_tick) (prob(100*SPT_PROB_RATE((prob_per_second_percent)/100, (seconds_per_tick))))

/// Returned by npc_loot_pick_up when there's no room
#define NPC_LOOT_NO_ROOM -1

#define ARCHER_NPC_EQUIPMENT_CACHE_TIME (40 SECONDS)
#define ARCHER_NPC_KITE_FLOOR			1
#define ARCHER_NPC_KITE_RANGE			3
#define ARCHER_NPC_MELEE_HOLD			2
#define ARCHER_NPC_SHOOT_RANGE			6
// We want to somewhat simulate an actual draw. A Nock Time has no slowdown and simulate mouse
// travelling to click on the Quiver, the min aim time simulate the process of holding the bow and
// then actually aiming at the target and is added to the draw time, and the draw time is the
// actual mechanical limiter
#define ARCHER_NPC_NOCK_TIME			(1.5 SECONDS)
#define ARCHER_NPC_MIN_AIM_TIME			(0.4 SECONDS)
#define ARCHER_NPC_ROF_PENALTY			1.3
#define ARCHER_NPC_RETREAT_PROJECT		4
#define ARCHER_NPC_JUKE_MIN_DIST		4
#define ARCHER_NPC_REPOSITION_TIME		(0.6 SECONDS) // how long a post-shot random juke commits before the straight retreat resumes
#define ARCHER_NPC_BURST_PER_TILE		(0.6 SECONDS)
#define ARCHER_NPC_PLANT_TIME			(1 SECONDS)
#define ARCHER_NPC_ARROW_SEARCH_RANGE	9
#define ARCHER_NPC_ARROW_SHUN_TIME		(30 SECONDS)
#define ARCHER_NPC_SIMULATED_CHARGETIME 1.5 SECONDS // fallback bow charge time
#define ARCHER_NPC_AIM_BASELINE			10
#define ARCHER_NPC_AIM_WINDOW_BASE		8
#define ARCHER_NPC_AIM_WINDOW_MIN		5
#define ARCHER_NPC_AIM_PER_STAT_POINT	3

#define ARCHER_NPC_MAX_LEAD				2 // Overly large lead, especially with slow projectile often leads to wildly ridiculous shots from AI, so we clamp it to just range 2
#define ARCHER_NPC_STATIONARY_MISS		15
#define ARCHER_NPC_MOVING_TARGET_ERROR	10
#define ARCHER_NPC_LEAD_ERROR_PER_POINT 3
#define ARCHER_NPC_LEAD_ERROR_MAX_BONUS 15
#define ARCHER_NPC_LEAD_ERROR_PER_POOR	5
#define ARCHER_NPC_LEAD_ERROR_FLOOR		5
#define ARCHER_NPC_LEAD_ERROR_CEILING	85
#define ARCHER_NPC_MISS_OFFSET_TILES	1
#define ARCHER_NPC_BASE_SPREAD			30
#define ARCHER_NPC_SPREAD_BASELINE		15
#define ARCHER_NPC_SPREAD_PER_POINT		6
#define ARCHER_NPC_ARC_MISS_TILES		3
#define ARCHER_NPC_ARC_MISS_CHANCE		50
#define ARCHER_NPC_ARC_MISS_FLOOR		25
#define ARCHER_NPC_ARC_MISS_PER_POINT	2.5
#define ARCHER_NPC_OPENING_CHECK		(2 SECONDS)
#define ARCHER_NPC_LANE_MARGIN			0.1
#define NPC_PATROL_SPAN					10
#define NPC_PATROL_SLOWDOWN				11
#define ARCHER_NPC_GRUDGE_TIME			(15 SECONDS)
#define ARCHER_NPC_SCAVENGE_COMBAT_FLOOR 2
#define ARCHER_NPC_SCAVENGE_RESERVE		1
#define ARCHER_NPC_SCAVENGE_SAFE_DIST	3
#define ARCHER_NPC_LANE_SEARCH			3
#define ARCHER_NPC_DEFAULT_PROJECTILE_SPEED 0.8

#define MELEE_NPC_REACTION_TIME_BASE		5
#define MELEE_NPC_REACTION_TIME_MIN		2
#define MELEE_NPC_REACTION_PER_STAT_POINT 12
#define MELEE_NPC_WHIFF_FLOOR_CHANCE		8
#define MELEE_NPC_TRACK_CEILING_CHANCE	40
#define PACK_SWING_SPACING				(0.6 SECONDS)

#define AGGRO_PICK_WEIGHT_BASE		100
#define AGGRO_PICK_WEIGHT_MIN		15
#define AGGRO_PICK_DISTANCE_FALLOFF	8
#define AGGRO_CROWD_PENALTY_BASE		1
#define AGGRO_CROWD_PENALTY_WARBAND	2.5
#define AGGRO_CALL_FOR_HELP_THREAT	12

#define AGGRO_THREAT_CAP				300
#define AGGRO_THREAT_DECAY_MULT		0.75
#define AGGRO_THREAT_DECAY_FLAT		1
#define AGGRO_THREAT_SWITCH_MARGIN	10
#define AGGRO_THREAT_PEEL_BONUS		2
#define AGGRO_THREAT_TAUNT			250

#define AI_ITEM_THROWING		(1<<0)
#define AI_ITEM_QUIVER			(1<<1)

GLOBAL_LIST_INIT(ai_item_flags, list(
	AI_ITEM_THROWING,
	AI_ITEM_QUIVER,
))

// Azure equip signals and get_item_by_slot() speak small-int SLOT_* ids, not ITEM_SLOT_* bitflags.
#define AI_INVENTORY_WATCHED_SLOTS list(SLOT_BELT, SLOT_BELT_L, SLOT_BELT_R, SLOT_BACK, SLOT_BACK_L, \
	SLOT_BACK_R, SLOT_ARMOR, SLOT_PANTS, SLOT_SHIRT, SLOT_CLOAK, SLOT_NECK, SLOT_WRISTS)
