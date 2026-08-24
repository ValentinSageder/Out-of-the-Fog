# Town & Capitals Expansion — Game Design

Out of the Fog gains a settlement layer: modular villages the player can befriend,
conquer, and rule; roaming barbarian warbands that raid and burn them; traveling
merchants; and three bespoke capitals with their own plots.

## 1. Region: the Foggy Farmlands

New overworld area `scenes/World/farmlands.tscn` (script `scripts/farmlands.gd`),
entered from Foggy Valley's open west edge (transition Area2D in path_1) and added
to `global.WARP_SCENES` as "Foggy Farmlands" (name already reserved in global.gd).
Layout (roughly 220×150 tiles): rolling grass with dirt roads connecting the
villages; a lake/coast strip along the south with the fishing villages; cliff
mountains along the north-east holding the dwarven gate; the north road ends at
the royal capital gate; the south dock sails to Velmare.

## 2. Villages (modular, data-driven)

Types: **farming**, **mining**, **fishing**. Sizes: **village** (5–8 buildings)
or **city** (10+ buildings, stone fortress + ruling Knight, walls, better shops).
All are defined as data entries in `scripts/town/town_registry.gd` and constructed
at runtime by `scripts/town/town_builder.gd` — adding a town = adding one entry.

Initial roster (all in the Farmlands):
| id | name | type | size | initial stance | knight |
|----|------|------|------|--------------|--------|
| halmstead | Halmstead | farming | village | neutral | — |
| muehlbach | Mühlbach | farming | city | neutral | Sir Aldric von Mühlbach |
| graufels | Graufels | mining | village | hostile | — |
| eisenhort | Eisenhort | mining | city | neutral | Dame Brunhild Erzfaust |
| nebelhafen | Nebelhafen | fishing | village | neutral | — (has the Velmare dock) |
| seewacht | Seewacht | fishing | city | hostile | Sir Roderich Sturmklinge |

## 3. Town control mechanic

Per-town persistent state (saved in `global.town_states`):
- `stance`: `hostile | neutral | friendly | ruled | occupied | razed`
- `reputation`: 0–100 town-local rep (independent from global social_xp, but
  trading also grants a little social_xp as today)
- `knight_status`: `none | ruling | defeated | subordinate`
- `damage`: 0.0–1.0 per building destruction level; `razed` when most burn down
- `tax_rate`: `low | normal | high`; `treasury`: accrued uncollected taxes

Paths to ruling a town:
1. **Trade**: each purchase/sale with town NPCs grants rep (+2 per trade, more for
   big transactions). At rep ≥ 30 hostile→neutral, ≥ 60 friendly.
2. **Quests**: each village NPC offers lore-npc-style mini quests (deliver crops,
   clear slimes near the mine, recover stolen fish, kill a barbarian scout…);
   completion grants +10–20 rep, coins, XP.
3. **Villages** (no knight): at rep ≥ 90 the elders offer the player rulership.
4. **Cities**: the Knight must be dealt with — either **duel and defeat** him
   (instant rule, but −30 rep with the populace) or reach rep ≥ 75 and **win the
   knight's oath** (a challenge quest + honor duel to first blood) → the knight
   becomes the player's **subordinate** (fights raids for you, +rep instead of −).

Ruling benefits:
- **Taxes**: treasury accrues coins per in-game day (`global` world clock),
  scaled by town size, prosperity (1 − damage) and tax_rate; collect from the
  steward/knight. High taxes slowly drain rep; low taxes raise it.
- **Edicts** at the town board: tax rate, build a watchtower (raid warning),
  hire militia (stronger defenders), festival (+rep, costs coins).
- **Aid**: ruled/friendly towns' militia joins nearby fights; shops give the
  ruler an extra discount; villagers cheer the player.

## 4. Barbarian raids & rebuilding

A `raid_director` (child node of area scripts) spawns **warbands** (3–7 barbarians
+ chief) that wander roads, then march on a town: they attack villagers/militia/
knight, torch buildings (building → burning → charred ruin sprite swap with fire
animation from `art/Dungeon 1/PNG/fire_animation.png`), and if unopposed for long
enough **occupy** the town (stance `occupied`, shops closed, tax stolen) or leave
it **razed**. The player can fight raids off (rep +15 for saving a town),
liberate occupied towns (kill the warband), and **rebuild** ruins by paying coins
at the town board (per-building cost; rebuilt towns return to prior stance).
Raids are telegraphed: horn sound, tutorial-toast warning, smoke visible from afar.
Frequency: roughly one warband threat per 1–2 in-game days, biased away from
freshly-raided towns, never during the player's first visit to the Farmlands.

## 5. Traveling merchants

