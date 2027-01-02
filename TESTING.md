# How changes are tested in this fork

One branch per feature or fix. Branches start from sylvester's 1.7.1 source (commit `1dab5d8`), or from
`main` or another branch when they build on it. A new change goes into `main` only when its branch meets
part 1 and part 2 below.

`main` already held the first 23 changes when this was written. They stay, and the list at the end says
which of them have passed.

## 1. Outside the game

- Every script compiles with the Luau compiler.
- `luau-analyze` reports no unknown global that 1.7.1 did not have already.
- No script is larger than 262,144 bytes.
- Every new file is in the lists of `installer/tools/install.ps1` and `installer/Uninstall.bat`.
- No private information, and no files from other mods.
- Changed places are marked `FORK CHANGE`, new files `FORK ADDITION`.

## 2. In the game

- The scripts load with no error from a `drug_` script in `vise.log`.
- Everything the branch says it does has happened at least once. A line in `vise.log` counts when it proves
  it. Anything you can only see or hear needs the player to say it looked or sounded right.
- If it can be switched off, it was tried both ways.
- An ordinary sale still works afterwards.
- If one part has not been seen, the branch has not passed.

## 3. Before offering it to sylvester

- Parts 1 and 2 are met.
- The branch was loaded by itself on a plain 1.7.1, with nothing else of this fork, and its feature used once.
  (The list below comes from playing with all of them together, in a setup with other mods.)
- The pull request holds one feature and says what was tested, how, and what was not.

## Where each branch stands (2027-01-01)

All of them compile with no new unknown globals. None has been through part 3 yet.

### Newer branches

`feature/hidden-setups`, `feature/voice-text`, `feature/car-customers`, `feature/regulars` and `feature/gang-blocks` are in `main`: see the lists below.

Not in `main` yet:

| Branch | Seen | Still to see |
|---|---|---|
| `feature/test-menu` (needs `hidden-setups`) | The self-test, and the row that makes the robbers quieter | The other rows on its pages. "Who sets you up runs" does not force the robbery by itself, and a robbery asked for in the menu can cost that customer: both being fixed |

Known in `hidden-setups`:

- When an honest customer moves the meet, it is hard to tell on the map that it moved.
- If you die after the robbery the meet is over, and what they took is gone. That is meant to be so.
- The recorded lines are optional and are a separate download, on the branch `setup-voices`. Without them every line is shown as a subtitle.

### Passed in the game

| Branch | How it is known |
|---|---|
| `feature/rival-loot` | Seen by the player |
| `feature/message-box` | Seen by the player |
| `feature/carry-on-after-reload` | Seen in the game |
| `fix/car-hand-over` | Seen by the player: the sale in the car works, with the bag in the customer's hand |
| `feature/police-by-area` | Log: a refused sample used the odds of Port Gellhorn |
| `feature/hidden-setups` | Seen by the player and in the log: the robbery by the local gang, all of them attacking when you fight back, looting your things back, and honest customers who stall, bring a friend or move the meet, then buy. Catching the customer who set you up: simulator only |
| `feature/voice-text` | Seen by the player with the lines set to text only. Simulator: without the sound files all 468 lines have their words and come one at a time, as many as are spoken with the files, and nothing changes with the files |
| `feature/quiet-gang-deals` | Log, many sessions: in an alley, out of sight, by the area's own gang |

### Partly seen

| Branch | Seen | Still to see |
|---|---|---|
| `feature/street-customers` with `feature/car-customers` (in `main` since 2027-01-02) | Walk-ups and their lines. A customer in a car the mod made out of view: he drove up in 20 s, the front windows were open, the sale and the lean-in at the window worked, he drove on (seen by the player, and in the log) | A robbery by a walk-up and looting him back. For the cars: what happens when no car can be made or it will not drive (simulator only) |
| `feature/regulars` (in `main` since 2027-01-02) | Seen by the player, in the log and in the save: customers keep one look and one home area, text from far away and meet there, at different places; customers who shared one home point were moved apart; a meet beside gang turf with the gang's name in the text | How often strangers save the number; the one sample button; the anger of a gang whose men get samples; a turf-side meet that came by chance or was a set-up. |
| `feature/gang-blocks` (in `main` since 2027-01-02) | Seen by the player and in the log, on one block in Port Gellhorn: its 14 men in 7 groups, the turf warning text, a phone meet moved off the block | Simulator only: the seven blocks in other towns, a sale or a fight on the new blocks, the game's own gang people counting when put down, a save kept when the map grows |
| `feature/area-looks` | Log: customers were picked from the area's people, and bought | That they look right |
| `feature/handshake` | The handshake | The fist bump |
| `feature/sample-refusals` | Spoken refusals | No offer for story characters |
| `feature/plug-calls` | His first call | A missed call that comes as a text |
| `feature/crooked-cop` | The introduction | Everything after it |
| `fix/wallet-two-stacks` | Log: it picks the stack the game counts | A purchase that charges the right amount |

### Waiting

| Branch | To see |
|---|---|
| `feature/police-see-sales` | A sale in front of an officer, and one with nobody around |
| `feature/half-bricks` | 15 g from a half brick, 28 g from a skimmed one |
| `feature/buckme-cut` | Money sent with the cut on, then off |
| `feature/texts-page` | A text read later on the TEXTS page |
| `feature/out-of-stock-message` | The message, once, when you run out while posted up |
| `feature/small-texts-posted-up` | A text for a small order while posted up |
| `feature/heat-bar-while-dealing` | The bar while posted up, and gone afterwards |
| `feature/jasons-stove` | The Cooker on the stove in Jason's House |
| `fix/trap-lock-screen` | TRAP opened after another mod's phone app, with no lock screen over it |
| `fix/tutorial-tips` | Tips only while TRAP is open |

### Which branches need another

- `quiet-gang-deals`, `area-looks` and `rival-loot` need `police-by-area`.
- `street-customers` needs `police-see-sales`, `handshake` and `police-by-area`.
