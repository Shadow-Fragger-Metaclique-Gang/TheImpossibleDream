/datum/horde_purse
	var/datum/fund/account
	var/owed = 0

/datum/controller/subsystem/horde/proc/kill_worth()
	return tier_cap_for(night ? night.number : max(nights, 1)) * mammon_per_tier

/datum/controller/subsystem/horde/proc/claim_bounty(mob/living/fallen)
	SIGNAL_HANDLER
	UnregisterSignal(fallen, COMSIG_LIVING_DEATH)
	var/datum/damage_record/record = fallen.damage_record
	if(!record)
		return
	var/worth = kill_worth()
	log_game("Horde bounty: [fallen] slain by [record.killer?.name || "nobody"] ([record.killer?.ckey || "no key"]), worth [worth]m, [length(record.assists)] assists")
	if(ispath(record.killer?.mob_type, /mob/living/carbon/human/species/human/northern/hired))
		share_bounty(worth, "[record.killer.name] slew: [fallen.name]")
	else
		reward_hunter(record.killer, worth, "Slain: [fallen.name]")
	for(var/datum/harm_source/helper as anything in record.assists)
		reward_hunter(helper, worth * assist_share, "Helped slay: [fallen.name]")

/datum/controller/subsystem/horde/proc/share_bounty(amount, reason)
	var/players = count_living_players()
	if(!players)
		return
	for(var/mob/living/carbon/human/player in GLOB.player_list)
		if(player.stat != DEAD && player.mind)
			reward_hunter(player.get_harm_source(), amount / players, reason)

/datum/controller/subsystem/horde/proc/purse_of(hunter_ckey)
	RETURN_TYPE(/datum/horde_purse)
	. = purses[hunter_ckey]
	if(!.)
		. = new /datum/horde_purse
		purses[hunter_ckey] = .

/datum/controller/subsystem/horde/proc/reward_hunter(datum/harm_source/hunter, amount, reason)
	if(!hunter?.ckey)
		return
	var/mob/living/body = hunter.get_mob()
	open_account(body)
	var/datum/horde_purse/purse = purse_of(hunter.ckey)
	purse.owed += amount
	var/paid = settle_purse(purse, reason)
	log_game("Horde pay: [hunter.ckey] [reason], [amount]m due, [paid]m paid, [purse.owed]m carried[purse.account ? "" : ", no account"][body ? "" : ", no body"]")
	if(paid && body)
		to_chat(body, span_smallnotice("[paid]m earned ([reason])"))
		body.playsound_local(null, 'sound/misc/diablo_gold.ogg', 60, FALSE)

/datum/controller/subsystem/horde/proc/settle_purse(datum/horde_purse/purse, reason)
	var/due = floor(purse.owed)
	if(due < 1 || !purse.account)
		return 0
	if(!SStreasury.mint(purse.account, due, reason, null, LEDGER_CITIZEN_CONTRACTS))
		return 0
	purse.owed -= due
	return due

/datum/controller/subsystem/horde/proc/open_account(mob/living/carbon/human/hunter)
	RETURN_TYPE(/datum/fund)
	if(!enabled || !ishuman(hunter) || !hunter.ckey)
		return SStreasury.get_account(hunter)
	var/mob/living/carbon/human/holder = ishuman(hunter.stored_mob) ? hunter.stored_mob : hunter
	var/datum/fund/account = SStreasury.get_account(holder)
	if(!account)
		SStreasury.create_bank_account(holder, defer_levies = FALSE, share_name = TRUE)
		account = SStreasury.get_account(holder)
	var/datum/horde_purse/purse = purse_of(hunter.ckey)
	var/datum/fund/former = purse.account
	if(former == account)
		return account
	purse.account = account
	if(former)
		SStreasury.transfer(former, account, former.balance, "Savings of [former.name]")
		SStreasury.retire_fund(former)
	settle_purse(purse, "Horde bounties")
	return account

/datum/controller/subsystem/horde/proc/holds_account(datum/fund/account)
	if(!enabled)
		return FALSE
	for(var/hunter_ckey in purses)
		var/datum/horde_purse/purse = purses[hunter_ckey]
		if(purse.account == account)
			return TRUE
	return FALSE

/obj/structure/roguemachine/goldface/public/lodge
	categories_gamer = list(
		"Armor (Light)",
		"Armor (Iron)",
		"Armor (Steel)",
		"Armor (Exotic)",
		"Weapons (Iron and Shields)",
		"Weapons (Bronze)",
		"Weapons (Steel)",
		"Weapons (Ranged)",
		"Potions",
		"Mercenaries",
	)

/obj/structure/roguemachine/goldface/public/lodge/get_purse(mob/user)
	var/datum/fund/account = SShorde.open_account(user)
	return account ? account.balance : 0

/obj/structure/roguemachine/goldface/public/lodge/fill_purse(mob/user, amount)
	return SStreasury.mint(SShorde.open_account(user), amount, "Coin fed to [name]", null, LEDGER_CITIZEN_COIN_IN)

/obj/structure/roguemachine/goldface/public/lodge/spend_purse(mob/user, amount, reason)
	return SStreasury.burn(SShorde.open_account(user), amount, "[name]: [reason]", LEDGER_CITIZEN_COIN_OUT)

/obj/structure/roguemachine/mail/lodge/Initialize(mapload)
	. = ..()
	new /obj/item/roguemachine/mastermail/sorter(src)

/obj/item/roguemachine/mastermail/sorter
	name = "mail sorter"

/obj/item/roguemachine/mastermail/sorter/update_icon()
	return
