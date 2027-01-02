# VICEHUSTLING: what this fork changes

This is an unofficial fork of **VICEHUSTLING 1.7.1 by sylvester**
(https://github.com/Sylvester404/VICEHUSTLING). The mod, its idea and nearly all of its code are
sylvester's. It is shared under the same licence, Creative Commons Attribution-NonCommercial 4.0
(https://creativecommons.org/licenses/by-nc/4.0/): keep the credit, say what you changed, no
commercial use. sylvester has not reviewed or endorsed it.

Changed places in the scripts are marked `FORK CHANGE`, new files start with `FORK ADDITION`.
The changes were written with the help of Claude (AI).

## Customers and sales

- **Posted up, real passers-by come over.** The game's own people around you walk up, instead of
  customers being made nearby. A busy street brings more of them, an empty one hardly any, and
  nobody comes while an officer is close and in sight. (`lib/drug_street.luau`)
- If that file is missing, customers are made as before, but 45 to 75 m off, off the road, out of
  your sight, 25 to 90 seconds apart, and they walk instead of jog. (`lib/drug_unseen.luau`)
- **A handshake for sales on foot and samples**, with the game's own two-person greeting. If it
  cannot be played, your hand-over with items is used. (`lib/drug_shake.luau`)
- **Customers who text or call look like the people of the area** you meet them in. The people around
  you are remembered by area as you play. This needs The Contractor installed too, for its list of
  story characters to leave out; without it the original looks are used. (`lib/drug_locals.luau`)
- **Customers are the same people every time, and live where you met them.** Each name keeps one look,
  the one of the person you sold or gave a sample to. They text you wherever you are, but the meet is in their
  own area ("Meet me in Port Gellhorn."), at a different place each time, never right beside you, and a long
  drive gets more time. Someone you sell to while posted up may save your number: more often in an area where
  you have nobody yet, and with a drug that person or that area likes. (`lib/drug_regulars.luau`; `on = false`
  at its top brings back the old way)
- One sample button: it hands over what that person likes, else what the area goes for, else what you have most
  of. Offering samples to a gang's own men makes that gang angrier.
- Now and then a text asks to meet right beside a gang's ground, named in the text. About a third of those are a
  set-up. It happens where a gang holds a block near that customer's home.
- **People who refuse a sample say so out loud**, in the game's own voices. (`lib/drug_voice.luau`)
- Officers are never offered a sample, and the offer shows from 2.5 m instead of 10 m.
- With The Contractor installed too, the story's characters are not offered samples (its list of them is used, and is not included here).
- Gang street deals are set up in alleys and quiet corners, off the road and out of your sight.
- **Customers say something as they reach you**, in the game's own voices. (`lib/drug_hail.luau`)
- **A fist bump and a second handshake** sometimes replace the first one, when you and the customer
  are a man and a woman of about the same height.
- **Customers come by car too.** While you are posted up, a car may drive up to you: the mod makes a car and
  a driver out of your sight, as the traffic of that area has them, and he drives to the curb by you, or to where
  you stand when there is no road. The front windows go down, you step to the window and sell through it, and he
  drives on. Where no car can be made, a car of the traffic is sent over, or a passing one pulls over.
  (`lib/drug_driveup.luau`; `share` at its top is how many of 100 customers come by car, `on = false` none)
- **Now and then a walk-up customer robs you.** Stand still and he takes what he came for and some
  cash, put a gun on him and he may back down, or fight. Put him down within 3 minutes and loot him
  to get it back. Strangers, night and poor areas make it likelier; the most is 15 in 100. (`lib/drug_stickup.luau`)
- **Rival dealers from a set-up can be looted.** Most carry a small random amount of drugs, of the kinds
  common in that area, and it goes into your stash. The area lists come from player guides, not from
  the game's files. (`lib/drug_rivals.luau`)
- For 5 seconds after a sale the customer takes no notice of you, then walks on. Before, some turned
  on you for standing close.
- When you run out while posted up, a message says so, once.
- Small orders are texted while you are posted up too, not only big ones.
- When a customer gets into your car, a box says what to press, X sells as well, and the bag goes
  into the hand of the person in that seat.
- Dealing and posting up carry on when a script is reloaded while the game runs.

## Police and heat

- **Who calls the police after refusing a sample depends on the place.** Rich areas call more, rough
  ones less, and people keep quiet where one of the game's gangs is strong. (`lib/drug_area.luau`)
- Street deals near you use the gang that runs that area.
- **Gang turf outside Vice City.** The turf map has blocks in Port Gellhorn (three, held by Kolt & Associates) and
  seven more in Hamlet, Ambrosia, Big Pine and further north, each with its own men standing about in groups. The
  game's own gang people on such a block count like the block's men when you put them down. A save keeps its
  turf when the map grows. Phone meets stay off a gang's block unless you sell there with that gang's leave.
  (`lib/drug_turf.luau`)
- **Officers who see a sale react**: one star and extra heat if they saw it, a little heat if a
  patrol car passes further off. Only an officer who can see you counts, not the game's own "police
  aware of you".
- **Someone calls the police on a sale only if a bystander could see it.** Heat still sets how likely.
- While posted up, selling again on the same corner adds less heat, but heat also cools slower.
- The heat bar is shown on screen only while you are posted up or have an order under way.

## The phone

- **The Plug calls you**, with a voice, a call card and subtitles. Miss or ignore the call and it
  comes as a text. (`drug_calls.luau`, `lib/drug_plugcall.luau`)
- **A sixth page in TRAP, TEXTS**, keeps the texts people sent you. (`lib/drug_inbox.luau`)
- The phone's screen surface is kept instead of freed, so the lock screen no longer shows over TRAP
  when another mod's phone app uses the same surface.

## Fewer messages in the help box

- **One box on the left**, under the heat bar, shows calls, customers' orders with their buttons,
  texts and news. It replaces the game's small card, pop-ups and help box for this mod, because long
  texts were cut off there. Without the file, those are used as before. (`lib/drug_callbox.luau`)
- Each message is sorted into a pop-up, a text, a subtitle or the help box, and some tips show only
  once. All the rules are in one table. (`lib/drug_say.luau`)
- Tutorial tips show when the TRAP app is open, without reminders in between.
- Fix: a drug item already in your pockets no longer counts as having bought from the Plug, which
  made the tutorial skip ahead.

## New: a crooked cop

- From Weight mover, a loyal customer can introduce you to a cop with a habit. Pay him in cash or
  product and he can warn you about raids and undercovers, stall a raid, bury a snitch's statement
  or call off a chase. His habit is the risk. (`drug_badge.luau`, `lib/drug_badge_help.luau`, small
  hooks in `lib/drug_raids.luau` and `lib/drug_snitch.luau`)

## Set-ups by a hidden crew

- **A texted order can be a set-up by the local gang.** Two or three of that area's gang wait out of the way
  while the customer stalls, then walk over and the guns come out. Nothing is taken from a distance: one of
  them has to land a blow on you, or you die. (`lib/drug_setup.luau`)
- Hit one of them, shoot or draw a gun and all of them attack. Put down the one who took your things, marked
  in red, and loot him to get everything back.
- The customer who set you up runs. Catch him and he pays you off; he is fast, so that is rare.
- Honest customers sometimes stall too, bring a friend or move the meet, so none of it is proof.
- Orders of a pound or more and trusted customers are never a set-up. `on = false` at the top of the file
  brings back the original trap.
- **Robbers and customers speak**, with recorded lines played from where they stand. The voices are optional:
  with the [voice pack](https://github.com/raiden0488/VICEHUSTLING_Uprades/tree/setup-voices) (468 files, a 51 MB
  download kept on its own branch) you hear them, and without it the same lines are shown as subtitles, one at a time. `text = true` at the top
  of the file shows the subtitles with the voices too. (`lib/drug_voices.luau`, `lib/drug_voice_text.luau`)

## BuckMe takes a cut

- **BuckMe keeps 10% of the cash you send it.** This is on by default and **can be turned off**: use the
  "BuckMe's cut" row in TRAP, below "Cash to BuckMe". Your choice is saved. The percentage is `buckme_cut` in `drug_dropoff.luau`.

## Fixes

- **Half Brick Cocaine and Skimmed Brick of Cocaine** can be broken down too, 15 g and 28 g each.
- **Wallet** (`plugin/drug_inv.c`): with two cash stacks under the wallet slot, a purchase could
  charge the one the game does not count, so money was missing while the mod still said you had too
  little. It now charges the stack the game counts.
- **Jason's House**: the Cooker goes on his actual stove.

## What has been tested

Each change also has a branch of its own. What a branch has to pass, and how far each one is, is in
[TESTING.md](TESTING.md).

**Seen working in the game**

- The handshake, the spoken refusals and the lines customers say as they walk up
- The quiet seconds after a sale
- Police calls by area after a refused sample
- Dealing carrying on after a script reload
- A sale in your own car
- The box on the left
- Looting rival dealers for drugs
- Gang street deals in alleys, out of sight (from the log)
- A customer who drives up in a car the mod made, and the sale at his window
- Customers who keep one look and one home area, with meets at different places there
- A gang block in Port Gellhorn: its men in groups, the turf warning text, a phone meet kept off the block
- The robbers' and customers' lines as subtitles, for playing without the voice pack
- Set-ups by a hidden crew: the robbery, fighting back, looting your things back, and honest customers who stall,
  bring a friend or move the meet
- The Plug's first call

**Not fully tested** (only tried outside the game so far)

- A robbery by a walk-up customer, and looting him to get your things back
- A sale at a driver's window (a driver has pulled over and stopped)
- X to sell in your car
- Police reacting to a sale only when somebody saw it
- No samples for story characters
- Breaking down half and skimmed bricks
- Customers who look like the area
- BuckMe's cut
- The message when you run out
- The crooked cop past his introduction
- Catching the customer who set you up (simulator only)
- The gang blocks outside Port Gellhorn, the game's own gang people counting on a block, a save kept when the
  map grows (simulator only)
- How often strangers save your number, and the anger of a gang whose men are offered samples

The changes were played inside a personal setup that also has other mods, with other buttons; this
cleaned-up copy keeps sylvester's buttons and has not itself been run in the game.

## Trying it

With VICEHUSTLING 1.7.1 installed and the game closed, keep a copy of your `scripts` folder, then
copy the contents of `scripts` here over it. The wallet fix needs `plugin/drug_inv.c` built with
`plugin/build.bat`; everything else works with the plugin from the 1.7.1 release.

## Sounds and pictures

- The Plug's calls (`drug_sounds/plug_*.wav`) are AI speech made with ElevenLabs (elevenlabs.io),
  voice "Michael Warfield - Mature" from its library. The lines were written for this fork.
- The robbers' and customers' lines for the set-ups are AI speech made with ElevenLabs too.
- `drug_call_plug.png` is made from sylvester's own Plug picture. The other new pictures
  (`drug_call_*.png`, `drug_badge_contact.png`) were drawn for this fork;
  the call card is modelled on the game's own incoming-call popup.