2–3 merchant NPCs (pack + walking stick sprite) wander between towns on roads.
Interacting opens a rotating shop (potions, rare accessories, town specialty
goods bought cheap in one town type and sold dear in another — enabling a trade
loop). Merchants flee barbarians; saving one grants a discount + rep in the next
town.

## 6. Capital 1 — Velmare, the Serene City (Venice)

A city built on the water, reachable **only by boat** from Nebelhafen's dock
(scripted boat ride cutscene). Canals instead of streets, gondolas, marble
bridges, striped mooring poles, lantern-lit plazas. Scene `scenes/World/velmare.tscn`.
- Government: a **pseudo-democracy** — the "Serene Council" of merchant princes
  elects the **Doge**; in truth votes are bought. Current Doge: **Ottavio Morosini**,
  deeply corrupt. Key NPCs: council members, a reform-minded clerk **Bianca**,
  dockmaster, bribable electors.
- Velmare is the trade hub: best prices, unique goods, the merchants' guild.
- **Questline "The Glass Ballot"**: the player campaigns to make **Lumi** (their
  team member) the new Mayor/Doge. A Velmare-local **popularity stat** (0–100,
  shown in the town UI) rises through crazy quests: win the gondola regatta,
  expose the grain-tax skim (steal ledgers at night), out-bribe a bought elector
  with their own bribe, rescue a councilman's daughter from smugglers in the
  lagoon caves, host the Festival of Lanterns. At popularity ≥ 90 the council
  votes: Lumi becomes Doge — Velmare becomes an ally "capital" (fleet discounts,
  fast boat travel, weekly tribute chest).

## 7. Capital 2 — Khaz Mordain, the Mountain Hold (dwarves)

Carved inside the north-east mountains; gate in the Farmlands cliffs. Scene
`scenes/World/khaz_mordain.tscn`: a grand pillared hall city (braziers, gold
inlay, forges) — and below it the **Deep Roads**, mine levels with monsters that
get nastier with depth (reuse cave/dungeon enemies + new deep horrors).
- King **Thorgrim Steinbart**; master smith **Borin Stahlhammer** (kin of the
  existing lore NPC Stahlhammer — small dialogue nod).
- Khaz Mordain sells the **best weapons and armor** in the game — but the great
  forge is cold when the player arrives.
- **Questline "The Cold Anvil"**: fog-spawn in the Deep Roads severed the magma
  veins. Descend 3 deep levels (fight through), relight the **Heartfurnace**
  with an ember from the deepest chamber (mini-boss: the **Gorger in the Dark**),
  and recover the stolen **Hammer of the First Forge**. Reward: the forge
  reopens (top-tier shop unlocked, sword rarity upgrades cheaper), dwarven
  friendship (militia aid vs raids near the mountains).

## 8. Capital 3 — Hohenfels, the Royal City

A huge walled capital at the end of the north road: **three concentric walls /
zones** — outer commons (markets, homes), middle noble quarter (manors, gardens,
barracks), inner palace ward (white stone, blue-gold roofs, throne hall). Scene
`scenes/World/hohenfels.tscn`.
- Rule: **two houses alternate the throne every 10 years** — House
  **von Falkenrath** (falcon, crimson/gold) and House **von Drachenstein**
  (dragon, deep blue/silver). When the player arrives, Emperor **Aldemar von
  Falkenrath**'s term is ending, but the Falkenraths scheme to keep the crown
  (chancellor **Kunibert von Falkenrath**, heir **Wilhelmina von Falkenrath**).
  House Drachenstein: matriarch **Adelheid von Drachenstein**, marshal
  **Friedrich von Drachenstein**, young **Isolde von Drachenstein**.
- **Questline "The Adopted Heir"** (late-game): earn Drachenstein trust (expose a
  Falkenrath plot in the commons, defend the Drachenstein manor from hired
  blades, retrieve the stolen succession charter), be **adopted** into House
  Drachenstein by Adelheid, then defeat the coup at the Succession Court
  (fight through the palace ward, duel Marshal-turned-traitor guards, confront
  Aldemar) and **take the throne as the new Emperor**. Reward: imperial rule —
  the crown's tax stream, imperial edicts, royal guard aid, the palace as a
  fast-travel home.

## 9. Progression gating

- Farmlands opens with Foggy Valley access (post-Rimuru trial, level ≥ 4).
- Velmare boat needs rep ≥ 40 in Nebelhafen or a 500-coin charter.
- Khaz Mordain gate opens after helping any mining town (quest chain hook).
- Hohenfels outer ward is always open; the Adopted Heir arc needs player level
  ≥ 12 and at least one ruled town ("a landed lord").
