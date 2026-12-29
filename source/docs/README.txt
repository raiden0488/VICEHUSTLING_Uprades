VICEHUSTLING - the drug dealing mod for GTA VI
==============================================
Version 1.7.1 (plugin 0.59.0, script set 243, installer 13).
For game build 1.0.2.1 (Xbox Series build run on PC through CNF (larp) or VODKA) with VISE 0.5.0 or newer.

A dealing career in free roam: buy wholesale from the Plug at real street prices, for cash
or on the front, break it down on a Cooker, stretch it, buy trap houses to cook your own
product and grow your own weed in, sell to customers who text and call you, hand the
package over for the cash, find better plugs, bring kilos in through the port, post up and
let them come to you, keep clear of robbers and the police, and deal with the city's
gangs: pay them, supply them, or take their blocks.


WHAT YOU NEED
-------------
- GTA VI build 1.0.2.1 running through CNF (CNF-Larp-Community, larp) or VODKA.
- VISE 0.5.0 or newer installed in it (CNF brings its installer along: bin\Install-VISE.cmd;
  for VODKA run VISE's Install-VISE.cmd and choose the folder with vodka.exe). With an older
  VISE the installer stops and says so: this version does not run on VISE 0.3.2.
  VISE 0.6.0 or newer adds the pause map's "Vice Hustling" filter row, the markers' own
  icons and the story-mission hold. VISE 0.9.1 adds the phone's own Select for the app's
  rows, the "Percocets" name, the ringtone for texts and the officers at the toll plazas;
  this version was made and tried on VISE 0.9.1.
- A controller is best (Xbox pads and the DualSense work). Keyboard keys are listed below.
Other builds of the game will not work: the helper plugin is made for this one.


INSTALL
-------
1. Unpack the whole zip anywhere. Close the game.
2. Double-click Install.bat.
   It finds CNF in its usual place and VODKA on your desktop, in Downloads, Documents,
   AppData\Local or a Games folder. Not found, or more than one? It asks: drag the CNF
   folder, or the VODKA folder (the one with vodka.exe), into its window or onto Install.bat.
3. Start the game and load your save. Take out your phone: the TRAP app is the round plug
   icon on its home screen.

Updating from an older version: the same three steps. Your progress is kept, and the files
that were installed are kept in the "backup" folder beside Install.bat.

Install.bat copies 13 scripts, 23 modules (scripts\lib\drug_*.luau: the gangs, meeting spots,
doors, hand-over, map, and since 1.7.0 the realism parts and the border checks), the phone
pictures, the ten map icons, three sounds and the helper plugin into
VISE's folder (CNF: bin, beside larp.exe; VODKA: the folder with vodka.exe), and puts right
the things that stop VISE mods showing:
- the overlay switched off in vise.ini (your old file is kept as vise.ini.before-drug-mod);
- VISE's limits in vise.ini set too low for the mod (max_scripts, max_source_bytes): they
  are raised;
- VISE not being started because another loader (ViceHook) took its place: it adds
  tools\ViseLoader.dll to the mods folder (CNF's, or the one beside vodka.exe). The other
  loader is not touched.
If the mod stops showing after a VISE update, run Install.bat again.

By hand instead: copy bin\scripts (with its lib folder) and bin\plugins from this folder
into VISE's folder (CNF: bin; VODKA: the folder with vodka.exe). Without
scripts\lib\drug_turf.luau there are no gangs.


YOUR FIRST HOUR
---------------
The mod walks you through this in the game (the help box, top left), a step at a time.
Turn it off or play it again: the app's SPOTS page, "Tutorial on / off". After the first deal
it goes on to your first trap house, its door, the Cook, a meth cook and growing weed. If you
finished it in an older version, it shows you only the new steps (in 1.5.0: posting up,
walk-ups, the undercover's arrest, who buys what, story missions). It has 59 steps now (1.7.0: the realism parts,
the border checks, texts with one button).

1. Open the app: take out your phone and pick the round TRAP icon on its home screen. Page
   SPOTS sets a route to the Plug: the charger icon on your map. He is in your phone's
   contacts too. Lock on to him (hold the left trigger) and press Triangle / Y for his menu.
   He sells ounces for the cash you carry and gives you your first three customers. The
   app has a new look in 1.6.0: its five pages are the tabs ORDERS, STASH, SPOTS, LINE and
   TURF (the page TURF WARS).
2. Walk into the kitchen of a home, Boobie's apartment for one. The mod finds the cooker and
   makes it a Cooker: press Triangle there and break ounces down into grams.
3. Page ORDERS, "Start dealing". Customers text you, and now and then one calls. Take an
   order (hold LB and press A, or Y on the keyboard; no LB needed on the keyboard) and
   follow the dollar sign on your map. Your character puts the phone to his ear as he takes it.
4. At the customer: hold the left trigger to lock on and press Triangle / Y to hand over.
   They step up to you, give you the cash, and take the package from your hand.
   Or stop your car beside them, they get in, and you sell the same way; they leave with the
   product in hand.
5. Offer samples to people on the street to win more customers: lock on and press
   Triangle / Y on "Offer a sample". You hand them a small packet.
6. No time to drive? Page ORDERS, "Post up": customers walk up to you for small amounts.

Your name is Corner dealer, Ounce dealer, Weight mover or Kingpin. Since 1.7.0 it grows with
the people you deal with as well as the money: the plugs you pay, the debts you pay back in
time, the regulars who stay loyal, the gang people who buy from you. Nobody says "level":
the Plug, a regular or a block tells you in their own words what opens up. A bigger name
brings bigger orders (ounces, pounds, kilos; the big ones come with armed guards).


NEW IN 1.7.1
------------
- Into your car: in a car deal the customer walks round the car to the passenger side and gets
  in through his own door, with the game's own get-in.
- The brick: Cocaine from 2 oz (56 g) is handed over as a brick (it was from 4 oz).
- Names on the map: your trap houses, the Plug and the Cook have their names on the map again
  on VISE 0.9.1.

NEW IN 1.7.0
------------
- A street that feels real: the realism rework. Nobody says "level" any more: your name grows
  with the people you deal with (the plugs you pay, the debts you pay back in time, the
  regulars who stay loyal, the gang people who buy from you) as well as with the money, and
  they tell you in their own words what opens up. A customer's standing reads as words, and a
  text you could not answer because you were busy costs nothing.
- Risk follows what you do: undercover police and stick-ups go by who the customer is, how
  often you meet at the same spot, day or night, and how loud your last deals were. A police
  raid on your drug lab or a corner builds up with signs (a worker sees a car outside, a
  customer hears questions, the Plug warns you) instead of a countdown.
- Corners and workers: a corner is busy in the evening and dead in the morning, and a crew can
  come up short. Your cooks, growers, corner men and bodyguards have names and a character,
  get tired without a break, and slip when run badly.
- Made is not ready: what you collect at a drug lab dries, cures or sets over game hours
  before it is at its best. Take it early and part of it counts as cut.
- Arrested is a setback, not the end: with drugs on you, the lawyer who got you out sends his
  bill (paid in parts from the app), a case stays open for some days and keeps your heat up,
  and the Plug may put a little in your hand on credit.
- Customers on tick: now and then a regular has no money at the hand-over and asks to pay
  later. Most pay with the next order, some pay a part, a few stop answering. The app's LINE
  page shows who owes you.
- Droughts: now and then one drug runs dry for a few game days: a plug has none, the others
  hold less, a regular tells you a day ahead, and customers pay a bit more for it. The Plug's
  price list stays as it is.
- People talk: a customer on your line can get locked up for some days; whether he talks goes
  by how you treated him.
- A new number: when the police are on to you, LINE's "Drop this number" gets you a new phone:
  heat comes down, and only the customers who know you well find the new number.
- Someone is undercutting you: now and then a guy on a block sells cheaper and some of your
  regulars go quiet. Push him off, rob him, or out-sell him.
- Border checks: the police check cars at ten toll plazas. Carrying, you are nearly always
  waved over: stop and be searched, or run it and get wanted stars. With VISE 0.9.1 two
  officers and a police car stand at the plaza.
- Your line stays filled: while your line has fewer than three numbers and nobody is due, a
  new customer gets your number from a friend. A customer who wants a drug you do not have
  orders another one you hold.
- The Cook: he sells to you while a batch is cooking, he and his van come from further off and
  the van no longer lands on you, and you can lock on and talk to him from 10 m.
- Texts with one button: take a customer's text with A (Cross on a DualSense) alone. LB + A
  still works.
- On VISE 0.9.1: the TRAP app's rows answer the phone's own Select, "Pills" read "Percocets",
  and texts come with a ringtone.
- The tutorial: 59 steps, with every new part. If you finished it before, it shows you only
  the new steps.
- Cash in your pockets: the Cook and the plugs read the cash you carry in a new way (plugin
  0.59.0). If one still does not see it, send vise.log: it now says why.
Every part has its own switch (on = true) at the top of its file in bin\scripts\lib.


TRAP HOUSES (new in 1.2.0)
--------------------------
Six houses are for sale, each a house with a dollar sign on your map ("<name> (for sale)"):
  Southside Trap House          $10,000      by Slator Towing
  Midtown Trap House            $15,000      by Ziggy's Auto Shop
  Airport Trap House            $20,000      by Hangar Services Vice
  Downtown South Trap House     $25,000      by Velvet Palm Motel
  Little Cuba Trap House        $40,000      in Little Cuba
  South Beach Trap House        $60,000      by Sixth & Harper
Buy one in the app, page SPOTS; it is paid from BuckMe. A house of yours:
- comes with a drug lab on its kitchen cooker, found the first time you walk in. A drug lab
  is where you cook, stash drugs (a stash is safe), put down plant pots and hire workers.
  New drug labs go only in a trap house of yours; drug labs you set up before stay.
- has its map marker on its front door. Press its row on page SPOTS for a satnav route to its
  drug lab; press it again to stop the route.
- has a front door that is locked from the start. Hold Triangle / Y at the door's prompt to
  unlock or lock it (the prompt counts up: "Locking 40%").
- keeps other people out: anyone the game puts inside is cleared away while you are near.
  Your cooks, growers, crew and partner stay.
The mod's map markers (trap houses, drug labs, the Plug, the Cook, gang zones) are map markers,
not objectives: on the big map always, on the radar only when you are close.


COOKERS (new in 1.2.0)
----------------------
Every home kitchen in the game (the story's homes, Boobie's apartment and others) becomes a
Cooker the first time you walk into it. A Cooker has no map marker. At a Cooker you can
break down (one item, all of it, or pack one gram), stretch, and since 1.6.0 stash: "Stash
in the Cooker" puts what you carry away and "Take out of the Cooker" brings it back. The
Cookers and your drug labs share one stash, so what you put in at one you can take out at
any other. No cooking: that is what trap houses are for. If its prompt sits off the cooker,
stand where it should be and pick
"Move this Cooker to where you stand" on its list.


COOKING (new in 1.1.0)
----------------------
At a drug lab of yours, the drug lab's list has "Cook" (its first row). Pick what to make.
Every drug cooks for 5 minutes, and you can leave: its prompt shows the time left. When it is
done it waits at the gear (or the drug lab) it cooked on, and its prompt says "Collect" and the
drug: press it to take what you made. Crack takes 30 seconds and you stay at the Crack pot,
then collect it the same way. What
you cook goes into your inventory as the game's own items where a batch fills whole ones (an
item holds more than an ounce since 1.6.0, see REAL PRICES below); the rest, and all of a
batch that fills none, goes into the stash on you as grams. Crack has no game item: it is
always grams.
Walk away from the Crack pot during a cook and the crack is ruined and the ingredients are gone.
Workers you hire (TRAP app, SPOTS) keep cooking and growing while you are away: lock on to one
(hold L2 / LT) and press Triangle / Y on "Collect" to take what he has made.
New in 1.6.1: the Workers list at a drug lab's stove has the row "Give the workers a break". On a
break that lab's cooks make nothing, its grower tends no pot and no restock is paid; what they
made stays to collect, and plants already in the pots keep growing. "Put the workers back to
work" ends it.

  Crystal        1 Tub of Chemicals, at the Lab glass                      28 g
  MDMA           1 Tub of Chemicals, at the Pill press                     28 g
  Percocets      1 Pill powder, at the Pill press                          28 g
  Acid           1 Tub of Chemicals + 1 Blank sheets, at the Lab glass     112 g
  Purple Drank   1 Codeine syrup + 1 Promethazine syrup, at the drug lab   a pint, 8 deuces
  THC Vapes      1 Empty carts + 28 g of your Weed, at the drug lab        15 vapes
  Crack          1 Baking soda + 28 g of your Cocaine, at the Crack pot    28 g
  Shrooms        1 Shroom spores, at the drug lab                          56 g
  Steroids       1 Hormone powder, at the Lab glass                        28 g

Shrooms and Steroids are new in 1.6.0: the cook list's row "More to make". Crack is cooked
1 to 1 now (it was 7 g into 56 g), a pint is 8 deuces (was 10) and Acid comes 112 a batch.
The supplies: Tub of Chemicals $60, Blank sheets $10, Pill powder $25, Codeine syrup $950,
Promethazine syrup $50, Empty carts $25, Baking soda $15, Hormone powder $140, and on the
Cook's second list Shroom spores $50 and Cut $20.

The Cook sells the supplies from the back of his van, in a car park near Dynamix Fitness, North Mainland:
a lab icon called "The Cook" on your map; "Where is the Cook?" on the drug lab's cook list puts the way on your
satnav. Lock on to him and press Triangle / Y. He also sells the gear, bought once:
Pill press $5,000, Lab glass $3,000, Crack pot $50.
Set the gear up at a drug lab: cook list, "Set up the gear". The piece hovers in front of
you, over the counter, table or floor you face, and goes with you; A / X puts it down there, B / O takes it back. Each piece then has a
Triangle of its own: press it to cook what is made there. "Take up the <piece>" on the same
list takes it away again; it stays yours, to set up at any drug lab.
The Crack pot is different: pick "Put the Crack pot here" and it goes straight onto the stove
of the drug lab.
Crack is a drug of its own now: customers ask for it and corners sell it.


GROWING WEED (new in 1.1.0)
---------------------------
The Cook's second list ("Growing and cutting" since 1.6.0) has: Plant pot $500, Weed seed $150.
At a drug lab: cook list, "Set up the gear", "Put a plant pot here" (up to 6 pots a drug lab,
within 10 m of the drug lab). Then the Triangle on a pot does what the plant needs:
- Plant seed, on an empty pot.
- Water plant, once in each of the plant's three stages: every 5 minutes.
- Harvest, when it is grown: 15 minutes of play from seed. Plants grow while you are
  away dealing. The pot's prompt counts down to its harvest ("Growing  4:32") and says
  Harvest when it is grown.
A plant gives 3 ounces (84 g) of Weed with no water, and 1 ounce more for each watering:
6 ounces (168 g) when you water it every 5 minutes. Nothing kills a plant; a watering you miss
is weed you miss. The harvest goes into your stash and the pot stays for the next seed.
"Take up a plant pot" takes the pot nearest you back: a grown plant in it is harvested
first, a plant still growing is lost. A police raid on your drug lab tears the
plants out (the pots stay), and plants make a raid more likely when you are hot.


THE HAND-OVER AND YOUR BAG (new in 1.4.0)
-----------------------------------------
- A sale is a real hand-over: the customer walks up to you, hands you the cash (a roll, or an
  envelope for big money), then takes the package from your hand: a baggie for grams, a
  wrapped bag for ounces, a duffel for weight. The game's own hand-over clips play on both of
  you. Nobody is moved by the mod and nothing is left hanging in the air: if the two hands
  never get close, the thing is taken away instead.
- A sample is a small packet handed over the same way. Buying from a plug is the other way
  round: your cash first, then his product.
- What you carry shows on you: over an ounce (28 g) you wear a backpack, over a pound
  (448 g) a duffel bag. It goes when you are back under an ounce, and when you are killed
  or arrested. A bag on you can be in the way of picking things up: stash what you carry
  at a drug lab or a Cooker (Triangle there, "Stash in the drug lab" or "Stash in the
  Cooker") and the bag comes off.
- After a deal the customer walks off calmly, with what they bought in hand.


MORE PLUGS (new in 1.4.0)
-------------------------
The Plug you start with is not the only one. Four more are out there, cheaper, with more to
sell each day:
  Dock Worker    Cocaine, Crack and Crystal         80% of the price, twice the stock
  The Chemist    pills, Acid and Purple Drank       85%, half as much again; nights only (20:00 to 05:00)
  The Grower     Weed, Vape Oil and Shrooms         75%, three times the stock
  Cartel Man     everything                         70%, four times the stock; Weight movers
                                                    only; armed guards; every deal adds heat
The Plug, the Dock Worker and the Cartel Man sell Crack by the ounce ($1,000 at the Plug's
price since 1.6.0). Crack has no game item: it goes into your stash as grams.
- You hear of one by dealing: one delivery in five brings word (at most one rumour every 10
  minutes). Or buy a plug tip in the app, page SPOTS, $5,000 from BuckMe.
- A rumour is a "Plug rumour" marker on your map where he stands. Walk up to him and you know
  him: he gets a marker and a row on page SPOTS (press it for a satnav route).
- A plug trusts you more as you spend: 1% off for every $10,000, up to 15%.
- The Cartel Man deals from a dirt airstrip out west. Four guards with rifles stand round
  him. They leave you alone until one of them is hurt.
- Customers no longer ask to meet where a plug stands.


IMPORTS (new in 1.4.0)
----------------------
Once you know the Cartel Man you can order by the kilo, in the app, page ORDERS:
  Cocaine   $21,000 a kilo, from Colombia        Crystal   $4,000, from Mexico
  Weed      $2,500, from Jamaica                 MDMA      $14,000, from the Netherlands
(Since 1.6.0; Weed was $8,000, Crystal $15,000, MDMA $17,500.)
Pick the drug and the size (1, 2, 5 or 10 kilos) and "Order the import": paid from BuckMe.
- The shipment is at sea for 3 to 6 minutes, then lands at Port Vice City: a marker and a
  satnav route come up by themselves. Leave it there 20 minutes and it is seized.
- When it lands you get a heads-up: a crew may be waiting at the port, or the police may be
  watching. Bigger shipments draw more of both.
- At the port, press Triangle / Y on "Pick up the package": a box that stays in your hand.
- Walk to the back of a car, yours or any parked one, and press "Put the package in the
  boot". "Take the package out" gives it back to your hand.
- Drive it to your nearest trap house (the Plug's spot if you own none; the route shows the
  way) and carry it in on foot with no police after you. Only then are the drugs yours.
- On the way somebody may tip off the police (3 stars), or a crew may wait ahead on your
  road and shoot. You are told at pick-up whether anybody knows.
- Killed or arrested with the package, or the car wrecked with it inside: it is gone.


REAL PRICES AND WHAT AN ITEM HOLDS (new in 1.6.0)
-------------------------------------------------
Prices follow rough real street prices now, and they add up by the ounce.
- The Plug's list, an ounce: Weed $150, Shrooms $130, Crystal $250, Ecstasy (MDMA) $800,
  Cocaine $1,100, Crack $1,000, Percocets $500, Acid $85, Anabolics (Steroids) $560. Purple
  Drank is $1,000 a pint (8 deuces), Cannabis Vape Oil $60 for 5 vapes, a Molly $40 a gram.
  The other plugs take their share off these as before.
- What customers pay:
                      one     an ounce (28)    a pound (448)    a kilo (1000)
     Weed             $10         $200            $1,900            $3,800
     Cocaine          $80       $1,300           $16,500           $32,000
     Crack            $90       $1,250           $15,500           $31,000
     Crystal          $30         $350            $3,800            $7,000
     MDMA             $60       $1,000           $11,500           $22,000
     Shrooms           $9         $180            $1,750            $3,500
     Acid             $10         $150            $1,700            $3,000
     Percocets        $30         $650            $9,000           $19,000
     Steroids         $50       $1,000           $13,000           $26,000
     THC Vapes        $30         $560            $7,200           $14,000
     Purple Drank    $200       $4,100           $60,500          $130,000
  Purple Drank counts in deuces and THC Vapes in vapes. Past a kilo the rate drops 2% for
  each doubling. Grams earn the most; weight sold from a plug's ounces earns little or
  nothing. Weight pays when you cook, grow or import it.
- One of the game's own drug items is no longer an ounce. It holds what the game's own
  dealers pay for it, counted at these prices: Weed 84 g, Shrooms 97 g, Crystal 93 g,
  Ecstasy 35 g, Cocaine 31 g, Acid 185, Percocets 45, Anabolics 34, Cannabis Vape Oil 20
  vapes, Purple Drank 2 deuces, Molly 2 g. Breaking an item down gives that much.
- Buying from a plug: what fills whole items comes as items in your inventory, the rest
  goes into the stash on you as grams. His message says which: "Bought 2 oz of Cocaine for
  $2200: 1 Cocaine in your inventory, the rest in the stash on you."
- The Plug's drugs no longer fit one list: the row "More drugs" shows the others.


FRONTING (new in 1.6.0)
-----------------------
From Ounce dealer on, a plug gives you product on credit.
- In a plug's list the row "Paying cash" switches to "Taking it on the front": what you pick
  then costs nothing now. It is back on cash each time the list opens.
- How much: up to $3,000 of product as an Ounce dealer, $10,000 as a Weight mover, $30,000
  as a Kingpin. You owe that plus 20%.
- You have one game day. Page ORDERS shows "Owed to" and his name. Pay at his list: "Pay
  back what you owe" takes the cash you carry, a part of the debt too.
- One plug at a time: the others do not front while you owe. Buying for cash stays open.
- He warns you with 12 and with 2 game hours left. Half a game hour late his people move,
  and again every hour and a half to three hours: they clean out a corner or a stash of
  yours that you are not at, or four shooters come for you by car. What they take comes off
  the debt, and so does what you lose when his shooters kill you. With nothing owed you are
  clean again.
- Nothing of this happens during a story mission.


STRETCHING (new in 1.6.0)
-------------------------
At a drug lab or a Cooker: "Stretch your product".
- Cocaine, Crystal and MDMA: one Cut ($20, on the Cook's second list) for every 28 g on you
  adds 7 g. Crack: one Baking soda for every 28 g adds 7 g. Purple Drank: one Promethazine
  syrup for every 8 deuces adds 4. It is done at once.
- The mod keeps how pure each drug on you is, and a house stash keeps it too. Nothing goes
  under 50% pure. "How pure is what I carry" tells you.
- Weed, Shrooms, Acid, Percocets, THC Vapes and Steroids cannot be stretched.
- Regulars notice: 30 in 100 at 80% pure, 75 in 100 at 50%. One who notices loses 2 loyalty
  instead of gaining 1. Strangers, walk-ups, crews, gangs and weight buyers do not check.


POSTING UP AND WHO BUYS WHAT (new in 1.5.0)
-------------------------------------------
- Page ORDERS, "Post up". Customers walk up to you, one every 5 to 15 seconds, for an ounce
  or less. Walk around as you like; they stop coming while you drive. Near a corner
  of yours they come twice as often (the row says CORNER). "Stop posting up" ends it.
- A walk-up stops beside you: lock on and press Triangle / Y to sell, the same hand-over as
  a delivery. In a car they come to your door.
- Bigger orders (more than an ounce) still come as texts, for delivery, while you are
  posted up.
- About 8 in 100 walk-ups pull a gun. The hotter you are, the more of them are undercover
  police, and nobody warns you.
- Who comes goes by the drug:
    Crack, Crystal            vagrants, junkies, tweakers
    Cocaine                   gang members, or people in suits and yacht-club clothes
    Purple Drank              gang members
    Percocets                 gang members, tweakers
    Weed, Shrooms, Acid       hippies, skaters, street artists, surfers
    MDMA                      ravers and the nightlife crowd
    Steroids                  bodybuilders
    THC Vapes                 everyday people
  The same goes for customers who text. A name looks the same every time for a drug.
- An undercover you sold to no longer walks off: the drugs are gone and the officer tries
  to arrest you. One star at first, the full count half a minute later if you got away.
  Sold to in your car, he gets out and pulls you out of the driver's seat first.
- The officer carries what he took. Put him down (dead or knocked out) and loot him the
  game's own way: the drugs are yours again. You have 3 minutes once he is down.
- While a story mission runs, every order is called off, nobody texts or walks up, and the
  gangs' payback waits. It all starts again when the mission is over.
- Your phone rings when a customer texts.
- On the pause map the mod's markers have icons of their own and a filter row, "Vice
  Hustling", to show or hide them (needs VISE 0.6.0 or newer).
- The package you hand over goes by the drug and the weight: the game's own baggies, packs,
  bottles and bricks, a cup of lean, and a duffel from a pound up.


WHAT CAN GO WRONG FOR YOU
-------------------------
- Cash in person. The Plug and the Cook take the cash you carry, and the wallet holds
  $20,000; what does not fit is put aside and comes to you by itself as you make room. What
  you buy in the app (trap houses, corners, the lawyer, workers' restocks, tips, truces,
  imports) is paid from BuckMe.
- Stick-ups and traps. Some customers pull a gun, and some drop-offs are a gang's set-up.
  They take everything, then shoot. Kill them and walk up to a body to get the drugs back,
  and since 1.6.0 the cash they took as well.
  Loyal customers (5 of 10 or more on page LINE) never do this.
- Heat, 0 to 100, shown in the app. Selling raises it; time and laying low cool it (since
  1.5.0 five times as fast: 100 is gone in 10 minutes, in 5 with dealing off). Hot
  dealers meet undercover police, stop-and-search, and raids on drug labs and corners. The
  police are the game's own: real wanted stars, real arrests. Sell to an undercover and the
  drugs are gone and the officer tries to arrest you.
  "Lawyer clears heat" ($15,000, page ORDERS) wipes it.
- Killed or arrested: the drugs on you are gone. A drug lab's stash is safe.


THE GANGS (new in 1.5.0, page TURF WARS)
----------------------------------------
The hoods belong to the gangs: 22 blocks, each held by a gang from the start, red squares on
your map and minimap.
  San 4 San          La Perle Strip, La Perle North, Botanica Block, Shoot-Out Block
  M7 Mara            Rockridge Strip, Dollar Store Block, Gun & Pawn Block
  Kolt & Associates  Vice City Pawn, Kirkwood, Rideout
  Guardia            Little Cuba North, Little Cuba South
  La Polilla Negra   Lowballers, Buddy's Scrap
  Final Chapter      Salton Pawn, Lucky Plucker
  PTT                PTT Block, Scrapyard, WLC Centre, Mami's Grocery
  Kingfishers        Juicy Joes, Gator Plaza
- A block is alive: about 40 of the gang's men hang out on it, in rings talking, walking in
  pairs, or posted up alone. Buyers walk up to the men on post and you can watch the deal.
  Now and then you see a street deal off the blocks too.
- Sell on a gang's block without their leave and it goes in three steps: a word, then a
  hold-up (stand still for 3 seconds and they take half your drugs and some cash; run or
  fight and they shoot), then guns. They forget after 2 game days.
- A punch is a fist fight with the men near by, until one dies or a weapon comes out.
- Their leave, two ways. Pay their tax: 15% of what you sell there (page TURF WARS). Or, as
  a Weight mover, supply them: lock on to their men and press Triangle / Y, "Find the boss".
  After a few of them one tells you, and the boss goes on your map and satnav. At the boss:
  "Talk business". He orders ounces at 65% of the street price; carry them to his men on
  any block of theirs, on foot, within 2 game days, and you sell there free for 3 days.
- Taking a block, the slow way: your pull on it (0 to 100, page TURF WARS) grows with every
  sale you and your corner crews make there without their leave, and with their dealer
  robbed. At 100 the block is yours with no shot fired. Pull fades when you stay away.
- Taking a block, the loud way: put 5 of their men down and it is a war. 30 down and the
  block is yours; the game's objective line counts them. It brings heat and payback.
- Payback: an angry gang robs your corners, shoots at your crews, takes from a trap house's
  stash while you are away, and pushes back onto blocks you took. "Truce with the <gang>"
  ($10,000 from BuckMe) buys 2 game days of peace; killing one of its men breaks it.
- Your own blocks: what you sell there pays 20% more, your corner crews' sales 25% more.
  There is no flat daily pay any more. Your men hang out on them: lock on to one and press
  Triangle / Y, "Recruit him, free", for a bodyguard (up to five), with no fee and no wage.
- "Buy a tip on a dealer" (page ORDERS, $2,000 from BuckMe) marks a rival dealer on your
  map. He has up to 2 men with him, or none, and may be serving a customer when you get
  there. Rob him at gunpoint (most give up) or kill and loot him.
- The gangs are the mod's own layer: the game's own buildings, map icons, missions and the
  people the game itself puts on the street stay as they are. No block sits on the game's
  stash houses or on a trap house you can buy. Which gang holds which hood is the mod's
  own choice, apart from San 4 San around La Perle and PTT in the south.

CORNERS AND BODYGUARDS
----------------------
- As a Weight mover you can hire a corner: stand where you want it, "Hire a corner here",
  $15,000 (three as a Kingpin). Your people work it. Give them drugs; they sell and keep 30
  percent.
- Lock on to one of your corner crew and press Triangle / Y: hire him as a bodyguard
  ($3,000, then $1,000 a day, up to five), give the crew drugs, collect, or swap him.


CONTROLS
--------
Controller (on a DualSense LB is L1, A is X, B is O, X is Square):
  TRAP icon on the phone's home screen    open the app    B   close it
  D-pad                       up / down, previous / next page
  A                           do what the row says
  hold LB + A / LB + B        take / ignore a text or call; at the drop-off: hand over / cancel
  A on its own                take a text (since 1.7.0; half a second after it came in)
  Triangle / Y at the port, at a car's boot   pick up the import package / put it in, take it out
  hold LB + X                 book it for later
  Left trigger + Triangle / Y sell to the customer you are locked on to; the Plug's menu;
                              your crew's menu; "Offer a sample"
  Triangle / Y at a drug lab  its list (at a Cooker too)
  hold Triangle / Y at the door of your trap house   lock / unlock it
  Triangle / Y on gear or a plant pot   cook there / plant, water, feed, harvest
  while placing               walk it there; D-pad pushes it, LT / RT turn it;
                              A / X puts it down, B / O cancels
  In the game's lists         D-pad up / down, A picks, B goes back

The controller works with the game window in the background too (click off it and keep
playing with the pad); keyboard keys only while the game window is in front.

Keyboard:
  O           close the app                        Ctrl+O   start / stop dealing
  Space       put a piece of gear or a pot down     O   take it back
  I / K       up / down                            J / L    previous / next page
  U           do what the row says; at the Plug: his menu
  Y / N       take / ignore a text; hand over / cancel
  H           book the text for later

Test menu: F3, or hold LB and press D-pad down. It gives drugs and cooking items (first row,
last line "Cooking items": 5 of every supply and all the gear), raises your name, forces a
stick-up and so on. It is for trying things out; switch it off with  admin = false  at the
top of bin\scripts\drug_dealer.luau if you want to play straight.


KNOWN PROBLEMS (this version)
-----------------------------
- The prices are rough real ones: change them in the scripts' CONFIG blocks if you like.
  If something is off, send vise.log.
- On a small game window the mod's drawn boxes are large: set  scale = 1  in CONFIG at
  the top of bin\scripts\drug_ui.luau.
- The game picks each person's face and skin itself; the mod only picks the kind of person.
- The men on a block do not speak: they face each other and gesture.
- A block's square has no name of its own on the map (the game takes none from a script):
  red for a gang's, yours for yours. Page TURF WARS says which gang holds which block.
- Made for VISE 0.9.1. On VISE 0.6.x the mod does without the phone's own Select, the
  "Percocets" name, the ringtone for texts and the officers at the toll plazas (the check
  itself is there); on 0.5.x also without the map's filter row, the markers' own icons and
  the story-mission hold.
- Cooking and growing: a piece of gear or a pot whose model changed while the game ran may
  not show until the game is started anew.
- The Plug's phone contact rings and his words come in the help box: the game shows no call
  screen for him, and callers have no voices.
- The hand-over needs room: the customer has to be able to walk up to you. Against a wall
  or on stairs the clips can be skipped; the sale still goes through.
- Drive-bys: the mod's people are poor drivers. If they do not drive, they get out and come
  at you on foot.
- Guns of the mod's own people: robbers, rival crews, guards and bodyguards are given a
  police pistol when a fight starts; it can come late or not at all.
- Trap houses: a house's door and cooker are found by the mod when you get there.
- Map names: a marker's name is a game text the mod borrows, and the game lends only a few.
  Two trap houses get a name of their own; the others can show one shared name.
- Cookers are found only in homes you walk into; a kitchen model the mod does not know stays
  a plain kitchen.
- The helper plugin is loaded when the game starts: after installing, start the game anew.


SETTINGS
--------
Every script in bin\scripts starts with a CONFIG block: keys, prices, chances, timings.
Open the file in Notepad, change a number, save: scripts reload while the game runs.
The turf's settings are in bin\scripts\lib\drug_turf.luau: after saving it, save
drug_dropoff.luau too (it loads the turf), or start the game anew.
Cooking is in drug_cook.luau, growing in drug_grow.luau (grow_minutes, base_ounces,
care_ounces, max_pots).
All the rules and numbers are written out in docs\DETAILS.txt.


YOUR PROGRESS
-------------
Saved by VISE in its scripts\.data folder (CNF: bin\scripts\.data), the drug_*.json
files. Installing again keeps it. This folder holds nobody's progress: a fresh install starts from nothing.


UNINSTALL
---------
Close the game and double-click Uninstall.bat. It removes the mod's files and leaves your
progress. To start over, also delete the drug_*.json files in bin\scripts\.data.


IF NOTHING SHOWS IN THE GAME
----------------------------
First run Install.bat again with the game closed: it checks and repairs the usual causes.
Still nothing? Look at vise.log in VISE's folder after starting the game.
- The file is old or missing: VISE itself is not running. Install VISE again.
- No "drug_dealer: loaded" line: VISE is older than 0.5.0, or vise.ini's max_scripts is
  lower than the number of script files in bin\scripts (run Install.bat again).
- "the overlay is off": enable_overlay = true is missing from vise.ini.
- VODKA: the controller stops working and the runner's log names a "VISE Virtual
  Controller": VISE's mouse-and-keyboard plugin made a fake pad that took your controller's
  place. Move plugins\vise-mnk.asi out of VISE's folder (VODKA has its own mouse and keyboard).
- The app shows but no customer, cash or item ever arrives: bin\plugins\drug-inv.asi is
  missing, or the game is not build 1.0.2.1.
- No TRAP icon on the phone: the game or VISE would not take it. Triangle / Y with the phone
  out opens the app instead (O on the keyboard).


WHAT IS IN THIS FOLDER
----------------------
  Install.bat, Uninstall.bat    double-click
  README.txt                    this file
  LICENSE.txt                   what you may and may not do with the mod
  CHANGELOG.txt                 what changed in each version
  docs\DETAILS.txt              every rule and number, at length
  bin\scripts\                  the 13 scripts (drug_*.luau), the phone pictures and the map
                                icons (drug_*.png) and the sounds (drug_sounds: the text tone
                                and the call's ring; drug_ring.wav: a customer's ring)
  bin\scripts\lib\drug_turf.luau  the gangs (blocks, pull, wars, truces), a module
                                of drug_dropoff.luau
  bin\scripts\lib\drug_map.luau  the map's filter row and the story-mission check, a
                                module of most scripts
  bin\scripts\lib\drug_spot.luau  where customers meet you, a module of drug_orders.luau
  bin\scripts\lib\drug_doors.luau the game's door models, a module of drug_trap.luau
  bin\scripts\lib\drug_pack.luau the hand-over (package, cash, clips), a module of
                                drug_dropoff.luau and drug_orders.luau
  bin\scripts\lib\drug_*.luau   since 1.7.0 also: reach, loyalty, risk, raids, corners,
                                crew, slow, arrest, tick, drought, snitch, burner, poach,
                                border, carside, select, ring, wheel (each says at its top
                                what it does and has an on switch)
  bin\plugins\drug-inv.asi      the helper plugin (items, cash, people, props, the controller)
  tools\install.ps1             what Install.bat runs (plain text: read it in Notepad)
  tools\ViseLoader.dll          starts VISE when another loader has taken its place
  tools\ViseLoader.source.c     its source
  source\                       the source code: the helper plugin (C), the loader (C) and
                                how to build them (README-SOURCE.txt); the scripts in
                                bin\scripts are their own source

A fan-made mod, not made or endorsed by the game's publisher. Use it at your own risk and
keep a copy of your save.
