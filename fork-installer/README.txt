VICEHUSTLING fork - easy install
================================

This is a fork of sylvester's VICEHUSTLING (https://github.com/Sylvester404/VICEHUSTLING) with changes
of our own. It is not sylvester's release, and it goes ON TOP of it. What is different: FORK-CHANGES.md.
The fork: https://github.com/raiden0488/VICEHUSTLING_Uprades

Two downloads, the same but for the voices:
  VICEHUSTLING-fork-installer          robbers' and customers' lines are shown as subtitles
  VICEHUSTLING-fork-installer-voices   it asks "Install the voices too?" (468 sound files, about 60 MB)

To install
  1. Install sylvester's VICEHUSTLING 1.7.1 first, with its own Install.bat, and see that it runs.
  2. Close the game.
  3. Unpack this zip (right-click, Extract All) and double-click Install-Fork.bat.
     It finds the game's folder, or asks for it: the folder that holds "scripts" and "plugins".
  4. With the voices download it asks whether to install the voices. Y or N, both work.

What it does
  - It checks that VICEHUSTLING 1.7.1 is there, and says so when what it finds is something else.
  - It copies the fork's scripts, pictures and sounds into the scripts folder.
  - Every file of 1.7.1 that it replaces is kept first, in vicehustling-fork-backup\original
    (in the game's folder), with a list of what was replaced and what is new.
  - It does not touch your saves (scripts\.data), vise.ini, or the helper plugin.
  Running it again is fine: it puts the files in again, and with the voices download you can add the
  voices, or answer N to take them out again.

To undo
  Close the game and double-click Uninstall-Fork.bat. The files of 1.7.1 are put back, the fork's own
  files and the voices are removed. Your saves stay. (A save made with the fork then goes on with
  1.7.1; that way round has not been tried much.)

What you do not get this way
  The fork has one fix inside the helper plugin (drug-inv.asi): when your cash sits in two stacks in
  the wallet, 1.7.1 can charge the wrong one and say "you need $150 in cash" although you have it.
  This installer uses the plugin that comes with 1.7.1, so that fix is not included. Its source is in
  the fork (source/plugin/drug_inv.c) for whoever wants to build it. Everything else works with the
  plugin of 1.7.1.

How far it is tested
  The installer was tried on a made-up game folder built from the real 1.7.1 download (install, again,
  voices on and off, undo), with PowerShell 7. It has not yet been run on a Windows PC by a person.
  The fork is played on VISE 1.2.5; on an older VISE some of its additions stay silent.

Voices
  The recorded lines are AI speech made with ElevenLabs. They are optional.

Licence: CC BY-NC 4.0, as VICEHUSTLING itself (LICENSE.txt). Credit for the mod: sylvester.
