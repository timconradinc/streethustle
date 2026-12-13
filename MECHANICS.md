# Street Hustle — mechanics sheet

A new, original trading game in the style of the classic "dope wars": buy low, sell high
across a city's neighbourhoods before time runs out, while paying off a loan shark.
Own name, city, characters and look. Clean room: nothing from the original program was
read or run. "Classic genre default" = widely known public description of how the classic
plays (not read from the target); everything else is **estimated**. All values live in
`settings.json` (names, rules, goods, neighbourhoods, guns, flavour lines). The game reads
it at start-up; edit it and reload the page. `game.js` keeps the same values only as a
backup for when the file can't be read (opening index.html straight from disk). The
values are mirrored in `mechanics.json` for Craft Anything.

The game is a plain web page whose entry point is always `index.html` (index.html + style.css + game.js + art.js + ui.js) that runs
in any browser, desktop or phone. The earlier Godot version is kept in `godot-version/`; its Web export preset writes
`build/web/index.html`. `main.py` serves the folder locally and opens index.html so
settings.json can be read.
Add `?self-test` to the address to run the scripted check; `?play` skips the title screen.

## Start and goal
| Value | Number | Source |
|---|---|---|
| Starting cash | $2,000 | classic genre default (estimated) |
| Starting debt (loan shark) | $5,500 | classic genre default (estimated) |
| Starting bank | $0 | classic genre default (estimated) |
| Coat space | 100 units | classic genre default (estimated) |
| Health | 100 | classic genre default (estimated) |
| Game length | 30 days, one trip = one day | classic genre default (estimated) |
| Final score | cash + bank − debt (0 if dead) | classic genre default (estimated) |
| High-score table | top 10, saved on this computer | estimated |

## Money over time (applied on each trip)
| Value | Number | Source |
|---|---|---|
| Debt interest | +10% per day (rounded up) | classic genre default (estimated) |
| Bank interest | +5% per day (rounded down) | classic genre default (estimated) |
| Most you can owe when borrowing more | $30,000 | estimated |
| Loan shark collectors appear when debt > | $16,500 (3× start), 20% chance per trip, 5–15 damage | estimated |

## Market
12 goods; each market offers a random 7–12 of them each day, at a random price inside the good's range.

| Good | Min $ | Max $ | Special event |
|---|---|---|---|
| Acid | 1,000 | 4,400 | crash (÷4) |
| Cocaine | 15,000 | 29,000 | spike (×4) |
| Hashish | 480 | 1,280 | crash |
| Heroin | 5,500 | 13,000 | spike |
| Ludes | 11 | 60 | crash |
| MDA | 1,500 | 4,400 | — |
| Opium | 540 | 1,250 | spike |
| PCP | 1,000 | 2,500 | — |
| Peyote | 220 | 700 | — |
| Shrooms | 630 | 1,300 | — |
| Speed | 90 | 250 | spike |
| Weed | 315 | 890 | crash |

Price ranges: classic genre default (estimated). Special event: 15% chance per arrival
(estimated), price ÷4 or ×4 (estimated), announced with a pop-up message.

## Neighbourhoods (fictional Harbor City)
| # | Place | Police % | Services |
|---|---|---|---|
| 1 | Old Docks | 10 | home: loan shark, bank, stash |
| 2 | Neon Strip | 70 | |
| 3 | Riverside Park | 15 | |
| 4 | Downtown | 90 | |
| 5 | Pier Arcade | 20 | |
| 6 | Southside | 50 | gun shop |
| 7 | Eastgate | 40 | |
| 8 | Harbor Island | 60 | |

All police values estimated.

## Random events on arrival (one roll per trip, estimated)
- Cops: only if you carry goods; chance = police% × 0.40.
- Mugged on the bus 5%: lose 10–30% of cash.
- Lucky find 8%: 3–10 units of a random good (limited by free space).
- Bigger coat offer 8%: +20 space for $150–250.
- Gun offer 4%: a random gun at 80–110% of shop price.
- Flavour message 6%.

## Guns (take 4 coat spaces each, sell back at 50%)
| Gun | Price | Damage |
|---|---|---|
| Pocket .22 | $2,900 | 4 |
| 9mm Pistol | $3,000 | 4 |
| .38 Revolver | $3,500 | 5 |
| Snub .45 | $3,100 | 7 |

Prices/damage: classic genre default (estimated); names original.

## Cops fight (all estimated)
- Squad: Sgt. Doyle + 0..min(1 + day/5, 6) deputies, each 5 health.
- Each round you **Run** or **Fight** (fight needs a gun).
- Run: 65% − 7% per extra cop, never below 20%. Failing means they shoot.
- Fight: each gun hits the first standing cop 60% of the time for its damage.
- Cops shoot back: each standing cop hits 30% for 3–8 damage.
- Win: $1,000–1,500 per cop found; then a back-alley doctor offers full healing for $1,000–3,000.
- Health 0 = dead, game over, score 0.

## Controls
Keyboard letters in brackets, or click: **B**uy, **S**ell, **D**rop, **J**et (1–8 to pick a place),
**L**oan shark, Ban**K**, S**T**ash (home only), **G**un shop (Southside only), **Q**uit.
Clicking a market price buys that good; clicking a coat item sells it. In lists, letters
A–L pick a good. Amounts are set with buttons: −10 / −1 / +1 / +10 for goods
(−1000 / −100 / +100 / +1000 for money), plus None / Half / All; it starts at the most
you can, Enter or OK confirms, Esc cancels. Keys: ←/→ (or −/+) small step, ↑/↓ big step.
An intro screen with the name, brief rules and "Built by Godot and Claude" shows first
(Enter or START). On a tall (phone) screen the layout stacks into one scrolling column with
the action buttons pinned at the bottom and bigger touch targets.
Cops: **R**un / **F**ight. Offers: **Y**es / **N**o.
