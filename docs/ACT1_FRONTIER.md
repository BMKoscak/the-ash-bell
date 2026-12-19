# Act I remake: the Red Hollow frontier

Goal: 3 to 4 hours for Act I (story plus side content), in one open region that the
player crosses on foot and on horseback. Chapters I to III stay the spine; everything
around them is new.

## The map (about 1.6 km x 1.6 km)

A high-desert basin ringed by mesas. Red Hollow sits in the middle, on the old stage road.

| Site | Where | What happens there |
|---|---|---|
| **Red Hollow** | centre | Hub. Saloon, store, gunsmith (Wren's workbench), sheriff's office, chapel, Boot Hill. Main story Chapters I and III. |
| **Tolland Silver Mine** | north-east, up the switchback road on the mesa face | Chapter II. Head frame, ore chute, company office, tailings. |
| **Harlan homestead** | south-west creek bottom | Eli and Mara's late father's place. Opening of the game; the Colt's case and first journal page. |
| **Dry Creek Ranch** | west | Abandoned cattle ranch. Side job "Strays": the dead have been at the herd. |
| **San Bartolo mission ruin** | south, on a rise | Pre-town ruin with its own cracked bell. First hint of "the town that was here first". Secret: the bell tower key. |
| **Stage way station** | east, on the road out | Overturned stagecoach, dead driver, strongbox. Bounty board, ammo trader. |
| **Railroad cut** | north-west | Half-finished Tolland spur line, survey camp, handcar. Mara's survey notes. |
| **Hanging Tree / Cut Rock canyon** | between sites | Ambushes, collectibles, vistas. |

Travel: a horse (call with a whistle), stage road with mile markers, signposts, and a map
screen with discovered sites. Walking across takes about 6 minutes, riding about 90 s.

## Discovery

- **Points of interest** reveal on the map when seen. Each has a reason to stop: a
  locked strongbox, a journal page, a grave with a name, an ambush, a view.
- **Collectibles (with a count per site):**
  - *Mara's survey pages* (12): tell the backstory of the mine and the older town.
  - *Cinder-silver nuggets* (30): currency for the gunsmith.
  - *Grave markers* (20): read the names of Red Hollow's dead; completing the set unlocks a
    revolver engraving.
  - *Bell fragments* (6): hidden in hard places; each unlocks a Colt upgrade tier.
- **Journal** (pause menu tab): objectives, side jobs, collected pages, map.

## Side jobs (Act I)

1. **Strays** (Dry Creek Ranch): clear the dead from the corral, find the rancher.
2. **The Undelivered** (way station): recover the strongbox and three letters; deliver them.
3. **Survey Stakes** (railroad cut): follow Mara's stakes to a sealed shaft.
4. **The Second Bell** (mission ruin): climb the tower, find the key, hear what it says.
5. **Bounties** (board at the way station): three named risen outlaws in the wild.

## The revolver: gunsmith upgrades

Bought at Wren's bench with cinder-silver nuggets; top tiers need bell fragments.

| Upgrade | Effect |
|---|---|
| Blessed rounds | +damage to the risen, ash burst on kill |
| Slick hammer | faster fanning |
| Speed-loader gate | faster reload |
| Long barrel | tighter aim-down-sights spread, more range |
| Incendiary shot | sets husks alight; spreads |
| Engraved grips (Boot Hill set) | steadier aim, cosmetic |

Tools: **dynamite** (throw, fuse), **throwing lantern** (fire pool), **knife** (silent
takedown from behind, quiet ammo).

## Feel and presentation targets

- No AI-generated still images in the shipped game: chapter cards, loading screens and
  menus use in-engine renders.
- Every surface the player walks or shoots has its own footstep and impact sound; menus
  have designed UI sounds; enemies have idle, alert, attack, hurt and death vocals.
- Music by state: exploration (by region), tension (dead nearby), combat, boss, discovery
  stingers, town at night.

## Build order

1. Terrain and road network for the basin; Red Hollow placed in it.
2. Horse and map.
3. Sites, one by one, each dressed to final quality before the next.
4. Discovery systems, journal, collectibles.
5. Gunsmith and tools.
6. Side jobs and bounties. (Done: `scripts/world/side_jobs.gd`, tested by `tools/test_jobs.tscn`.)
7. Audio pass and in-engine art.
