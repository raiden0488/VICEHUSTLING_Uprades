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

### Newer branches, not in `main` yet

| Branch | Seen | Still to see |
|---|---|---|
| `feature/hidden-setups` | Two whole set-ups with real orders: the crew comes, one of them lands a blow and takes your things, and you get them back. Its self-test passed 19 of 19. An ordinary sale afterwards worked | A false alarm: an honest customer who stalls, brings a friend or moves the meet. Catching the customer who set you up. Whether killing one of the crew costs morality |
| `feature/test-menu` (needs `hidden-setups`) | The self-test, and the row that makes the robbers quieter | The other rows on its pages |
| `feature/rebind-buttons` | Nothing yet. Outside the game: the compiler, and a simulated controller and keyboard (the defaults, picking new buttons, a button already taken, keeping them) | The defaults on a controller and a keyboard. Picking new buttons in the app, and using them. That they are still set after a restart. A sale in the car with LT + Y, without the door opening |

Known in `hidden-setups`:

- One of the crew can turn up without a gun. A fix is being tested.
- If you die after the robbery the meet is over, and what they took is gone. That is meant to be so.
- The 468 recorded lines (60 MB) are not in the branch. Without them the lines show as text.

Known in `rebind-buttons`: LB also opens the game's weapon wheel, and guides say X uses a health item in there, so
LB + X (book for later) may use one. A (take an order) is also jump and the handbrake, H (later) can be the
headlights on PC. These are 1.7.1's defaults and were left as they are. Alt + O no longer starts dealing, Ctrl + O does.

### Passed in the game

| Branch | How it is known |
|---|---|
| `feature/rival-loot` | Seen by the player |
| `feature/message-box` | Seen by the player |
| `feature/carry-on-after-reload` | Seen in the game |
| `fix/car-hand-over` | Seen by the player: the sale in the car works, with the bag in the customer's hand |
| `feature/police-by-area` | Log: a refused sample used the odds of Port Gellhorn |
| `feature/quiet-gang-deals` | Log, many sessions: in an alley, out of sight, by the area's own gang |

### Partly seen

| Branch | Seen | Still to see |
|---|---|---|
| `feature/street-customers` | Walk-ups and their lines; a driver pulled over and stopped | A sale at the window, a robbery and looting him back, X to sell in the car |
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
