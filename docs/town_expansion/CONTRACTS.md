# Town Expansion — Technical Contracts

Binding contracts for all implementation agents. Deviations must be fixed at the
deviating side, not by editing this file mid-flight.

## 0. House rules

- Godot 4.5, GDScript. Validate with:
  `/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --quit` (exit 0)
  and targeted smoke tests `--headless --path . res://tests/<x>.tscn`.
- Collision constants: `CollisionLayers.WORLD/ACTORS/PLAYER/PLAYER_ATTACK`
  (scripts/collision_layers.gd). Combatants use `team_tag` (&"player" | &"enemy" |
  &"boss" | &"neutral").
- Duck-typed player API (call via `has_method` guard): `add_coins`, `spend_coins`,
  `get_coins`, `add_xp`, `add_inventory_loot(id, amount)`,
  `_remove_inventory_loot(id, amount)`, `_get_inventory_item_count(id)`,
  `_can_accept_world_input()`, `ensure_min_level(n)`.
- Global services: `global.queue_tutorial_text(text)`, `global.add_social_xp(n)`,
  `global.transition_with_loading(path)`, `global.queue_scene_spawn_marker(scene, marker)`,
  `global.get_world_clock_hour()`, `global.get_active_night_factor()`,
  `global.save_to_disk()`, `global.play_background_music_candidates(paths)`.
- NPC interaction pattern: copy lore_npc.gd — distance check (~92 px) + E /
  right-click, pause tree while panel open, code-built CanvasLayer (layer 380),
  primary "[E] …" + secondary "[F] Leave" buttons, rebind primary per state.
- New PNGs: drop in place; project defaults (nearest filter, lossless) apply.
  After adding art run the headless `--quit` pass once so .import/.uid exist.
- NEVER rely on `class_name` resolution for NEW town classes (the global class
  cache only refreshes on editor scans, so headless runs break): every script
  referencing a new town class declares
  `const TownRegistry := preload("res://scripts/town/town_registry.gd")` etc.
  Autoload `towns` resolves fine by name. Existing old classes
  (CollisionLayers, Combatant) are cached and safe to reference directly.

## 1. New file layout

```
art/Towns/generated/            first-generation PNG art (see manifest §2)
art/Towns/valley/               farmland-town art in the user's house style (§2v)
tools/townart/                  Python art generators (Pillow)
  valleystyle.py                the user's house style, reproduced (§2v)
  gen_valley_*.py               valley-style generators + manifest_valley_*.json
  layout_valley.py              re-spaces the six farmland towns for the valley art
tools/scene_probe/              headless sprite dump + PNG compositor for art review
  common.py                     shared palette + drawing helpers (ONLY shared lib)
  gen_<family>.py               one generator per art family; python3 runnable
  build_all.py                  runs every generator
scripts/town/
  town_registry.gd              static town + building-set data (class_name TownRegistry)
  town_manager.gd               AUTOLOAD "towns" — persistent town state (§4)
  town_builder.gd               builds a town at an anchor (class_name TownBuilder)
  town_building.gd              one building (sprite, collision, door, burn states)
  villager_npc.gd               villager with dialogue/trade/quests
  town_board.gd                 interactable notice board (opens town_ui panels)
  town_knight.gd                city ruler; duel + oath logic (extends Combatant)
  barbarian.gd                  raider (extends enemy.gd)  + barbarian_chief.gd
  raid_director.gd              warband spawner/brain (Node)
  traveling_merchant.gd         roaming trader
  town_ui.gd                    town board / rule panel / trade panel (CanvasLayer)
scenes/Town/
  town_building.tscn, villager_npc.tscn, town_knight.tscn, barbarian.tscn,
  barbarian_chief.tscn, traveling_merchant.tscn, raid_director.tscn
scenes/World/farmlands.tscn     + scripts/farmlands.gd
scenes/World/velmare.tscn       + scripts/velmare.gd
scenes/World/khaz_mordain.tscn  + scripts/khaz_mordain.gd
scenes/World/hohenfels.tscn     + scripts/hohenfels.gd
tests/town_*_smoke_test.gd(.tscn)
```

Autoload registration (project.godot `[autoload]`): `towns="*res://scripts/town/town_manager.gd"`.

## 2v. Valley style — `art/Towns/valley/`

