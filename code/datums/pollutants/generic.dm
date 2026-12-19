///Splashing blood makes a tiny bit of this
/datum/pollutant/metallic_scent
	name = "Metallic Scent"
	pollutant_flags = POLLUTANT_SMELL
	smell_intensity = 1
	descriptor = "smell"
	scent = "a metallic scent"

/datum/pollutant/rot
	name = "Rotten Scent"
	pollutant_flags = POLLUTANT_APPEARANCE|POLLUTANT_SMELL|POLLUTANT_BREATHE_ACT
	smell_intensity = 1
	descriptor = "smell"
	scent = "a rotten scent"
	color = "#3a6600"

/datum/pollutant/rot/smell_text(mob/living/carbon/sniffer, power)
	if(!iscarbon(sniffer) || !sniffer.sickened_by_rot())
		return
	if(power >= ROT_STENCH_FOUL)
		return pick("The reek of putrid flesh makes my eyes water.", "The air is thick with the stench of bloated corpses.", "I can taste the rot in the air.")
	return pick("Something is rotting nearby.", "A sickly sweet whiff of decay reaches me.", "I smell old death.")

/datum/pollutant/rot/breathe_act(mob/living/carbon/victim, amount, total_amount)
	. = ..()
	if(victim.wear_mask)
		var/obj/item/mask = victim.wear_mask
		if(!mask.gas_transfer_coefficient)
			return
		if((3 / victim.wear_mask.gas_transfer_coefficient) >= amount)
			return
	if(amount > 3 && (amount / total_amount >= 0.25))
		victim.breathe_rot(amount)

// /datum/pollutant/steam
//	name = "Steam Scent"
//	pollutant_flags = POLLUTANT_SMELL
//	smell_intensity = 0.75
//	descriptor = "smell"
//	scent = "a steamy scent"
//	color = "#ffffff"
