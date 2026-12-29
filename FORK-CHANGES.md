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
- **People who refuse a sample say so out loud**, in the game's own voices. (`lib/drug_voice.luau`)
- Officers are never offered a sample, and the offer shows from 4 m instead of 10 m.
- Gang street deals are set up in alleys and quiet corners, off the road and out of your sight.

## Police and heat

- **Officers who see a sale react**: one star and extra heat if they saw it, a little heat if a
  patrol car passes further off.
- While posted up, selling again on the same corner adds less heat, but heat also cools slower.
- The heat bar is shown on screen only while you are posted up or have an order under way.

## The phone

- **The Plug calls you**, with a voice, a call card and subtitles. Miss or ignore the call and it
  comes as a text. (`drug_calls.luau`, `lib/drug_plugcall.luau`)
- **A sixth page in TRAP, TEXTS**, keeps the texts people sent you. (`lib/drug_inbox.luau`)
- The phone's screen surface is kept instead of freed, so the lock screen no longer shows over TRAP
  when another mod's phone app uses the same surface.

## Fewer messages in the help box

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

## Fixes

- **Wallet** (`plugin/drug_inv.c`): with two cash stacks under the wallet slot, a purchase could
  charge the one the game does not count, so money was missing while the mod still said you had too
  little. It now charges the stack the game counts.
- **Jason's House**: the Cooker goes on his actual stove.

## What has been tested

Seen working in the game: the handshake, the spoken refusals, and the Plug's first call. The
rest was mostly tested outside the game only, the crooked cop above all: past his introduction, he has
not been seen in play. The changes were played inside a personal setup that also has other mods; this
cleaned-up copy has not itself been run in the game.

## Trying it

With VICEHUSTLING 1.7.1 installed and the game closed, keep a copy of your `scripts` folder, then
copy the contents of `scripts` here over it. The wallet fix needs `plugin/drug_inv.c` built with
`plugin/build.bat`; everything else works with the plugin from the 1.7.1 release.

## Sounds and pictures

- The Plug's calls (`drug_sounds/plug_*.wav`) are AI speech made with ElevenLabs (elevenlabs.io),
  voice "Michael Warfield - Mature" from its library. The lines were written for this fork.
- `drug_call_plug.png` is made from sylvester's own Plug picture. The other new pictures
  (`drug_call_*.png`, `drug_badge_contact.png`) were drawn for this fork;
  the call card is modelled on the game's own incoming-call popup.