The user drew their own house (`art/House in the forgotten Valley.png`, without
the lean-to) and set it as THE art style. `tools/townart/valleystyle.py`
reproduces it to within 8 hand-drawn pixels and documents the measured rules:
pure black 1 px silhouette, flat colour fields, ridge toward the camera with two
roof planes and a shaded ridge bar, 3-row stone courses with broken mortar, and
one semi-transparent colour only — the ground shadow `#1a1c1d` at alpha 147.

Generators (each `--preview DIR` for contact sheets, `--out DIR`, default
`art/Towns/valley`) write PNGs plus a manifest list of
`{"id", "w", "h", "footprint": [x, y, w, h], "door", "states", "hub", "kind"}`,
footprints relative to the sprite's bottom-centre:

| generator | ids |
|-----------|-----|
| gen_valley_town.py | the 27 house, shop and civic buildings |
| gen_valley_fort.py | fort_wall_h, fort_wall_v (32 px tiles), fort_tower, fort_gate, fort_keep, watchtower |
| gen_valley_special.py | well, market_stall, mine_entrance, windmill (+ windmill_blades), lighthouse, chapel_small, temple, bathhouse |
| gen_valley_props.py | every PROP_DEFS prop (`"kind": "prop"`) and DECOR_DEFS tile (`"kind": "decor"`, fixed sizes) |

Buildings flagged `"states": true` ship `<id>.png`, `_open`, `_night`,
`_night_open`, `_grey`, `_grey_open`, `_purple`, `_purple_open` and `_burnt`.
TownBuilding cross-fades the night art with the day cycle, opens the door when
the player is near, greys the windows while the town is occupied and turns them
purple late at night. A windmill's BUILDING_DEFS entry names its `"blades"`,
`"blades_burnt"` and axle `"hub"`.

`python3 tools/townart/layout_valley.py --dry-run OUT --baseline REV` solves the
six farmland layouts (doors visible, facades mostly uncovered, no overlaps,
roads/coast/cliffs and the neighbouring towns respected) from the offsets at git
revision REV and renders them; `--write --baseline REV` writes the offsets back
by entry index and points BUILDING/PROP/DECOR_DEFS at `VALLEY_DIR` with the
manifest sizes and footprints. Re-running is idempotent.

`Godot --headless --path . res://tools/scene_probe/scene_sprite_dump.tscn --
--scene res://scenes/World/<region>.tscn --out dump.json` dumps every sprite and
tile of a region (town state is restored afterwards) and
`python3 tools/scene_probe/render_dump.py dump.json out.png` composites it, so
regions and capitals can be reviewed in real game geometry.

## 2. Art manifest — `art/Towns/generated/`

