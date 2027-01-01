-- FORK ADDITION (not in sylvester's VICEHUSTLING): where each of the mod's messages is shown.
--
-- Every script says its messages with "drug_state" "M|<words>", and all of them went to the game's
-- help box, top left. drug_ui.luau now hands them to this file first (its tutorial still hears every
-- one). RULES below picks a place by how the words start:
--   pop    the game's small pop-up
--   text   a text message from whoever would tell you
--   sub    a subtitle: somebody talking in front of you
--   box    the help box, as before, mostly in fewer words
--   once   the help box the first time only; after that `after`, or nothing
--   drop   not shown (you can see it happen, or it is in the app)
-- A message no rule knows goes to the box as it is, and vise.log says so. What a pop-up, a text or
-- a subtitle refuses goes to the box too, so nothing is lost. "Tutorial on / off" in the app makes
-- the `once` tips come again.
--
-- To undo: delete this file (drug_ui.luau then puts everything in the box, as before).
-- vise.log lines begin with "drug_say: ".

local M = {}
M.CONFIG = {
	on = true,
	pop_kind = "toast",      -- the game's notice for a pop-up: "toast", or "card" (top right)
	pop_gap = 2.5,           -- seconds from one pop-up to the next
	text_gap = 5,            -- the same for texts
	text_ms = 8000,          -- how long a text stays up
	text_sound = "drug_sounds/text.wav",
	waiting = { pop = 6, sub = 6, text = 12 },     -- messages waiting for one place at most; past that the oldest goes to the log only
}

-- { how it starts, where, new words, id / who }. %1 to %9 are what the pattern caught; no new words:
-- as they are. For text and sub the fourth is who says it (none: "Name: words" is split). For once
-- it is the tip's own name, and the fifth the pop-up shown from the second time on.
-- The first rule that fits counts, so the order matters.
local RULES = {
	-- ---- Something is broken: always the box, word for word -------------------------------------
	{ "^Admin: ", "box" }, { "^Self%-test", "box" }, { "^(.-): asked for, on the ground", "pop", "%1 placed" },
	{ "^BuckMe did not take it", "box", "BuckMe did not take it. Your cash stays put aside." },
	{ "^The game would not take the item%.", "box", "No room for it: buy something from the Plug to get a Stash Bag, then try again." },
	{ "is not running", "box" }, { "is missing", "box" }, { "installed%?", "box" }, { "helper plugin", "box" },
	{ "drug_dealer%.luau running%?", "box" }, { "^Nothing answered", "box" }, { "vise%.log", "box" },

	-- ---- Danger: the box, short -------------------------------------------------------------------
	{ "^POLICE RAID! .*The stash is lost", "box", "POLICE RAID! The stash is lost. Get out." },
	{ "^POLICE RAID! ", "box", "POLICE RAID! Get out." },
	{ "^POLICE RAID on this corner! (.*) seized", "box", "POLICE RAID! %1 seized. Get out." },
	{ "^(.-) is an undercover cop! .*he pulls you out", "box", "%1 is a cop! He's pulling you out of the car." },
	{ "^(.-) is an undercover cop! .*give up or run", "box", "%1 is a cop! Give up or run." },
	{ "^(.-) is an undercover cop!", "box", "%1 is a cop! Run." },
	{ "^Stop and search", "box", "Stop and search: he found your drugs. Run, or you're going in." },
	{ "^A police officer is eyeing you", "box", "An officer is eyeing you. Walk away." },
	{ "^The police saw that deal", "box" },
	{ "^Someone called the police", "box" }, { "^Someone you offered a sample to called", "box", "Someone you offered a sample to called the police." },
	{ "^Set%-up! Rival dealers have guns", "box", "Set-up! Stand still to hand it over, or fight." },
	{ "^Set%-up! ", "box", "Set-up! Kill them or get out." },
	{ "^(.-) got away with (.*)%.$", "box", "%1 took %2. Put them down and loot them to get it back." },      -- (lib\drug_stickup.luau)
	{ "^(.-) found nothing on you%.$", "pop", "%1 found nothing on you" }, { "^(.-) backs down and runs%.$", "pop", "%1 backed down" },
	{ "^(.-) lets you go%.$", "pop", "%1 let you go" },
	{ "^They took (.*)%.$", "box", "They took %1. The one who has it is marked in red: put them down and loot them." },      -- (lib\drug_setup.luau)
	{ "^They found nothing on you", "pop", "They found nothing on you" }, { "^They got away with your", "box", "They got away with your stuff." }, { "^You took back what they took: (.*)%.$", "box", "You got everything back: %1." },
	{ "^You caught (.-), who set you up: (%$%d+)", "pop", "%1 paid you %2" }, { "^Down%. Loot the body", "pop", "Loot the body" },
	{ "^(.-) pulls a gun", "box", "Stick-up! Stand still to give it up, or fight." },
	{ "guards open fire on you", "box" }, { "^(.-) .*shooting at you!", "box" },
	{ "^(.-) robbed you: all your drugs .*they shoot", "box", "%1 robbed you. Put them down and loot one to get it back." },
	{ "^(.-) robbed you: all your drugs", "box", "%1 robbed you. Put him down and loot him to get it back." },
	{ "^(.-) robbed you: the order", "box", "%1 robbed you." },
	{ " Something is off: sell", "box", "Something is off. Sell, or cancel and walk away." },
	{ "^Border check: they found", "box", "They found it. Give yourself up, or run." },
	{ "^Border check at the", "box", "Border check: stop to be searched, or drive on and they chase you." },
	{ "^You ran the border check", "box", "The police are after you." },
	{ "^Border check: nothing", "drop" },
	{ "^Somebody tipped off the police about your package", "box", "Somebody tipped off the police. Lose them before you go home." },
	{ "^Word got out about your package", "box", "A crew is waiting up ahead for your package." },
	{ "^Somebody talked: a gang is waiting", "box", "A gang is waiting at the port." },
	{ "^It's a shootout for (.-) now", "box", "Shootout for %1. Stay on the block and drop them till they break." },
	{ "^A shootout for (.-)%. Stay", "box", "Shootout for %1. Stay on the block till they break." },
	{ "^Get back onto (.-), now", "box", "Get back onto %1, now." },
	{ "^They're not broken yet%. More (.-) are coming(.*)%.$", "box", "More %1 coming%2." },
	{ "^The (.-) on (.-) are on you%.", "box", "The %1 are on you. Walk off their block to end it." },
	{ "^The (.-) warned you%. They open fire", "box", "The %1 open fire." },
	{ "^You ran from the .* They shoot", "box", "They shoot." },
	{ "^You swung on a (.-) man", "box", "Fists only for now. Pull a weapon and the guns come out." },
	{ "open fire on you%.$", "box" }, { "draws? on you%.$", "box" },
	{ "^The police are on you: he's gone", "box", "Police: he's gone. Somebody will set it up again." },
	{ "^Down%. Loot him", "box", "Loot him to take your drugs back." },
	{ "^(.-) is down%. Loot him to take your", "box", "Loot him to take your drugs back." },
	{ "^Your drugs and the cash are gone", "box", "Your drugs and cash are gone." },
	{ "^You were killed: all", "box", "Your drugs are gone." },
	{ "^You were arrested: the police took", "box", "The police took all your drugs." },

	-- ---- Controls and how-to: the first time only ---------------------------------------------------
	{ "^Placing the ([^:]+): walk it where", "once", nil, "place_walk", "Placing the %1" },
	{ "^Placing a plant pot: walk it where", "once", nil, "place_walk", "Placing a plant pot" },
	{ "^Placing ", "once", nil, "place_fine" },
	{ "^Walk the .- to a spot", "once", nil, "place_spot" },
	{ "^Cooking (.-): press", "once", nil, "cook_bar", "Cooking %1" },
	{ "^(.-) is made at the (.-): go to it", "once", nil, "cook_go", "Go to the %2" },
	{ "^This cooker is set up", "once", nil, "cooker" }, { "^The drug lab of .- is on its cooker", "once", nil, "cooker" },
	{ "^The Cook: lock on to him", "once", nil, "cook_buy" },
	{ "^Posted up%. People", "once", "Posted up. People passing by may come over. Bigger orders still text.", "post", "Posted up" },
	{ "^Posted up%.", "once", nil, "post", "Posted up" },
	{ "^Your men: lock on", "once", nil, "men" }, { "^Your crew: lock on", "once", nil, "crew" },
	{ "^The plant pot stands there now", "once", nil, "pot", "Plant pot placed" },
	{ "^Hire cooks and grow rooms", "once", nil, "hire" },
	{ "^(.-): front door found", "once", nil, "door" },
	{ "^You've got the package: (.-)%. Put it .-(The police were tipped off)", "once", "Put it in the boot of a car. The police were tipped off: lose them first.", "package_cops", "Got it. Lose the police first" },
	{ "^You've got the package: (.-)%. Put it .- Get out of there", "once", "Put it in the boot of a car. Get out of there.", "package_men", "Got it. Get out of there" },
	{ "^You've got the package: (.-)%. Put it", "once", "Put it in the boot of a car and follow the route.", "package", "Got the package: %1" },
	{ "^The package goes in a boot", "once", "Put it in the boot of any parked car.", "boot" },
	{ "^The package goes to your", "once", nil, "package_to" },
	{ "^The (.-) take no weight from a stranger", "once", "Ask their men who runs them: lock on to one and press Triangle.", "leader", "Ask the %1's men who runs them" },
	{ "^You hold no block yet", "once", "Red squares are gang blocks. Put a corner crew on one and sell there, or shoot it out with their men.", "block", "You hold no block yet" },
	{ "^(.-) is (.-) turf, (.-), a red square on your map%. Every", "once", "Every sale there tips the block your way. Leave it alone and it slips back.", "tip_block", "%1: %3" },
	{ "^Drug lab set up", "once", "Drug lab set up. Press Triangle on it to cook or stash.", "lab", "Drug lab set up" },
	{ "^Take out your phone:", "box" }, { "^The .- app is on your phone", "once", nil, "app" },

	-- ---- Said to your face: subtitles ------------------------------------------------------------------
	{ "^Not interested%.$", "sub", "Not interested.", "" },
	{ "^(.-) liked the .- and saved your number", "sub", "That's good. I got your number.", "%1" },
	{ "^They took the .- but didn't want your number", "sub", "Thanks. I'm good on the number.", "" },
	{ "^(.-): (I got you next time, I swear%.)$", "sub" },
	{ "^(.-) squared up%. All of it", "sub", "That's all of it. We're square.", "%1" },
	{ "^(.-) paid some of it back", "sub", "Here's some of it. Rest is coming.", "%1" },
	{ "^(.-): (.-) Sell again and it's owed%. Cancel and that's a no%.$", "sub", "%2 (Sell again: he owes you. Cancel: no.)", "%1" },
	{ "^A (.-) man clocked that sale%. \"(.*)\"$", "sub", "This is our block. Pay us or bring us weight, or we take what's on you.", "%1" },
	{ "^The (.-) told you once%.", "sub", "Stand still and you walk away lighter. Run or reach and you don't walk away.", "%1" },
	{ "^The (.-): \"(.*)\"$", "sub", "%2", "%1" },
	{ "^The (.-) went through your pockets and found nothing", "sub", "Nothing on you? Next time we don't ask.", "%1" },
	{ "^The (.-) took (.-) off you%. \"(.*)\"$", "sub", "%3", "%1", "Lost: %2" },
	{ "^(.-): \"Aight, aight", "sub", "Aight, aight. It's yours.", "%1" },
	{ "^\"Come back when you move real weight", "sub", "Come back when you move real weight.", "" },
	{ "^\"The boss don't meet", "sub", "The boss don't meet corner boys.", "" },
	{ "^\"Walk%.\" The (.-) have", "sub", "Walk.", "", "Buy a truce with the %1 first" },
	{ "^\"You know where he is%.\" (.-) is on this block", "sub", "You know where he is.", "", "%1 is marked on this block" },
	{ "^\"You know where he is%.\" (.-) is on (.-):", "sub", "You know where he is.", "", "%1: %2" },
	{ "^\"(.-)%. He runs the (.-)%.\"", "sub", "%1. He runs the %2.", "", "%1 is on your map. Lock on to talk" },
	{ "^\"Who's asking%?\"", "sub", "Who's asking?", "" }, { "^\"Never heard", "sub", "Never heard of no boss.", "" },
	{ "^\"You police%?\"", "sub", "You police?", "" }, { "^He gave you his answer", "sub", "I told you already.", "" },
	-- the plug you stand with
	{ "^(.-) deals at night only, 8 PM", "sub", "Nights only. Eight to five.", "%1" },
	{ "^(.-) doesn't sell (.-)%.$", "sub", "I don't do %2.", "%1" },
	{ "^(.-) is out of (.-) until tomorrow", "sub", "I'm out of %2. Come back tomorrow.", "%1" },
	{ "^(.-): Got run up on last night%.", "sub" }, { "^(.-): My connect's locked up", "sub" }, { "^(.-): Feds took the load at the port", "sub" },
	{ "^(.-): The .- is tight right now", "sub" }, { "^(.-): That's all the ", "sub" }, { "^(.-): Can't find .- nowhere", "sub" },
	{ "^No deal on .-: it costs (%$%d+) .- you carry (%$%d+)%. (.-): \"", "sub", "Cash in my hand. BuckMe is no good here.", "%3", "Costs %1, you carry %2" },
	{ "^(.-) doesn't front to people", "sub", "I barely know you. Come back with cash a few more times.", "%1" },
	{ "^(.-) won't front you: word is you still owe (.-) (%$%d+)", "sub", "Word is you still owe %2 %3.", "%1" },
	{ "^(.-) won't front you more: you already owe him (%$%d+)", "sub", "You already owe me %2.", "%1" },
	{ "^(.-) won't put more than (%$%d+)", "sub", "I'm not putting more than %2 in your hands yet.", "%1" },
	{ "^(.-) trusts you for (%$%d+) so far", "sub", "I trust you for %2 so far.", "%1" },
	{ "^(.-) takes cash in hand and you carry none%. You owe him (%$%d+)", "sub", "Cash in hand. You owe me %2.", "%1" },
	{ "^(.-): (you're late with my money.*)$", "sub" }, { "^(.-): (not while you owe .*)$", "sub" },
	{ "^(.-): (I've got nothing for you today%.)$", "sub" }, { "^(.-): (here%. On the arm.*)$", "sub" },
	-- the cook
	{ "^The Cook: (.*)$", "sub" },
	-- the cop at a meet
	{ "^(.-): (I said %d+ grams%. Come on%.)$", "sub" }, { "^(.-): (You came here with empty pockets%?)$", "sub" },
	{ "^(.-): (%$%d+)%. Cash with the prompt", "sub", "%2. Cash or product.", "%1", "Cash: the prompt. Product: hold left trigger on him" },
	{ "^(.-): (You're the one%? Show me.- (%d+) grams%.)$", "sub", "%2", "%1", "Hold left trigger on him to give %3 grams" },
	{ "^(%$%d+) of it paid%. (.-) still wants (%$%d+)", "sub", "You still owe me %3.", "%2" },

	-- ---- What you just did: a pop-up, or nothing ------------------------------------------------------
	{ "^(.-) paid (%$%d+) for .*Your wallet is full: (%$%d+)", "pop", "+%2. Wallet full, %3 put aside" },
	{ "^(.-) paid (%$%d+) for ", "pop", "+%2 from %1" },
	{ "^(.-) is coming over for (.-)%.$", "drop" }, { "^(.-) is coming over to your car", "drop" }, { "^(.-) got in%.$", "drop" },
	{ "^Order taken: bring (.-) to (.-)%.", "box", "Order taken: %1. Follow the $ on your map to %2, then lock on to them to sell." },      -- FORK CHANGE: was a pop-up, easily missed
	{ "^(.-) is waiting: (.-)%. It's on your map", "pop", "Order waiting: %1" },
	{ "^You left (.-) behind", "pop", "You left %1 behind" },
	{ "^(.-) changed their mind and left", "pop", "%1 changed their mind" }, { "^(.-) could not get to you and left", "pop", "%1 couldn't get to you" },
	{ "^(.-) gave up and walked off", "drop" }, { "^Too slow: (.-) got tired", "pop", "Too slow: %1 left" },
	{ "^(.-) will wait for you%.$", "pop", "%1 will wait" },
	{ "^Order cancelled%. Good call: (.-) was police", "pop", "Good call: %1 was police" }, { "^Order cancelled", "pop", "Order cancelled" },
	{ "^(.-) is coming to you: there is no waypoint", "pop", "%1 is coming to you" },
	{ "^Dealing is on, but everything", "box", "Everything in your stash is switched off (STASH on your phone)." },
	{ "^Dealing is on, but your stash is empty", "box", "Your stash is empty: break down an ounce in a drug lab first." },
	{ "^Dealing is on%. (%d+)", "pop", "Dealing on: %1 on your line" }, { "^Dealing is off", "pop", "Dealing off" },
	{ "[Nn]o longer posted up", "pop", "No longer posted up" },
	{ "^This is your corner: more", "pop", "Your corner: more customers" },
	{ "^Sold on your turf %(.-%): (%$%d+) more", "pop", "+%1, your turf" }, { "^Pure (.-): (%$%d+) more", "pop", "+%2, pure %1" },
	{ "^(.-) tax on that sale: (%$%d+)", "pop", "%1 tax: %2" },
	{ "^Mission on: your", "pop", "Orders called off for the mission" }, { "^Your (%d+) other orders are off", "pop", "Other orders are off" },
	{ "^The deal is off", "pop", "The deal is off" }, { "^That order was a set%-up%. It is off%. Loot them", "pop", "Set-up over. Loot them for drugs" },
	{ "^You found (.-) on the rival dealer", "pop", "His own stash: %1" }, { "^This rival dealer had nothing", "pop", "Nothing on him" },      -- FORK CHANGE
	{ "^That order was a set%-up", "pop", "That order was a set-up" },
	{ "^You walked off before the officer", "pop", "You lost the officer" },
	{ "^Stashed (.-) in the", "pop", "Stashed %1" }, { "^Took (.-) out of the", "pop", "Took %1" },
	{ "^Packed 1 g of (.-) into", "pop", "Packed 1 g of %1" },
	{ "^You broke down (.*)$", "pop" }, { "^Stretched: (.-) on you now, about (.-)%% pure", "pop", "%1, about %2%% pure" },
	{ "^You took your drugs back", "pop", "Got your drugs back" }, { "^You took your money back", "pop", "Got your money back" },
	{ "^You took back what you carried", "pop", "Got your things back" }, { "^The body had nothing of yours", "pop", "Nothing of yours on him" },
	{ "^You took your (.-) back off", "pop", "Got your %1 back" },
	{ "^You have (.-) on you%. How much goes", "drop" }, { "^(.-) stashed here%. How much do you take", "drop" },
	{ "^Drug lab removed", "pop", "Drug lab removed" }, { "^The Cooker is ", "drop" },
	{ "^Sending (%$%d+) to BuckMe: the app keeps (%$%d+) %((%d+)%%%)", "pop", "Sending %1 to BuckMe. App keeps %2 (%3%%)" },      -- FORK CHANGE
	{ "^(%$%d+) sent to BuckMe%. The app kept (%$%d+)", "pop", "%1 sent to BuckMe. App kept %2" },
	{ "^BuckMe keeps (%d+)%%", "pop", "BuckMe's cut: ON (%1%%)" }, { "^BuckMe takes no cut", "pop", "BuckMe's cut: OFF" },
	{ "^Sending (%$%d+) to BuckMe", "pop", "Sending %1 to BuckMe" }, { "^Sending to BuckMe: (%$%d+) to go", "pop", "BuckMe: %1 to go" },
	{ "^(%$%d+) sent to BuckMe", "pop", "%1 sent to BuckMe" }, { "^(%$%d+) went to BuckMe; the rest", "pop", "%1 sent. BuckMe took no more" },
	{ "^The route .- off%. It is still", "pop", "Route off" }, { "^The route .-is off", "pop", "Route off" }, { "^You are at the Plug: the route", "drop" },
	{ "^Route set to (.-)%. Ask", "pop", "Route set: %1" }, { "^Waypoint set", "pop", "Waypoint set" },
	{ "^The Cook is at his van, (.-)%. Route", "pop", "The Cook: %1" }, { "^The route to the Cook is off", "pop", "Route off" },
	{ "^(.-) is (%d+ m) away%. The route to its", "pop", "%1: %2" }, { "^(.-) is (%d+ m .-) of you: the house", "pop", "%1: %2" },
	{ "^You are in (.-)%. Set up drug labs", "pop", "You are in %1" },
	{ "^(.-) is yours %((.-) from BuckMe%)", "pop", "%1 is yours" },
	{ "^The Plug deals from this spot now", "pop", "The Plug deals here now" },
	{ "^The Cook: ", "sub" },
	{ "^Bought (.-) for (%$%d+)", "pop", "Bought %1, %2" }, { "^Fronted: (.-)%. You owe (.-) (%$%d+)", "pop", "%1. You owe %2 %3" },
	{ "^Paid (%$%d+): a crew works", "pop", "This corner is yours" }, { "^Paid (%$%d+)%. Three more", "pop", "Three more men here" },
	{ "^Paid (%$%d+)%. The crew has better", "pop", "The crew has better guns" }, { "^Paid (%$%d+)%. The crew wears", "pop", "The crew wears armour" },
	{ "^Paid (%$%d+): heat cleared", "pop", "Heat cleared. Lawyer paid" }, { "^Paid (%$%d+): he's your bodyguard%. (%$%d+) a day", "pop", "Bodyguard hired, %2 a day" },
	{ "^Paid your bodyguards? (%$%d+)", "pop", "Bodyguards paid: %1" },
	{ "^Paid (.-) (%$%d+)%. You still owe him (%$%d+)", "pop", "Paid %2. You owe %3" }, { "^Paid (.-) (%$%d+)%. You're square", "pop", "Paid %2. You're square with %1" },
	{ "^(.-)'s men went through your pockets: (%$%d+) gone%. You still owe him (%$%d+)", "pop", "His men took %2. You owe %3" },
	{ "^(.-)'s men went through your pockets: (%$%d+) gone", "pop", "His men took %2. You're square" },
	{ "^(.-)'s men hit your stash while you were out: (.*)$", "text", "%1's men hit the stash: %2", "Your people" },
	{ "^(.-)'s shooters got you and took .-%. (.*)%.$", "pop", "They took your drugs. %2" },
	{ "^(.-) You still owe (.-) (%$%d+)%.$", "pop", "You still owe %2 %3" }, { "^(.-) That covers what you owed (.-)%.$", "pop", "You're square with %2" },
	{ "^The corner is closed", "pop", "Corner closed" }, { "^The corner paid you (%$%d+)", "pop", "+%1 from the corner" },
	{ "^The crew took (.-)%. This corner holds (.-) now", "pop", "Dropped %1. Corner holds %2" },
	{ "Go to one to collect or to stock it", "pop" },
	{ "^He's rolling with you", "pop", "He's rolling with you" }, { "^He's off your turf", "pop", "Swapped out" }, { "^He is off your corner", "pop", "Swapped out" },
	{ "^Your bodyguards? .-off the clock", "pop", "Bodyguards off the clock" },
	{ "^You met (.-)%. He's on your map now%. He deals at night", "pop", "Met %1. Nights only" }, { "^You met (.-)%. He's on your map", "pop", "Met %1" },
	{ "^(.-) comes from (.-), (.-): (%$[%d,]+) a kilo", "pop", "%1: %4 a kilo" },
	{ "^Ordered (.-) from (.-) for (%$%d+)%. .-in about (.-)%.$", "pop", "Ordered %1. At the port in %4" },
	{ "^The package is in the boot", "pop", "In the boot. Drive it home" }, { "^Your car is gone: the package", "pop", "The package is in your hand" },
	{ "^You got the package to (.-): (.-) from", "pop", "Delivered: %2" }, { "^You took (.-) from .-tipped off", "pop", "Got %1. Lose the police" },
	{ "^You took (.-) from .-Get out", "pop", "Got %1. Get out of there" }, { "^You took (.-) from .-off the port", "pop", "Got %1" },
	{ "^Your car is wrecked, and the package", "pop", "The package burned with the car" }, { "^You went down with the package", "pop", "Package lost" },
	{ "^The police got you with the package", "pop", "Package lost" }, { "^You left your shipment at the port too long", "pop", "Shipment seized" },
	-- the lab
	{ "^The (.-) is moved: it stands", "pop", "%1 moved" }, { "^The (.-) stands there now", "pop", "%1 placed" }, { "^The (.-) is on the stove", "pop", "%1 on the stove" },
	{ "^The (.-) is not put down", "pop", "%1 not placed" }, { "^The (.-) stays where it was", "pop", "%1 not moved" },
	{ "^The (.-) is taken up", "pop", "%1 taken up" }, { "^Plant pot taken up", "pop", "Plant pot taken up" }, { "^Taken away", "pop", "Taken away" },
	{ "^(.-) cook hired: he turns out (.-) batch", "pop", "Cook hired: %2" }, { "^Grow room ready", "pop", "Grow room ready" }, { "^Another grower hired", "pop", "Another grower hired" },
	{ "^Collecting (.-) for", "pop", "Collecting %1" }, { "^Collected (.-)%.$", "pop", "Collected %1" },
	{ "^Your (.-) makes (.-) now", "pop", "Now making %2" }, { "^Your (.-) makes (.-)%. Waiting for you: (.-)%.$", "pop", "%2. Waiting: %3" },
	{ "^Your (.-) tends? (%d+) pots and ha%w+ (.-) for you", "pop", "%2 pots. Waiting: %3" },
	{ "^Your workers at this drug lab are on a break", "pop", "Workers on a break" }, { "^Your workers at this drug lab are back", "pop", "Back to work" },
	{ "^Your ([^:]-) is gone%.$", "pop", "%1 is gone" },
	{ "^Cooking (.-): stay at", "pop", "Cooking %1: stay close" }, { "^Cooking (.-): ready in (.-)%. You can", "pop", "%1: ready in %2" },
	{ "^Cooked: (.-) is in the stash", "pop", "Cooked %1" }, { "^(%u+) batch: (.-) is in the stash", "pop", "%1 batch: %2" },
	{ "(%S+ ?%S*) is ruined and the ingredients", "pop", "The batch is ruined" }, { "^You did not go to the (.-): no cook", "pop", "No cook. Nothing used up" },
	{ "^How pure: (.-)%. Everything", "pop", "%1" },
	{ "^([%a ]-): (.-) in your inventory", "pop", "%1: %2" }, { "^([%a ]-): (%d+ .-) is in the stash on you", "pop", "%1: %2" },
	{ "^Seed's in the dirt", "pop", "Planted. Give it a drink" }, { "^Seed planted", "pop", "Planted. Keep it watered" },
	{ "^It's had its drink", "pop", "Watered" }, { "^Watered%.", "pop", "Watered" }, { "^Fertiliser added", "pop", "Fertiliser added" },
	{ "^Harvested (.-) %(", "pop", "Harvested %1" }, { "^(.-)'?s? .- the lab%. (L%w+ .-)%.$", "pop" },
	{ "^You bag the (.-)%. It's not", "pop", "Bagged: %1" }, { "^No room left to lay the (.-) out", "pop", "%1 bagged as it is" },
	{ "Le[ta]v?e? %w+ .-dry%.$", "pop" }, { "Leave %w+ to s", "pop" }, { "^They took what was laid out", "text", nil, "The lab" },
	{ "^New number%. The ones", "pop", "New number" }, { "^New number", "pop", "New number. Start over" }, { "^(.-) got the new number", "pop", "%1 got the new number" },
	{ "^You have a truce with the (.-): (.-)%.$", "pop", "Truce with the %1: %2" }, { "^Deal%. The (.-) take their cut", "pop", "Deal with the %1. Sell freely" },
	{ "^You stopped paying the (.-)%.", "pop", "No longer paying the %1" },
	{ "^The (.-) are waiting on (.-), (%d+) more (days?)", "pop", "The %1 want %2, %3 %4 left" },
	{ "^The (.-) will take (.-)%. Bring it .-within (%d+) days", "pop", "Bring the %1 %2 within %3 days, on foot" },
	{ "^The (.-) took (.-): (%$%d+)%. You're their plug", "pop", "+%3 from the %1" },
	{ "^The tip: (.-), a (.-) dealer, works (.-) of here", "text", "%1, a %2 dealer, %3 of you. Put a gun on him. He won't be there long.", "Your tip" },
	{ "^You took (.-) off (.-)%.", "pop", "Took %1 off %2" }, { "^(.-), the dealer you had a tip on", "text", "%1 moved on.", "Your tip" },
	{ "^You hold (.-)%. Your people .-(%$%d+) extra", "pop", "You hold %1. +%2 today" }, { "^(.-) is (.-) turf, (.-), a red square", "pop", "%1: %3" },
	{ "^(.-) runs the (.-)%. He is on (.-):", "pop", "%1: %3" },
	{ "^(.-) works somewhere (.-) of you", "pop", "%1: somewhere %2 of you" }, { "^(.-) works (.-), (.-) of you, .-Not out right now", "pop", "%1: %2, not out now" },
	{ "^(.-) works (.-), (.-) of you", "pop", "%1: %2, %3 of you" },
	{ "^You cut (.-) off%. That money's gone", "pop", "You cut %1 off" },

	-- ---- How things stand: a pop-up, the heat bar or the app -------------------------------------------
	{ "^Heat: WARM", "pop", "Heat: WARM" }, { "^Heat: HOT", "pop", "Heat: HOT. Lie low" }, { "^Heat: BURNING", "pop", "Heat: BURNING. Stop dealing" },
	{ "^Heat: ", "drop" }, { "^Same corner again", "pop", "Same corner again: more heat" }, { "^Police nearby noticed", "pop", "Police noticed something" },
	{ "^Laying low", "pop", "Laying low" }, { "^Level up: (.-)%.", "pop", "Level up: %1" },
	{ "^(.-) found another plug", "pop", "%1 found another plug" }, { "^The Plug gave you (%d+) numbers", "pop", "%1 numbers from the Plug" },
	{ "^(%d+) regulars have your number", "pop", "%1 regulars on your line" }, { "^(.+) buys? off (.-) now%. .-lost your number", "pop", "%1: gone to %2" },
	{ "^(.-) is gone%. So is what you were owed", "pop", "%1 is gone, with your money" }, { "^(.-) ain't picking up%. Still owes", "pop", "%1 ain't picking up" },
	{ "^(.-) is running their mouth about you%. (.-) went cold", "pop", "%1 is talking. %2 went cold" },
	{ "^Word is the (.-) is back on the street", "pop", "The %1 is back on the street" },
	{ "^Your bodyguard is dead", "pop", "Bodyguard down" }, { "^Your bodyguards walked", "pop", "Your bodyguards walked: not paid" },
	{ "^(.-)'s shooters got you%.$", "drop" }, { "^(.-) trusts you more", "text", "You're good people. Prices come down for you from now on.", "%1" },
	{ "^The truce with the (.-) is over", "pop", "Truce over: the %1" }, { "^The (.-) have had nothing from you", "pop", "The %1: your pass is over" },
	{ "^The (.-) got their (%$%d+) for the day", "pop", "%2 to the %1" },
	{ "^You fought off", "pop", "You fought them off" }, { "^(.-) is yours%. The (.-) ", "pop", "%1 is yours" },
	{ "^The (.-) are back on (.-): the block", "pop", "%2 is back with the %1" }, { "^(.-): half the block buys", "pop", "%1: half the block is yours" },
	{ "^The (.-) have no turf left", "pop", "The %1 have no turf left" }, { "The (.-) keep (.-)%.$", "pop", "The %1 keep %2" },
	{ "^The (.-) let it go", "pop", "They let it go this time" }, { "^Your turf: (.-)%.$", "pop", "%1: your turf" },
	{ "^(.-), (.-) turf%. They have warned", "pop", "%2 turf. They warned you" }, { "^(.-), (.-) turf%. Sell here without", "pop", "%2 turf. Don't sell here" },
	{ "^(.-), (.-) turf%. You ", "pop", "%2 turf. You can sell here" }, { "^(.-), (.-) turf%. ?$", "pop", "%2 turf" },
	{ "^You got away from the (.-)%.", "pop", "You got away from the %1" }, { "^The (.-) on (.-) are down or gone", "pop", "%2 is clear for now" },
	{ "^The (.-) are pushing back onto (.-)%.$", "pop", "The %1 are pushing onto %2" },
	{ "^(.-) saw your crew working (.-) and moved on", "pop", "%1 moved off %2" }, { "^(.-) is off the block%. He won't", "pop", "%1 is off the block" },
	{ "^(.-) is dead%. Nobody else in uniform", "pop", "%1 is dead" }, { "^The police tore out", "text", nil, "The lab" },

	-- ---- News from your crews and workers: texts from them --------------------------------------------
	{ "^Protection money: your .-took (%$%d+)", "text", "We took %1 in protection today. Collect it in the app.", "Your crews" },
	{ "^Your corner crews made (%$%d+)", "text", "%1 more on your turf today.", "Your crews" },
	{ "^The police raided your corner (%d+): (.-) seized", "text", "Police hit us. %2 gone. We're back on it.", "Corner %1" },
	{ "^The police hit your corner (%d+) and found", "text", "Police came through. Found nothing.", "Corner %1" },
	{ "^The police raided your drug lab: everything", "text", "Police raided us. Everything stashed is gone.", "The lab" },
	{ "^The police raided your drug lab and found", "text", "Police raided us and found nothing. They'll ease off.", "The lab" },
	{ "^The police raided your drug lab", "text", "Police raided us.", "The lab" },
	{ "^The (.-) ran up on your corner (%d+): (.-) gone", "text", "%1 ran up on us. %3 gone. That's payback.", "Corner %2" },
	{ "^The (.-) shot at your crew on corner (%d+)", "text", "%1 shot at us. We're keeping our heads down a while.", "Corner %2" },
	{ "^The rival crew saw you on corner (%d+)", "text", "They saw you and backed off.", "Corner %1" },
	{ "^A rival crew ran your people off corner (%d+): (.-) gone", "text", "A rival crew ran us off. %2 gone. We're back on it now.", "Corner %1" },
	{ "^The (.-) took the corner back", "text", "The %1 took the corner back. What we held is theirs.", "Your crew" },
	{ "^Corner (%d+): rivals are circling", "text", "Rivals are circling. Show your face soon or the stock is gone.", "Corner %1" },
	{ "^Corner (%d+): \"(.*)\"$", "text", "%2", "Corner %1" }, { "^(Corner %d+): (.*)$", "text" },
	{ "^Your corner (%d+) is sold out: (%$%d+)", "text", "We're sold out. %2 waiting for you.", "Corner %1" },
	{ "^(.-) on corner (%d+) has been sitting", "text", "%1's been sitting on your money for days. He wants it gone.", "Corner %2" },
	{ "^(.-) got sloppy on corner (%d+)", "text", "%1's getting sloppy, serving anybody out in the open.", "Corner %2" },
	{ "^(.-) moved a little extra on corner (%d+)", "text", "%1 moved a little extra. It's in the count.", "Corner %2" },
	{ "^(.-) got picked up off corner (%d+)", "text", "%1 got picked up. We're slow without him. A lawyer gets him out.", "Corner %2" },
	{ "^(.-) from corner (%d+) is locked up", "box", nil },
	{ "^(.-) is out and back on the corner", "text", "I'm out, back on the corner. I won't forget who paid.", "%1" },
	{ "^(.-) is out and back at work", "text", "I'm out, back at work. I won't forget who paid.", "%1" },
	{ "^(.-) got picked up leaving the lab", "text", nil, "The lab" }, { "^(.-) hasn't had a day off", "text", nil, "The lab" },
	{ "cutting corners at the pots", "text", nil, "The lab" }, { "^(.-) is worn out%.", "text", nil, "The lab" },
	{ "^(.-) trimmed it tight", "text", nil, "The lab" }, { "^(.-) stayed on late", "text", nil, "The lab" },
	{ "^(.-) is on his own%. (.-) takes his place", "pop", "%2 takes %1's place" }, { "^The count on (.-)'s (.-) is light", "text", nil, "The lab" },
	{ "^Your (.-) is done: collect", "text", "The %1 is done. Come get it.", "The lab" },
	{ "^Your (.-) restocked: (%$%d+)", "drop" }, { "^Your (.-) stopped: BuckMe does not have (%$%d+)", "text", "I need %2 on BuckMe to restock. Stopped till then.", "Your %1" },
	{ "^Your (.-): (.-) waiting%. He stops", "text", "%2 waiting. I'm stopping till you collect.", "Your %1" },
	{ "^Your grower says (.*)$", "text", "%1", "Your grower" }, { "^A plant of yours is grown", "text", "One's ready to cut.", "The lab" },
	{ "^(%d+) plants of yours are grown", "text", "%1 are ready to cut.", "The lab" }, { "^Your plants have grown a stage", "text", "The plants want water.", "The lab" },
	{ "^Your man at the lab says (.*)$", "text", "%1", "The lab" },
	{ "^The (.-) kicked in the door of your (.-) while you were out[:%.] (.*)$", "text", "The %1 kicked in the door of your %2. %3", "Your people" },
	{ "^A car has been sitting across", "text", nil, "The lab" }, { "^The car across from your drug lab is gone", "text", nil, "The lab" },
	{ "^Your shipment from (.-) is at the port", "text", "Your shipment from %1 is in. Get it before it's seized: follow the route.", "The port" },
	{ "^Heads%-up: (.*)$", "text", "%1", "Your tip" },

	-- ---- People getting in touch: texts ----------------------------------------------------------------
	{ "^You were arrested, but your lawyer", "text", "I got it thrown out, you keep your drugs. Pay me again for the next time.", "Lawyer" },
	{ "^New day: the Plug has restocked", "text", "I restocked. Come see me.", "The Plug" },
	{ "^(.-) got your number from a friend", "text", "Got your number from a friend. You around?", "%1" },
	{ "^(.-): (my friend .-)%. %d+ on your line%.$", "text" },
	{ "^(.-) got tired of waiting%.$", "text", "Forget it. I'm not waiting anymore.", "%1" },
	{ "^He got tired of waiting and left", "text", "He got tired of waiting and left.", "A customer" }, { "^(.-) got tired of waiting and left", "text", "I waited. I'm gone.", "%1" },
	{ "^He didn't show%.$", "text", "He's not coming. I'll set it up again.", "A customer" }, { "^(.-) didn't show%.$", "text", "Can't make it. Not today.", "%1" },
	{ "^(.-) wants (%d+) grams of something%. (.*)$", "text", "%2 grams of something. %3", "%1" },
	{ "^.-: (.-)%. A marker is on your map where he is", "text", "Heard about a plug: %1. Marked him on your map.", "A customer" },
	{ "^Word from the blocks: (.*)$", "text", "%1", "The blocks" },
	{ "^Word is (.-) told them about (.-)%.$", "text", "Word is %1 told them about %2.", "A customer" },
	{ "^(.-) got caught, and he gave you up", "text", "%1 got caught and gave you up. They know your name.", "A customer" },
	{ "^(.-)'s phone is off%. He's drying out", "pop", "%1's phone is off" },
	{ "^(.-) is burned%. Call him", "text", "%1 is burned. Dry him out, cut him off, or leave it and hope.", "A customer" },

	-- ---- Why it did not work: the box, short ----------------------------------------------------------------
	{ "^(.-) said (.-)%.$", "pop", "%1 said %2" }, -- (also "X said Friday. Give it time.")
	{ "^You have nothing loose on you", "box" },
	{ "^Drug labs only go in a trap house", "box", "Drug labs only go in a trap house of yours (dollar signs on the map)." },
	{ "^Hold the left trigger on (.-) and press", "box", "Hold the left trigger on %1 and press Triangle / Y." },
	{ "^You no longer have (.-) in the stash", "box", "You no longer have %1." },
	{ "^Your front seat is taken", "box", "Your front seat is taken: walk up to him." },
	{ "^(.-) is not getting in", "box", "He's not getting in: walk up to him." }, { "^(.-) waits .-: get out and walk over", "box", "Get out and walk over to %1." },
	{ "^Get out and walk up to", "box" }, { "^Not there yet: (.-) is (.-)%.$", "box", "%1 is %2." }, { "^(.-) is not with you yet", "box" }, { "^(.-) is still getting in", "box" },
	{ "^Get out of the car: people", "box", "Get out of the car first." },
	{ "^You're out: nobody comes", "box", "You're out. Nobody comes up to you till you have more." },      -- FORK CHANGE
	{ "^All you have left is switched off", "box", "What you have left is switched off (STASH). Nobody comes up to you." },
	{ "^Police close by: nobody", "box", "Nobody comes up to you with police in sight." },
	{ "^Get your drugs back off the robbers", "box", "Get your drugs back off the robbers first." },
	{ "^No sample to offer", "box", "No loose grams to offer." }, { "^Greet them first", "box", "Greet them first (Triangle / Y, or F)." },
	{ "^No deal: the game would not give you a stash bag", "box", "No deal: no room for a stash bag." },
	{ "^No front on .-no room", "box", "No room to carry that much." }, { "^No deal on .-no room", "box", "No room to carry that much." },
	{ "^No deal: BuckMe does not have (%$%d+)", "box", "BuckMe does not have %1." }, { "^No deal: you need (%$%d+)", "box", "You need %1 in cash." },
	{ "^The lawyer is already paid", "box", "The lawyer is already paid." }, { "^The lawyer can do nothing", "box", "Lose the police first." },
	{ "^More corners are taken", "box", "Kill a rival crew and its corner is yours." }, { "^Too close to a corner", "box", "Too close to a corner of yours." },
	{ "^Close this corner%?", "box", "Close this corner? Pick it again to close." }, { "^Go and see (.-) to pay", "box", "Go and see %1 to pay him." },
	{ "^(.-) from corner", "box" }, { "^(.-) is .-%. Take it like this and they'll know", "box", "It isn't right yet. Pick it again to take it anyway." },
	{ "^(.-) ain't picking up%. Pick", "box", "%1 ain't picking up. Pick the name again to cut them off." },
	{ "^You just switched numbers", "box" }, { "^Nobody is watching this number", "box" },
	{ "^To cook (.-) you need .-Missing: (.-)%.$", "box", "Missing for %1: %2." }, { "^One cook at a time: the (.-) is done", "box", "Collect the %1 first." },
	{ "^One cook at a time", "box", "One cook at a time." }, { "^Could not take the (.-) out of your inventory", "box", "Could not use the %1: no cook." },
	{ "^You need (.-) on you to stretch it", "box", "You need %1 to stretch it, in loose grams." }, { "^You carry nothing that can be stretched", "box", "You carry nothing that can be stretched." },
	{ "^Your (.-) is stepped on enough", "box", "Your %1 is stepped on enough already." },
	{ "^Your (.-) makes (.-)%. Collect his (.-) first", "box", "Collect his %3 first." }, { "^Set up the (.-) %w+.- first %(", "box", "Set up the %1 here first." },
	{ "^You have no (.-)%. The Cook sells", "box", "You have no %1. The Cook sells them." }, { "^You have no (.-) yet%. The Cook sells", "box", "You have no %1 yet. The Cook sells it." },
	{ "^Walk into a trap house", "box", "Walk into a trap house for sale (dollar signs on the map)." },
	{ "^The (.-) want blood", "box", "Buy a truce with the %1 first." }, { "^The (.-) want (.-)%. You carry", "box" },
	{ "^The (.-) don't know your name", "box", "The %1 don't know your name yet." }, { "^The (.-) don't buy from small", "box", "The %1 don't buy from small-time." },
	{ "^Nobody will hold a corner", "box", "Nobody will hold a corner for you yet." }, { "^Nobody is dealing around here", "box" },
	{ "^You have (.-)%.?$", "box" }, { "^You are not carrying", "box" }, { "^You can only do that", "box" }, { "^You don't", "box" }, { "^You already", "box" },
	{ "^Could not", "box" }, { "^Still ", "box" }, { "^Counting your cash", "box" }, { "^Not ", "box" }, { "^No ", "box" }, { "^Nobody", "box" }, { "^Nothing", "box" },
	{ "^There is only", "box" }, { "^Get ", "box" }, { "^Go ", "box" }, { "^Put ", "box" }, { "^Stand ", "box" }, { "^Step ", "box" }, { "^Collect ", "box" },
	{ "^Make ", "box" }, { "^Stopped after", "box" }, { "^The game would not", "box" }, { "^The payment did not", "box" }, { "^The cash did not", "box" },
	{ "^Your .- has nothing for you yet", "box" }, { "^This ", "box" }, { "^Cooking is done", "box" }, { "^Plant pots go", "box" }, { "^The pot cannot", "box" },
	{ "^The gear is set up", "box" }, { "^The Plug always", "box" }, { "^The (.-) hold no block", "box" }, { "^He's holding something", "box" },
	{ "isn't out yet", "box" }, { "no smaller size", "box" }, { "^Swapping a man", "box" }, { "^Take the package", "box" }, { "^The package has to ride", "box", "The package has to ride in the boot." },
	{ "^Lose the police", "box" }, { "^Tutorial ", "box" },
}
M.RULES = RULES

-- What a customer says as he takes it from you (lib\drug_loyalty.luau) and the cop as you pay him
-- (drug_badge.luau): the same "Name: words" as a text, but he is standing there.
local FACE = {}
for _, s in {
	"about time.", "finally. thought you forgot about me.", "aight. better.", "it's all there. count it if you want.",
	"we good? aight. I was never here.", "good looking out.", "appreciate it. I'll hit you again.", "always on time.",
	"easy as ever.", "you never miss.", "don't even need to check it.", "my guy.", "love, fam.",
	"aight. we talking again.", "aight. we good again.", "that's what's up. keeping this number.",
	"you my guy now. not calling nobody else.", "we been doing this a minute. you solid.", "you family at this point.",
	"Good. We're square.", "All there. Drive safe.", "cash huh. ok. fine", "alright. thats good. thats good", "just cash? ... ok",
	"yeah ok. u got nothing else on u?", "cash dont help me tonight. thanks tho", "ok. ok. go", "That works too. Better, even.",
	"Now you're talking.", "oh thats good. ur good people", "yeah. yeah thats the stuff", "finally. finally",
	"good looking out. Friday.", "I won't forget this. Friday, my word.",
	"ur the only one who gets it", "thank you. thank you. go before somebody sees", "i just need to get through today",
} do
	FACE[s] = true
end

local TAG = "drug_say: "
local C = M.CONFIG
local function log(text)
	pcall(vise.log, TAG .. text)
end
local function fill(words, caught)
	return (string.gsub(words, "%%([%d%%])", function(d)
		if d == "%" then
			return "%"
		end
		return tostring(caught[tonumber(d)] or "")
	end))
end
local function up(s)
	return string.upper(string.sub(s, 1, 1)) .. string.sub(s, 2)
end
local function split(text)
	local who, words = string.match(text, "^([^:\"]+): (.+)$")
	if who ~= nil and #who <= 28 and not string.find((string.gsub(who, " %u%.$", "")), "[%.%$,]") then
		return who, words
	end
	return nil, text
end

-- text -> { place, words, who, tip = its name, after = the pop-up beside it / from the second time on }
function M.sort(text)
	local who, words = split(text)
	if who ~= nil and FACE[words] then
		return { "sub", up(words), who }
	end
	for i, r in RULES do
		local caught = { string.match(text, r[1]) }
		if #caught > 0 then
			local place, out = r[2], r[3] and fill(r[3], caught) or text
			local s = { place, out, nil, rule = i, after = r[5] and up(fill(r[5], caught)) }
			if place == "once" then
				s.tip = r[4]
			elseif place == "text" or place == "sub" then
				if r[4] ~= nil then
					s[3] = fill(r[4], caught)
				else
					s[3], s[2] = split(text)
				end
			end
			if r[3] ~= nil or place == "text" or place == "sub" then
				s[2] = up(s[2])
			end
			return s
		end
	end
	if who ~= nil then
		return { "text", up(words), who }
	end
	return { "box", text, new = true }
end

-- ---- Showing them ---------------------------------------------------------------------------------
local inbox = {}                                   -- what came since the last tick
local wait = { pop = {}, text = {}, sub = {} }
local free = { pop = 0, text = 0, sub = 0 }
local now = 0
local seen = nil                                   -- tips shown already: name -> true
local contacts = {}                                -- name -> his row in the phone's contacts
local H = nil                                      -- drug_ui.luau's: box(text), get(key), set(key, value)

pcall(vise.events.on, "drug_contact", function(s)
	local who, id = string.match(tostring(s), "^(.+)|(%d+)$")
	if who ~= nil then
		contacts[who] = tonumber(id)
	end
end)
pcall(vise.events.emit, "drug_contact_ask", "")

local function tips_load()
	seen = {}
	local ok, s = pcall(H.get, "tips_seen")
	for name in string.gmatch(ok and type(s) == "string" and s or "", "[%w_]+") do
		seen[name] = true
	end
end
local function tips_save()
	local t = {}
	for name in seen do
		table.insert(t, name)
	end
	table.sort(t)
	pcall(H.set, "tips_seen", table.concat(t, ","))
end
pcall(vise.events.on, "drug_cmd", function(text)
	if text == "t|tut" and H ~= nil then
		seen = {}
		tips_save()
	end
end)

local function cstr(text)
	local b = buffer.create(#text + 1)
	buffer.writestring(b, 0, text)
	return b
end
local SHOW = {}
-- First choice for news and texts: drug_ui.luau's own box on the left (lib\drug_callbox.luau). True when it listens.
local function left(who, words)
	local ok, heard = pcall(vise.events.emit, "drug_box_note", who .. "|" .. words)
	return ok and type(heard) == "number" and heard > 0
end
function SHOW.pop(m)
	if left("", m[2]) then
		return true, 0.3
	end
	local ok, id, why = pcall(vise.gameui.notice, C.pop_kind, "", m[2], nil, math.clamp(2.5 + #m[2] / 14, 3, 7))
	if ok and type(id) == "number" then
		return true, C.pop_gap
	end
	return false, 0, ok and why or id
end
function SHOW.sub(m)
	local words = (m[3] ~= nil and m[3] ~= "") and (m[3] .. ": " .. m[2]) or m[2]
	local secs = math.clamp(1.6 + #words / 15, 2, 8)
	if type(vise.subtitle) ~= "table" then
		return false, 0, "no subtitles in this VISE"
	end
	local ok, did, why = pcall(vise.subtitle.show, words, math.floor(secs * 1000))
	if ok and did ~= false then
		return true, secs
	end
	return false, 0, ok and why or did
end
-- The game's own bubble, as drug_calls.luau does it; kept in Messages when he is a contact.
function SHOW.text(m)
	local who, words = m[3], string.sub(m[2], 1, 240)
	local id = contacts[who] or vise.joaat(who)
	local ok, shown = true, left(who, words) and 1 or 0
	if shown == 0 then
		ok, shown = pcall(vise.native.call, "VISE::_PHONE_NOTIFY", "u32,buf,buf,buf,u32,u64,u32->u32",
		id, cstr(who), cstr(who), cstr(words), 1, 0, C.text_ms)
	end
	if not (ok and type(shown) == "number" and shown > 0) then
		return false, 0, shown
	end
	if contacts[who] ~= nil then
		pcall(vise.native.call, "VISE::_SMS_SEND", "u32,buf,i32,u32->u32", id, cstr(words), 0, 0)
	end
	if C.text_sound and type(vise.audio) == "table" then
		pcall(vise.audio.play, C.text_sound)
	end
	return true, C.text_gap
end

-- h: { box = function(text) puts it in the help box, get / set = the saves }
function M.init(h)
	H = h
	tips_load()
	log("loaded: " .. #RULES .. " rules")
	return M
end
-- A message. (Called from an event: only noted here, shown from step.) False: put it in the box yourself.
function M.take(text)
	if not C.on or H == nil or type(text) ~= "string" or text == "" then
		return false
	end
	table.insert(inbox, text)
	return true
end
local function put(place, m)
	local list = wait[place]
	if #list >= C.waiting[place] then
		log("left out, too many at once: " .. table.remove(list, 1)[2])
	end
	table.insert(list, m)
end
local function route(text)
	local m = M.sort(text)
	m.raw = text
	local place = m[1]
	if m.new then
		log("no rule, shown in the box: " .. text)
	end
	if place == "once" then
		if not seen[m.tip] then
			seen[m.tip] = true
			tips_save()
			H.box(m[2])
		elseif m.after ~= nil then
			put("pop", { "pop", m.after, raw = text })
		end
	elseif place == "box" then
		H.box(m[2])
	elseif place ~= "drop" then
		if place == "text" and m[3] ~= nil and m[3] ~= "" then      -- kept on the TRAP app's page TEXTS (lib\drug_inbox.luau)
			pcall(vise.events.emit, "drug_inbox", { who = m[3], words = m[2] })
		end
		put(place, m)
		if m.after ~= nil then
			put("pop", { "pop", m.after, raw = m.after })
		end
	end
end
-- Every tick. native: the game's own notices answer.
function M.step(dt, native)
	now += dt
	if #inbox > 0 then
		local list = inbox
		inbox = {}
		for _, text in list do
			local ok, e = true, nil
			if native then
				ok, e = pcall(route, text)
			end
			if not native or not ok then
				if e ~= nil then
					log("sorting failed: " .. tostring(e))
				end
				H.box(text)
			end
		end
	end
	for place, list in wait do
		if #list > 0 and now >= free[place] then
			local m = table.remove(list, 1)
			local ok, did, secs, why = pcall(SHOW[place], m)
			if ok and did == true then
				free[place] = now + secs
			else
				log(place .. " refused (" .. tostring(ok and why or did) .. "), shown in the box: " .. m.raw)
				H.box(m.raw)
			end
		end
	end
end

return M
