VICEHUSTLING 1.7.1 - source code
================================
Everything release 1.7.1 is built from. No built files are in here: drug-inv.asi and
ViseLoader.dll come out of the two build.bat files, and the downloads on the release page
have them ready-made.

WHAT IS WHERE
-------------
  scripts\              the mod itself: VISE Luau scripts, their own source. They go into
                        the game's scripts folder as they are (bin\scripts on CNF).
    drug_dealer.luau     the drug lab, your stash, heat, the test menu
    drug_orders.luau     customers' texts and calls, your line, your dealer level
    drug_dropoff.luau    the drop-off and the sale, cash put aside, BuckMe
    drug_plug.luau       the Plug, corners, crews, bodyguards, raids, the lawyer
    drug_menu.luau       the TRAP phone app
    drug_ui.luau         messages, texts, map markers and their names, the tutorial
    drug_cook.luau       cooking, the Cook, the cook gear, workers
    drug_grow.luau       growing weed, grow rooms, growers
    drug_trap.luau       trap houses (buying, doors, locks, the drug lab on the cooker,
                         keeping people out) and Cookers in home kitchens
    drug_tile.luau       the TRAP icon on the phone's home screen
    drug_phone.luau      the Plug as a phone contact, the wallpaper
    drug_streets.luau    a gang's people on the street in its turf
    drug_plugs.luau      the plugs you find, their rumours and guards, imports through the port
    lib\drug_turf.luau   the gangs: blocks, pull, wars, bosses, dealer tips
    lib\drug_spot.luau   where customers meet you
    lib\drug_doors.luau  the game's door models, so drug_trap knows a door when it sees one
    lib\drug_pack.luau   the hand-over: the package, the cash and the clips at a sale, a sample
                         and a buy from a plug
    lib\drug_map.luau    the pause map's filter row and marker styles, the story-mission check
    drug_*.png, drug_sounds\   the pictures and sounds the scripts load
  plugin\               the helper plugin, drug-inv.asi (C), version 0.59.0
    drug_inv.c           all of it
    drug_inputs.h        the game's control names it holds while a list is open
    gen_inputs.py        writes drug_inputs.h (needs the game's exe and the native list)
    build.bat            builds drug-inv.asi
  loader\               ViseLoader.dll (C): starts VISE when another loader took its place
    ViseLoader.c, build.bat
  installer\            Install.bat and Uninstall.bat, and tools\install.ps1, the plain
                        PowerShell script Install.bat runs. To use them, put a folder
                        bin\ beside them with scripts\ and plugins\drug-inv.asi in it.
  docs\                 README.txt (the player's guide) and DETAILS.txt (every rule and number)
  CHANGELOG.txt         what changed in each version

BUILDING
--------
Needs Visual Studio 2022 Build Tools (C++, x64). Double-click plugin\build.bat: it makes
plugin\drug-inv.asi, which goes into the game's plugins\ folder (bin\plugins on CNF).
loader\build.bat makes ViseLoader.dll the same way (it goes into mods\). The scripts need
no building. The plugin is made for game build 1.0.2.1 only: it calls the game's code at
fixed places.

LICENCE
-------
CC BY-NC 4.0, see LICENSE.txt.