All PNG, RGBA, transparent background, 1 px pure-black (#000000) outlines,
NO anti-aliasing (hard pixels only — every opaque pixel from the fixed palette in
`tools/townart/common.py`). Top-down 3/4 view like Mystic Woods: front faces
visible, roofs shown from above-front, ground shadow via the SHADOW color.

### 2a. Buildings (single sprite per building, ysort at feet/base line)
Sizes are exact canvas W×H px. Each building file also gets `<name>_burnt.png`
(charred: blackened walls, collapsed roof holes, ember pixels) at the SAME size.

| file | size | content |
|------|------|---------|
| house_wood_a.png | 64×80 | timber cottage, thatch roof |
| house_wood_b.png | 64×80 | variant: different roof color/door pos |
| house_stone_a.png | 64×88 | stone house, slate roof |
| town_hall.png | 96×104 | half-timber hall w/ notice board porch |
| market_stall.png | 48×48 | striped canopy stall |
| well.png | 32×40 | stone well w/ roof |
| barn.png | 96×88 | big red-brown barn |
| windmill.png | 80×128 | stone base + 4-blade wheel (blades as separate windmill_blades.png 64×64 to rotate) |
| mine_entrance.png | 80×72 | timber-framed tunnel into rock face |
| smithy.png | 80×80 | forge house, chimney, glow window |
| dock_house.png | 72×72 | fisher hut on posts |
| lighthouse.png | 48×112 | small striped lighthouse |
| fort_keep.png | 128×136 | stone keep, battlements, banner |
| fort_gate.png | 96×80 | gatehouse w/ portcullis |
| fort_wall_h.png | 32×48 | tileable horizontal stone wall segment |
| fort_wall_v.png | 32×64 | vertical wall segment |
| fort_tower.png | 48×88 | corner tower |

### 2b. Props (no burnt variants; ysort)
`prop_hay.png` 24×24, `prop_scarecrow.png` 24×40, `prop_cart.png` 40×32,
`prop_orecart.png` 32×28, `prop_lantern_post.png` 16×40, `prop_crates.png` 24×24,
`prop_barrel.png` 16×24, `prop_fishrack.png` 32×32, `prop_net.png` 32×24,
`prop_sign.png` 16×32, `prop_town_board.png` 32×40, `prop_banner_falkenrath.png` 16×40,
`prop_banner_drachenstein.png` 16×40, `prop_rubble.png` 32×24,
`prop_mooring_pole.png` 8×32 (Venice striped), `prop_gondola.png` 48×24,
`boat_row.png` 40×24, `boat_sail.png` 64×88 (trade ship, for dock/cutscene),
`prop_forge_anvil.png` 24×24, `prop_brazier.png` 16×28, `prop_dwarf_statue.png` 32×56,
`prop_fountain.png` 48×48 (royal), `prop_throne.png` 32×48.

### 2c. Ground decor (flat, drawn UNDER actors, no outline on edges touching grass)
`decor_field.png` 64×48 (tilled rows + wheat), `decor_field_young.png` 64×48,
`decor_plaza_stone.png` 64×64 (tileable cobble), `decor_dock_planks.png` 64×32
(tileable), `decor_road_dirt.png` 32×32 (tileable, matches #9d7658 path brown),
`decor_canal_edge.png` 64×32 (marble canal lip for Velmare),
`decor_scorched.png` 48×48 (burnt ground blotch),
`decor_carpet_red.png` 32×32 (tileable royal carpet).

### 2d. Character sheets — EXACT Mystic Woods layout
288×480 px = 6 cols × 10 rows of 48×48 cells. Rows: 0 front_idle(6), 1 side_idle(6,
right-facing), 2 back_idle(6), 3 front_walk(6), 4 side_walk(6), 5 back_walk(6),
6 front_attack(4), 7 side_attack(4), 8 back_attack(4), 9 death(3). Unused cells
fully transparent. Body ~16×20 px centered, feet at cell y≈38.

Files: `char_farmer_m.png`, `char_farmer_f.png`, `char_miner_m.png`,
`char_fisher_f.png`, `char_villager_elder.png`, `char_knight.png` (steel armor,
red plume; attack = sword swing), `char_barbarian.png` (fur, axe),
`char_barbarian_chief.png` (horned helm, bigger axe),
`char_merchant.png` (pack + staff), `char_venetian_noble.png` (doge robes),
`char_dwarf.png` (braided beard, hammer), `char_royal_guard.png` (halberd,
blue-gold), `char_emperor.png` (crown, crimson mantle),
`char_noble_drachenstein.png` (blue/silver).
Idle = subtle 2-frame bob repeated (6 frames may repeat frames), walk = 6-frame
leg cycle, attack = weapon swing with arc pixels, death = crumple.

### 2e. Loading pattern for characters
Runtime SpriteFrames builder `scripts/town/town_sprites.gd`
(`class_name TownSprites`, static funcs):
`build_frames(sheet_path: String) -> SpriteFrames` producing animations named
`front_idle, side_idle, back_idle, front_walk, side_walk, back_walk,
front_attack, side_attack, back_attack, death` (48×48 AtlasTexture regions,
walk 8 fps, idle 4, attack 10, death 6, left = flip_h). Every town actor scene
uses AnimatedSprite2D + this builder.

## 3. TownRegistry data schema (static const in town_registry.gd)

```gdscript
TOWNS := {
  "halmstead": {
    "name": "Halmstead", "type": "farming",       # farming|mining|fishing
    "size": "village",                             # village|city
    "region_scene": "res://scenes/World/farmlands.tscn",
    "anchor": Vector2(-1400, 300),                 # town center, px in region
    "initial_stance": "neutral",                   # hostile|neutral
    "knight": {},                                   # or {"id":"aldric","name":"Sir Aldric von Mühlbach","level":9}
    "layout": [ {"building":"house_wood_a","offset":Vector2(-96,-32)}, ... ],
    "npcs":   [ {"kind":"farmer_m","name":"Hannes","offset":Vector2(20,40),
                 "quest_id":"halmstead_wheat"}, ... ],
  }, ...
}
BUILDING_DEFS := { "house_wood_a": {"texture": "...", "burnt": "...",
  "footprint": Rect2(-24, -14, 48, 22),   # StaticBody2D rect rel. to sprite base
  "hp": 100 }, ... }
```
`town_builder.gd`: `static func build(town_id: String, parent: Node2D) -> Node2D`
— creates root `Node2D` named `Town_<id>` containing decor (z_index −5, y_sort
off), buildings (`town_building.tscn` instances, ysort), props, NPCs, knight,
town board. Regions call this in `_ready()` for each town whose
`region_scene` matches. Roads between anchors are painted by the region script.

## 4. town_manager.gd (autoload `towns`) — state & API

State dict per town id, persisted in `global.town_states` (add
`var town_states: Dictionary = {}` to global.gd `_serialize_state`/load — the
ONLY global.gd edit, plus WARP_SCENES entries):
```gdscript
{ "stance": "neutral",            # hostile|neutral|friendly|ruled|occupied|razed
  "reputation": 0,                 # 0..100
  "knight_status": "ruling",      # none|ruling|defeated|subordinate
  "building_damage": {},           # building_index -> 0.0..1.0 (1 = charred)
  "tax_rate": "normal",           # low|normal|high
  "treasury": 0,                   # uncollected coins
  "last_tax_day": 0.0,             # world-clock day stamp
  "last_raid_unix": 0,
  "quests": {},                    # quest_id -> {accepted, completed}
  "velmare_popularity": 0 }        # only used by velmare
```
API (all `func` on the autoload):
`get_state(id) -> Dictionary` (auto-inits from registry), `get_stance(id)`,
`add_reputation(id, amount)` (handles stance promotions + toasts),
`record_trade(id, coins_value)`, `set_ruler_player(id, via_conquest: bool)`,
`set_knight_status(id, status)`, `accrue_taxes()` (called on a timer; uses
world clock days), `collect_taxes(id) -> int`, `set_tax_rate(id, rate)`,
`damage_building(id, index, amount)`, `is_razed(id)`,
`rebuild_building(id, index) -> bool` (spends player coins),
`begin_occupation(id)`, `liberate(id)`,
`get_display_stance_text(id)`, quest helpers `accept_quest/complete_quest`.
Signals: `stance_changed(town_id, new_stance)`,
`reputation_changed(town_id, value)`, `building_state_changed(town_id, index)`,
`raid_started(town_id)`, `raid_ended(town_id, town_survived)`,
`taxes_available(town_id, amount)`.
Costs/rates: tax/day ruled: village 40, city 120 × rate mult (0.5/1.0/1.6) ×
(1 − damage avg); rebuild cost per building: 80 (village) / 150 (city).

## 5. Actor contracts

- `villager_npc.gd` (CharacterBody2D, group `town_npc`, team &"neutral"; flees
  during raids; hostile-town villagers refuse to talk, throw rocks (weak ranged)
  instead until stance ≥ neutral). Dialogue/trade/quests via `town_ui.gd`.
  Trade stock by town type; buying/selling calls `towns.record_trade`.
- `town_knight.gd` (extends Combatant, team &"neutral" until duel; group
  `town_knight`; ~2200 HP at level 9, strong melee, fight-ring visuals optional).
  States: ruling (dialogue: intro/duel challenge/oath quest), duel (team →
  &"enemy" but ONLY targets/damages player, arena = town center), defeated
  (killed → `towns.set_ruler_player(id, true)`), subordinate (follows raid
  defense, patrols; team &"player").
- `barbarian.gd` (extends enemy.gd — inherits aggro/pathing; group
  `damageable_enemy` + `barbarian`; targets priority: militia/knight > villager >
  buildings > player-if-close; attacks buildings via `towns.damage_building` DoT
  + spawns fire sprite on the building). `barbarian_chief.gd`: bigger stats,
  war-horn buff aura. XP/coins on death like orcs.
- `raid_director.gd` (Node under region root): timer-driven; picks target town
  (weighted by treasury/stance, cooldown `last_raid_unix` ≥ 1 real hour ≈ 3
  game days, skip first-visit grace); spawns warband at map edge, marches it
  along roads (Path2D or waypoints), emits `towns.raid_started`; monitors
  outcome → occupation/raze/defeated; despawns far offscreen only partially
  (raids continue while player elsewhere in region, but PAUSE when player is in
  a different scene — no cross-scene simulation).
- `traveling_merchant.gd` (CharacterBody2D, group `town_npc`): waypoint walker
  between town anchors; shop via town_ui trade panel with its own stock table;
  flees raiders (speed burst), can be saved.

## 6. UI (town_ui.gd, CanvasLayer layer 380, lore-npc visual language)

Panels: (a) **dialogue** (speaker, body, [E] advance / [F] leave), (b) **trade**
(list rows: name, price after `global.get_social_trade_discount_multiplier()`,
buy/sell tabs), (c) **town board / rule panel** (stance + rep bar, tax rate
buttons, treasury + Collect, rebuild list with costs, edicts), (d) **quest
offer** rows. Reuse fonts/colors from existing UI (font_size 11, warm off-white
`Color(0.93,0.95,0.89)`, dark green/brown panel palette like player.gd
TIME_UI_PALETTE day key). One shared singleton-ish instance created on demand by
whoever needs it; pauses tree while open (match lore_npc behavior).

## 7. Regions & capitals

- `farmlands.gd`: builds ground/roads by painting the instanced ground/cliff
  TileMapLayers at runtime in `_ready()` (`set_cell` with shared-tileset sources:
  grass source 1, plains path browns source 0, water sources 11–19 for the south
  lake/sea, cliffs via plains source 0 cliff tiles on the `cliff` layer) — same
  technique as rift_path_2.gd PROC generation, but deterministic (fixed seed).
  Hosts all six towns via TownBuilder, a `raid_director`, 2 traveling merchants,
  road Path2D network, transition Area2Ds: east→path_1, south-dock→velmare
  (boat, gated), NE-gate→khaz_mordain (gated), north-gate→hohenfels.
  Wildlife + light slime spawns like forrest.gd. Register in `global.WARP_SCENES`
  (min_level 4, requires rimuru_phase3_defeated, uses FOGGY_FARMLANDS_NAME).
- `velmare.gd`: water-city scene — sea backdrop polygon w/ existing rift_sea
  shader recolored teal-green + island plazas (decor_plaza_stone, canal edges,
  gondolas, mooring poles), bridges; Doge palace; council NPCs; popularity stat
  UI; "Glass Ballot" questline (5 quests, staged via towns.get_state("velmare")
  .quests); Lumi present as candidate (instance scenes/World/Lumi.tscn, bound
  follow off). No combat spawns.
- `khaz_mordain.gd`: hall city (dwarven props, braziers; dark + PointLight2D
  torches like cave) + 3 Deep Road levels (reuse underground tileset atlas +
  cave enemies, deeper = higher level; final chamber mini-boss "Gorger in the
  Dark" — reskinned rimuru-class enemy w/ new tint) + Heartfurnace/Hammer quest;
  weapon shop = swordsmaster trade menu via `open_swordsmaster_trade_menu()`
  reuse or town_ui trade with top-tier stock.
- `hohenfels.gd`: three walled rings built from fort_* sprites + royal decor;
  guards, nobles, both family manors, palace; "Adopted Heir" questline staged
  by quests dict; final throne confrontation (Aldemar fight — Combatant boss
  ~lvl 14) then stance "ruled" imperial benefits.
- Each capital: own music pick from existing tracks via
  `play_background_music_candidates` (velmare: gamble.mp3 candidates fallback
  path_1; khaz: Dungeon_entrance.mp3; hohenfels: Taro_Boss/path_1) — safe
  fallbacks, never crash on missing file.

## 8. Tests (assert-style, self-quitting, sentinel print)

`tests/town_state_smoke_test.gd` (+ .tscn): registry integrity (every layout
building in BUILDING_DEFS, anchors distinct, knight for every city), state
transitions (rep→stance ladder, conquest, oath, occupation→liberate→rebuild),
tax math, save round-trip via global serialize. Sentinel `TOWN_STATE_SMOKE_TEST_OK`.
`tests/town_art_smoke_test.gd`: every BUILDING_DEFS texture, burnt twin and
window/door state variant exists at the registry size, props/decor exist,
char sheets 288×480, TownSprites.build_frames returns all 10 animations.
Sentinel `TOWN_ART_SMOKE_TEST_OK`.
`tests/town_build_smoke_test.gd`: TownBuilder.build for each town id in an
empty Node2D produces buildings/NPCs, burnt swap works, no script errors.
Sentinel `TOWN_BUILD_SMOKE_TEST_OK`.
Region scenes must each boot headless:
`--headless --path . res://tests/town_regions_smoke_test.tscn` instantiates
farmlands/velmare/khaz_mordain/hohenfels (with a stub player), waits 2 frames,
asserts no crash. Sentinel `TOWN_REGIONS_SMOKE_TEST_OK`.
