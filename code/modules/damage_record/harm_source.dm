/datum/harm_source
	var/name
	var/ckey
	var/mob_type
	var/datum/weakref/mob_ref
	var/datum/weakref/mind_ref

/datum/harm_source/proc/get_mob()
	RETURN_TYPE(/mob/living)
	var/mob/living/body = mob_ref?.resolve()
	if(body)
		return body
	var/datum/mind/soul = mind_ref?.resolve()
	body = soul?.current
	return isliving(body) ? body : null

/datum/mind
	var/datum/harm_source/harm_identity

/mob/living
	var/datum/harm_source/harm_identity

/mob/living/proc/get_harm_source()
	RETURN_TYPE(/datum/harm_source)
	var/datum/harm_source/identity = mind ? mind.harm_identity : harm_identity
	if(!identity)
		identity = harm_identity || new /datum/harm_source
		if(mind)
			mind.harm_identity = identity
			identity.mind_ref = WEAKREF(mind)
		else
			harm_identity = identity
	identity.mob_ref = WEAKREF(src)
	identity.name = real_name || "[src]"
	identity.mob_type = type
	if(ckey)
		identity.ckey = ckey
	return identity

/mob/living/proc/get_harm_owner()
	RETURN_TYPE(/mob/living)
	var/mob/living/master
	if(HAS_TRAIT(src, TRAIT_CONJURED_SUMMON))
		var/datum/component/conjured_minion/tether = GetComponent(/datum/component/conjured_minion)
		master = tether?.summoner_ref?.resolve()
	if(!master)
		master = summoned_by?.resolve()
	return isliving(master) ? master : src

/mob/living/simple_animal/get_harm_owner()
	. = ..()
	if(. == src && tame && isliving(owner))
		return owner

/mob/living/carbon/human/species/familiar/get_harm_owner()
	return QDELETED(familiar_summoner) ? ..() : familiar_summoner

/proc/find_harm_attacker(datum/culprit)
	RETURN_TYPE(/mob/living)
	if(isliving(culprit))
		return culprit
	if(istype(culprit, /obj/projectile))
		var/obj/projectile/shot = culprit
		return isliving(shot.firer) ? shot.firer : (isliving(shot.culprit) ? shot.culprit : null)
	if(istype(culprit, /datum/action))
		var/datum/action/ability = culprit
		return isliving(ability.owner) ? ability.owner : null
	return null

/proc/find_harm_means(mob/living/attacker, datum/weapon)
	if(istext(weapon))
		return weapon
	if(weapon)
		return weapon.type
	if(isanimal(attacker))
		return attacker.type
	return attacker.used_intent?.name || "unarmed"
