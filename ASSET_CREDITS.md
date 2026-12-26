# Asset credits

## Third-party assets

The following assets are from Poly Haven and are released under the [Poly Haven CC0 license](https://polyhaven.com/license), which allows use in commercial projects without attribution. Credits are included here as a courtesy.

- **Lantern 01** — Rajil Jose Macatangay, [asset page](https://polyhaven.com/a/Lantern_01). 2K glTF package, used in the mine.
- **Wine Barrel 01** — James Ray Cock, [asset page](https://polyhaven.com/a/wine_barrel_01). 2K glTF package, used in Red Hollow.
- **Namaqualand Boulder 02** — model by Rico Cilliers, scan/photos by Greg Zaal, [asset page](https://polyhaven.com/a/namaqualand_boulder_02). 2K glTF with diffuse, normal, and packed AO/roughness/metallic maps, used as desert edge landmarks.
- **Wild Rooibos Bush** — modeling by James Ray Cock, photography by Jenelle van Heerden, [asset page](https://polyhaven.com/a/wild_rooibos_bush). 2K glTF group of five scanned desert shrubs, used in varied roadside and canyon-edge clusters. CC0.
- **Quarry 01 (Pure Sky)** — Jarod Guest, based on a panorama by Sergej Majboroda, [asset page](https://polyhaven.com/a/quarry_01_puresky). 2K HDR panorama retained as an optional environment asset; the town currently uses the original dusk panorama generated for this project.
- **Dry Ground 01**, **Red Sand**, and **Dark Wooden Planks** — Poly Haven, [Dry Ground 01](https://polyhaven.com/a/dry_ground_01), [Red Sand](https://polyhaven.com/a/red_sand), and [Dark Wooden Planks](https://polyhaven.com/a/dark_wooden_planks). 2K diffuse, OpenGL normal, roughness, and AO maps used on the desert floor, street, and frontier storefronts. CC0.
- **Wild West Town** — vinish.dev, [asset page](https://vinish.dev/free-3d-models/wild-west-town), [Creative Commons Attribution 4.0](https://creativecommons.org/licenses/by/4.0/). The saloon, sheriff's office, general store, hotel, church, stable, blacksmith, bank, barber shop, water tower, and outhouse were arranged across Red Hollow; most have since been replaced by buildings made for this project. The included `assets/models/vinish_cc_by/wild-west-town/LICENSE.txt` and `CREDITS.txt` preserve the downloaded license and creator credit.

## Original project assets

- `assets/models/red_hollow_revolver.glb`, `red_hollow_ash_bell.glb`, `red_hollow_ore_cart.glb`, `red_hollow_cinder_marshal.glb`, and `red_hollow_bell_wraith_foreman.glb` were authored for The Ash Bell in Blender 5.3.1. Editable source scenes are in the adjacent `red_hollow_prop_workshop.blend` and `red_hollow_boss_workshop.blend` files.
- `assets/textures/` contains ten original Nano Banana 3 base-color material scans generated in Google Flow for this project, including oiled walnut and blued steel for the revolver, striped awning canvas, and seamless duster canvas and saddle leather used by the boss models.
- `assets/textures/dust_plume_atlas.jpg` is an original 4×4 animated western dust plume atlas generated in Google Flow with Nano Banana 3. A custom Godot shader removes its black background for the ambient ground-level dust animation.
- `assets/textures/revolver_walnut_albedo.jpg` is an original Nano Banana 3 oiled-walnut material scan generated in Google Flow and applied to the custom revolver's grip panels.
- `assets/textures/revolver_steel_albedo.jpg` is an original Nano Banana 3 blued-steel material scan generated in Google Flow and applied to the custom revolver's steel surfaces.
- `assets/ui/the_ash_bell_title_art.jpg` is original Nano Banana 3 key art generated in Google Flow for the title screen.
- `assets/environments/red_hollow_dusk_360.jpg` is an original Nano Banana 3 dusk panorama generated in Google Flow. The 21:9 source was resampled to the 2:1 equirectangular aspect expected by Godot's panorama sky material.
- `assets/models/mint_cc0/cowgirl_character.glb` and `western_stagecoach.glb` are Mint's [Cowgirl Character](https://mint.gg/free-3d-models/cowgirl-character) and [Western Stagecoach](https://mint.gg/free-3d-models/western-stagecoach), released under CC0 1.0. They are used for Mara and street dressing. The Mint sheriff office and Grab3D saloon downloads are retained in the project as unused alternatives.
- Storefront facade details, canvas awnings, warm lantern lighting, mine support fasteners, and red ore-seam accents are original procedural environment art in `scripts/main.gd`.
- (Replaced in v1.4, see below.) `audio/sfx/` originally contained synthesized gameplay sounds and looping ambience for gunfire, reloads, footsteps, quicksteps, parries, boss attacks, player damage, town wind, and mine rumble.
- The six-cue instrumental soundtrack was created in Google Flow Music: “The Last Bell of Red Hollow,” “Dust on Main Street,” “The Cinder Marshal,” “Below the Red Vein,” “The Foreman Below,” and “Mara’s Return.” Flow Music track links and in-game cue roles are listed in `README.md`.

## Remaster pass (v1.1, Blind Dragon Studios)

- Studio intro `assets/video/studio_intro.ogv`: Blind Dragon Studios logo sting, supplied by the studio.
- Fonts in `assets/fonts/`: Cinzel, Barlow, Barlow Condensed and Cormorant from Google Fonts, under the SIL Open Font License 1.1 (licence texts sit alongside the fonts).
- PBR textures in `assets/textures/pbr/`, from [Poly Haven](https://polyhaven.com), CC0: distressed_painted_planks, raw_plank_wall, old_wood_floor, planks_brown_10, corrugated_iron_02, metal_plate_02, red_sandstone_wall, factory_brick, muddy_tracks, red_mud_stones, dry_ground_rocks, gravelly_sand, rock_face_03, rock_wall_10, rocks_ground_05, raw_wooden_floor_01.
- Photoscanned models in `assets/models/ph/`, from [Poly Haven](https://polyhaven.com), CC0: Namaqualand boulders, rocks, stones and cliffs; rock_07 and rock_09; searsia_burchellii, othonna_cerarioides, quiver tree, dead quiver trunk and branch, dead_tree_trunk_02, tree_stump_01, dry branches, bark debris, cheiridopsis, didelta, leipoldtia, wild rooibos; wooden crates, buckets, ladder, rusted wheel rim, rocking chair, table, painted bench, folding stool, lanterns, oil lamp, axe, pickaxe and stone fire pit.
- Sky `assets/hdri/belfast_sunset_puresky.hdr`: Poly Haven, CC0.
- Cutscene stills in `assets/cutscenes/` and the chapter art: original images generated for this project in Google Flow (Nano Banana 3).
- UI sounds in `audio/ui/`: original, synthesized for this project.
- Original procedural art made in code: the first-person revolver (`scripts/world/revolver_model.gd`), the building weathering shader, the cinder ember shader on the bosses, the desert terrain shader and the terrain mesh.

## Characters, weapon and cinematics (v1.2, Blind Dragon Studios)

Downloaded from Sketchfab under Creative Commons Attribution 4.0 (CC BY 4.0). Changes: re-scaled, re-tinted (charred), re-lit, and animations retargeted between rigs in `scripts/world/actor_rig.gd`.

- `assets/models/sk/colt_saa.glb` and `assets/models/hero/colt_hero.glb`: [Colt Single Action Army .45](https://sketchfab.com/3d-models/colt-single-action-army-45-b02548a3ecb84e3cbcfc6f4e2cf03992) by Guy in a Poncho (@ponchoguy). Eli's revolver. Changes: split in Blender into its working parts (cylinder, hammer, trigger, loading gate, ejector) by `tools/blender/build_hero_colt.py`, re-finished as blued steel.
- `assets/models/sk/revolver_animated.glb` and `assets/models/hero/arms_albedo.png`: [revolver animated](https://sketchfab.com/3d-models/revolver-animated-a34b6d0ddc774744bc3567d6afc0878f) by DJMaesen (@bumstrum). Eli's first-person arms. Changes: the rig's own revolver hidden, gloves and sleeves re-coloured as leather and wool, arms driven by inverse kinematics (`scripts/world/view_arm_ik.gd`), hand shapes for the reload taken from its animation.
- `assets/models/sk/gunnar_gunslinger.glb`: [Gunnar the Gunslinger (rigged, motions)](https://sketchfab.com/3d-models/gunnar-the-gunslinger-rigged-motions-1bb1864f3e414215850e3b37d3c65db2) by tegnemaskin. The Cinder Marshal, and the donor of the walk and idle motions.
- `assets/models/sk/zombie.glb`: [Zombie](https://sketchfab.com/3d-models/zombie-d90abce6a5134cc4a853d4ae925d2c03) by patromes. The Bell-Wraith Foreman.
- `assets/models/sk/mara/`: [.Fuse Woman 1](https://sketchfab.com/3d-models/fuse-woman-1-c6436897da494b4e8e1f8188aea620c6) by Leonardo Carvalho (@livrosparacriancas). Mara.
- `assets/models/sk/creepy_villager.glb`: [Creepy Village Man - Horror Character](https://sketchfab.com/3d-models/creepy-village-man-horror-character-148bfb493e3047b9a593695688ed10ce) by atomizr. Undead townsfolk (husks).
- `assets/models/sk/western_cowboy_rigged.glb`: [Western Cowboy (Rigged)](https://sketchfab.com/3d-models/western-cowboy-rigged-160bf043b71c458984c81c717b7483c9) by human being (@stevedaman). Undead townsfolk (husks).
- `assets/models/sk/zombie_miner.glb`: [zombie miner](https://sketchfab.com/3d-models/zombie-miner-3ab54aae47d047febe704b6ad8cd182e) by velesi (@velesiperun). Dead miners lying in the mine.
- `assets/models/actors/husk_drover.glb`: [Cowboy - western 01](https://sketchfab.com/3d-models/cowboy-western-01-9df692aa75c24fbe9ec695f5626a1cb7) by ALTEREGO (v.a.c.u.u.m.), CC BY 4.0, reduced and rigged, with the skull of velesi's zombie miner.
- `assets/models/actors/`: the Foreman (zombie miner by velesi, rigged), the outlaw husk (Gunnar by tegnemaskin with the miner's skull), the Undertaker and the Hollow Choir (Sandoval's body and skeleton with hats, coats, robes, masks and crowns modelled for this project), built by `tools/blender/build_characters.py`.
- `assets/models/actors/mara.glb`: Mara's body and skeleton from .Fuse Woman 1 by Leonardo Carvalho (above), with her 1891 clothes, shawl and boots modelled for this project.
- `assets/models/town/interiors.glb`: every piece of furniture and yard gear in the saloon, store, jail and frontier sites, modelled for this project in `tools/blender/build_interiors.py`; wood, cloth and metal surfaces are Poly Haven scans (CC0).
- Revolver mechanism sounds in `audio/sfx/colt_*.wav` (hammer, cylinder, gate, ejector, rounds, brass, shot tail): original, synthesized for this project by `tools/synth_sfx.py`.

All cutscenes play live in the engine (`scripts/world/cine_director.gd`): camera work across the real levels with the characters above. No generated video is used. The bell toll and the knocks are original, synthesized by `tools/synth_cine_sfx.py`.

## Sound, voice, night and the Ash Bell (v1.4, Blind Dragon Studios)

- `assets/models/sk/bell_src/` and the rig in `assets/models/sk/bell/`: [Bell near Udzo Monastery](https://sketchfab.com/3d-models/bell-near-udzo-monastery-07e610e8be7444ba89fb7a6f6a404c86) by Nik (@nikska), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The chapel's Ash Bell. Changes: cut into beam, bell body and clapper by `tools/bake_bell.gd` so the bell swings and the clapper strikes on its own.
- Sky `assets/hdri/qwantani_dusk_2_puresky.hdr`: Poly Haven, CC0. Red Hollow after sundown.
- `audio/sfx/`: gunfire, revolver mechanics, footsteps on dirt and boards, husk groans, hits, attacks and deaths, boss roars, bell tolls, grave rising, lantern and fire crackle, crows, wind and mine ambience were generated with ElevenLabs sound effects for this project, then trimmed, levelled and split into variations. These replace the earlier synthesized sounds.
- `audio/sfx/tonic_drink.ogg`, `flask_burst.ogg`, `ground_slam.ogg`, `headshot_crack.ogg`, `enemy_shot.ogg`, `saloon_doors.ogg`, `saloon_piano.ogg`: ElevenLabs sound effects made for this project.
- `audio/vo/`: all spoken lines (Eli, Mara, the Cinder Marshal, the Foreman) were performed with ElevenLabs voices for this project.
- Music added in v1.4: "Ash on the Wind," "Six Chambers," "Boot Hill Rises" and "The Red Vein," composed with ElevenLabs Music for this project. The full score, with track notes, is in `data/soundtrack.json` and ships as MP3s through `tools/build_ost.py`.
- Night dressing in `scripts/world/night_town.gd` (street lanterns, lamplit interiors, fire barrels, embers, smoke and wet-mud decals) is original procedural art.

## Animation and Chapter III (v1.5, Blind Dragon Studios)

- `assets/anim/ual1.glb`, `assets/anim/ual2.glb`: **Universal Animation Library** and **Universal Animation Library 2** by **Quaternius** (quaternius.com), CC0 1.0. Retargeted at runtime onto every character: zombie walk, idle, claw attack, hit reactions, deaths, rising from the grave, spade swings, Mara's idles.
- Chapter III ("Lights in Red Hollow"): signal fires, the Undertaker, the chapel crypt and the chapter art are original to this project, built and rendered in Godot.

## The frontier (v1.7, Blind Dragon Studios)
All Sketchfab models below are licensed **CC BY 4.0** (https://creativecommons.org/licenses/by/4.0/). They were rescaled and placed; the windmill was retextured with Poly Haven CC0 wood.
- `assets/models/sk/horse/horse.glb`: "Horse" by **henry_7** (sketchfab.com/3d-models/a6f860e43e364619bccb174a1ac7d0c9). Eli's horse.
- `assets/models/sk/sites/us_mail_stagecoach.glb`: "US Mail Stagecoach" by **choppar** (sketchfab.com/3d-models/17d0e94cc0ef4691a0a088ccc33f9b19). The overturned stage at the way station.
- `assets/models/sk/sites/old_west_windmill_water_tower.glb`: "Old West Windmill & Water Tower" by **DanielGrps** (sketchfab.com/3d-models/d1713e0e1d2642a88e1d243650e4869d). Dry Creek Ranch.
- `assets/models/sk/sites/covered_wagon.glb`: "Covered Wagon" by **Chenchanchong** (sketchfab.com/3d-models/b56b6e34f80a49aca7f5dba3ad72f544).
- `assets/models/sk/sites/old_wooden_shed.glb`: "Old Wooden Shed" by **donnichols** (sketchfab.com/3d-models/761c0879b18041e1a42bc10de88d2228).
- `assets/models/sk/sites/wooden_log_cabin.glb`: "Wooden Log Cabin" by **donnichols** (sketchfab.com/3d-models/21bf3df011b147598cdb43fea839cef7).
- `assets/models/sk/sites/wooden_cabin.glb`: "Wooden Cabin" by **donnichols** (sketchfab.com/3d-models/c90674a377864ac1b8fd141ad1917ee3).
- `assets/models/sk/sites/outhouse.glb`: "Outhouse" by **Strifey7** (sketchfab.com/3d-models/545355086dbb4b789a9cfe09d0ad5efe).
- `assets/models/sk/sites/old_0_4_0_steam_locomotive.glb`: "Old 0-4-0 Steam Locomotive" by **steve_Emfore** (sketchfab.com/3d-models/c42f25796d924a15a77c37f88c5a958f). The engine at the railroad cut.
- `assets/models/sk/sites/english_oak_set.glb`: "3 English Oak Set (Quercus Robur)" by **Yag1z** (sketchfab.com/3d-models/750fac732a8c453e9dd748f1396275fa). The hanging tree and the bare oaks across the basin.
- `assets/models/sk/sites/southern_gothic_western_prop_kit.glb`: "Southern Gothic Western Prop Kit" by **PickledCactusAlan** (sketchfab.com/3d-models/da9a2112e0ce449b99782e998a241bd6).
- Poly Haven CC0 textures `clay_plaster`, `clay_block_wall`, `clay_roof_tiles_02` (San Bartolo Mission).
- `assets/models/frontier/frontier_sites.glb`: the mission ruin and its bell, mine portal, headframe, tents, survey transit and stakes, track, handcar, corral, trough, bounty board, noose, cinder-silver and bell fragments, built by `tools/blender/build_frontier_sites.py`.
- The basin terrain, its heightmap and the journal map are generated by `scripts/world/frontier*.gd`; ground and plant scans are Poly Haven CC0.


## Side jobs (v1.8, Blind Dragon Studios)
- `assets/textures/pbr/rough_linen/`: "Rough Linen" from **Poly Haven** (polyhaven.com/a/rough_linen), **CC0**. Tent canvas at the railroad camp.
- Sealed shaft, tower key, letter bundle and bounty tag in `frontier_sites.glb`: modelled in Blender by Blind Dragon Studios.
- Side-job voice lines for Eli and Wren generated with ElevenLabs for this game.

## Chapter IV: Cinder Rest (v1.9, Blind Dragon Studios)
- `shaders/ash_coat.gdshader` and `shaders/cavern_rock.gdshader`: the ash that buries the old town and the ember-veined cavern roof, written for this game (rock textures from Poly Haven, CC0).
- `scripts/world/chapter4.gd`: the buried town, crypt stair, cavern, markers, candles and the Choir's waves.
- The Hollow Choir and the Deacon use "Creepy Villager" (already credited above) with a new robe tint, and Quaternius Universal Animation Library moves (CC0).
- Voice lines for Mara, Eli, the Deacon and the Choir generated with ElevenLabs for this game.

## Chapter V: The Choir, and the desert spirits (v1.9, Blind Dragon Studios)
- `scripts/world/chapter5.gd`: the Choir's patrols, lantern sight, takedowns, alarm bells and the Cantor fight.
- `shaders/fork_shockwave.gdshader`, `shaders/screen_shock.gdshader`, `shaders/candle_flame.gdshader` and `shaders/desert_spirit.gdshader`: the Cantor's tuning-fork shockwave, its screen refraction, candle flames and the ember-light spirit bodies, written for this game.
- Poly Haven scans (CC0, polyhaven.com): brass_candleholders, wooden_candlestick, vintage_wooden_drawer_01, small_wooden_table_01, rusted_spade_01, postcard_set_01, treasure_chest.
- Spirit animals: "Fox", "Wolf" and "Stag" by Quaternius (CC0), via poly.pizza.
- Spirit owl: "Great horned owl" by Poly by Google, licensed CC BY 3.0 (https://creativecommons.org/licenses/by/3.0/), via poly.pizza. Changed: rendered with an original ember-light shader.
- Voice lines for Mara, Eli, the Cantor, the Choir and the four desert spirits generated with ElevenLabs for this game. Fork, handbell, takedown and shockwave sounds generated with ElevenLabs; the spirit hum was synthesised for this game.

## Chapter VI: Sandoval's Confession (Blind Dragon Studios)
- `assets/models/sk/sandoval.glb`: [old man in coat - human riged model](https://sketchfab.com/3d-models/old-man-in-coat-human-riged-model-e8052f5928ef42f1ae5b5af02eb1a36b) by Kasit Studio (@kasit), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Father Sandoval, with duller cloth materials and animations retargeted from the Universal Animation Library.
- Voices for Father Sandoval ("Michael Moody"), the Precentor ("Jacob L."), Eli, Mara and Wren generated with ElevenLabs. The arc-lamp hum and knife-switch sounds were made for this game with ffmpeg from synthesised tones and the game's own revolver foley.

## The Long Night (Christmas and New Year event)
- `assets/models/town/winter.glb`: the pine and its star, six keepsakes, garlands, wreath, snowman, presents, sleigh, rocket rack, drifts, icicles and candle, built by `tools/blender/build_winter_props.py` from Poly Haven CC0 textures.
- `scripts/world/winter.gd`, `scripts/vfx/fireworks.gd`, `shaders/tree_flames.gdshader` and `shaders/holly_engraving.gdshader`: written for this game.
- The sleigh's team is the "Stag" by Quaternius (CC0), as used for the desert spirits.
- "Silent Night" (Gruber and Mohr, 1818), "Auld Lang Syne" (traditional) and "Jingle Bells" (Pierpont, 1857) are public-domain songs. These recordings, "The Long Night", the voice lines and the snow, candle and firework sounds were generated with ElevenLabs for this game.

## Chapter VII: Number Nine (Blind Dragon Studios)
- `assets/models/train/number_nine.glb`: the locomotive with its rods and bell, tender, ore flats, diner, mail car, coach and caboose, their furniture, the halt, telephone, semaphore, tunnel and trestles, built by `tools/blender/build_train.py` from Poly Haven CC0 textures. The Conductor is dressed by `tools/blender/build_characters.py`.
- `scripts/world/number_nine.gd`, `rail_country.gd`, `ghost_train.gd`, `chapter7.gd` and `shaders/rail_ground.gdshader`: written for this game.
- "Number Nine" and "Never Lost a Passenger", the voices of Ambrose Vail, Daniel Wren and the passengers, and the train, whistle, bell, telephone, telegraph and ticket punch sounds were generated with ElevenLabs for this game.

## Chapters VIII to X (Blind Dragon Studios)
- `assets/models/foundry/foundry.glb`: Tolland Bell Works, inside and out, its furnaces, ladles, moulds, gantries and bells, built by `tools/blender/build_foundry.py` from Poly Haven CC0 textures.
- `assets/models/salt/salt.glb`: Saltwell's salt works and arch, the cut passage and stair, salt columns and crystals, the Great Bell, its frame, rope and clapper, built by `tools/blender/build_salt.py` from Poly Haven CC0 textures.
- `assets/models/actors/`: the Smelter, Mayor Pell, the Bellwright, Tolland, the clerk, the townsfolk and the conductor are dressed and re-modelled in Blender by `tools/blender/build_characters.py` on the credited Sketchfab bodies above ("old man in coat" by Kasit Studio, CC BY 4.0, and the miner body).
- `scripts/world/late_chapter.gd`, `chapter8.gd`, `chapter9.gd`, `chapter10.gd`, `epilogue.gd`, `boss_fury.gd` and the shaders `boss_aura`, `strike_mark`, `molten` and `hot_metal`: written for this game.
- The seven new music tracks, the new voices and the foundry, salt and bell sounds were generated with ElevenLabs for this game.

## Version 3.1: the town dog, things to open and things to turn over
- `assets/models/animals/dog.glb`: "Dog" by LastDies (https://sketchfab.com/lastdies), https://sketchfab.com/3d-models/dog-3207e243f9bb42ffa33ee8a2c67eaeb4, CC BY 4.0 (http://creativecommons.org/licenses/by/4.0/), taken from the Objaverse copy. Reduced, re-rigged and animated for this game by `tools/blender/build_dog.py`.
- `assets/models/town/lootables.glb`: strongbox, safe, desk, dresser, cupboards, trunk, cash register, stove, satchel, coat, doors and the small things in them, built by `tools/blender/build_lootables.py` from Poly Haven CC0 textures.
- `assets/models/hero/keepsakes.glb` and `assets/models/hero/cards/deck.jpg`: the things Eli turns over and the deck of cards, built by `tools/blender/build_keepsakes.py` and `tools/blender/keepsake_plates.py`.
- Portraits on the photograph, the wanted poster, the locket and the court cards, all from Wikimedia Commons and re-toned:
  - "Unidentified woman (front of undated cabinet card)", scanned by William Alden, public domain. https://commons.wikimedia.org/wiki/File:Unidentified_woman_(front_of_undated_cabinet_card)_(54422077792).jpg
  - "Man wearing western style hat", tintype of about 1865, George Eastman House, no known copyright restrictions. https://commons.wikimedia.org/wiki/File:Man_wearing_western_style_hat_(4420695512).jpg
  - "Portrait of an unidentified man, seated and wearing a hat (I0024800)", 1870s, Alvin D. McCurdy fonds, Archives of Ontario, public domain. https://commons.wikimedia.org/wiki/File:Portrait_of_an_unidentified_man,_seated_and_wearing_a_hat_(I0024800).tiff
- Handwriting on those things: La Belle Aurore by Kimberly Geswein, SIL Open Font License 1.1, set into the pictures (the font file itself is not shipped).
- `assets/models/actors/`: the people of Red Hollow `tull`, `ruskin`, `emmett`, `dobbs`, `jory`, `quill`, `hester`, `ines`, `nell`, `odette` and the dead deputy `cole`, dressed and re-modelled by `tools/blender/build_townsfolk.py` on the bodies credited above: the men on "old man in coat" by Kasit Studio (CC BY 4.0), the women on .Fuse Woman 1 by Leonardo Carvalho, the deputy's skull from velesi's zombie miner.
- `assets/models/actors/`: the wanted dead of the bounty papers `teague`, `hollow`, `loomis_cal`, `loomis_roy`, `kate`, `ketteridge` and `boone`, dressed and re-modelled by `tools/blender/build_outlaws.py` on the same credited bodies.
- `assets/models/hero/` Colt parts, finishes, engravings, charms and rounds: `tools/blender/build_colt_parts.py`. Horse gear and coats: `tools/blender/build_horse_gear.py` on the credited horse. Shooting range: `tools/blender/build_range.py`. Town life (crows, laundry, brush, apple and the like): `tools/blender/build_town_life.py`. All with Poly Haven CC0 textures.
- The voices of the townspeople, the clients of the side jobs and the bounty clerk, Eli's new lines, and the door, drawer, lock, coin, dog, card, shell, range and special-round sounds of 3.1 were generated with ElevenLabs for this game.

## Version 3.0 (Blind Dragon Studios)
- `assets/models/town/chapel.glb`: the chapel inside and out, its gallery, tower, pews, altar, windows, crypt slab, stair, passage and ossuary, built by `tools/blender/build_chapel.py` from Poly Haven CC0 textures.
- `assets/models/town/rooms.glb`: the rooms and furniture of the saloon, hotel, general store, gunsmith's and depot, built by `tools/blender/build_rooms.py` from Poly Haven CC0 textures. The depot itself was rebuilt in `tools/blender/build_town.py`.
- `assets/models/actors/eli*.glb`, `wren.glb` and `barkeep.glb`: dressed and re-modelled by `tools/blender/build_characters.py` on the credited Sketchfab bodies above (CC BY 4.0).
- `assets/credits/`: ink drawings for the closing credits, made from scenes in the game by `tools/ink_sketch.py`.
- "What the Harmonica Knew", "One More Day", the new "Last Morning", the trailer's score, the townspeople's voices, and the rope, slab, lever, chapel door, hoof, stone footstep and pen sounds were generated with ElevenLabs for this game.

## Built in-house (Blender, 2026)
- `assets/models/cinder/siege_props.glb`: Wren's carbon arc lamp, the oak switch box with its brass knife switch, wagon-bed barricades and spoked wheels, built by `tools/blender/build_siege_props.py` from Poly Haven CC0 textures.
- `assets/models/cinder/cinder_props.glb`: lift cage and lever, workbench, stone stair, oak beam, candle clusters, town sign, broken bell mould, lectern, open book, fork case, tuning fork, cloth-simulated coat, crypt collar, door and steps, miner's hat and the Choir roll, built by `tools/blender/build_cinder_props.py` from Poly Haven CC0 textures.
- `assets/models/boot_hill/boot_hill_kit.glb`: graves, crosses, headstones, picket fence, gate and spade, built by `tools/blender/build_boot_hill.py` from Poly Haven CC0 textures and scanned stones (namaqualand_stones_01, namaqualand_rocks_01).
- `assets/models/frontier/frontier_props.glb`: lamp posts, telegraph poles, fire barrels, signal braziers, bell frame and ammo crates, built by `tools/blender/build_frontier_props.py` from Poly Haven CC0 textures.
- `assets/models/town/red_hollow_town.glb`: the eight Main Street buildings (saloon, general store, sheriff, hotel, bank, barber, smithy, livery) with clapboard siding, false fronts, porches and balconies, built by `tools/blender/build_town.py` from Poly Haven CC0 textures.
- `assets/models/mine/mine_kit.glb`: the Red Vein gallery rock shell, floor, timber sets, lagging and track, built by `tools/blender/build_mine_kit.py` from Poly Haven CC0 textures.
- `assets/brand/the_ash_bell.ico` and the installer art: made from the game logo and in-engine renders.
- `addons/terrain_3d`: Terrain3D by Tokisan Games, MIT licence.

## Fonts
- `assets/fonts/Rye-Regular.ttf`: Rye by Nicole Fally, SIL Open Font License 1.1 (`assets/fonts/OFL-Rye.txt`). Used for the storefront signs.

## Tools
- The Windows installer is our own (`tools/installer/custom/`). Versions up to 1.10 used Inno Setup by Jordan Russell and Martijn Laan (`tools/installer/ashbell.iss`).

- The saddle, holster, horse-pat, coat, ladder-rung, grab-iron, seat, ore-cart and lift-cage sounds of 3.1 were generated with ElevenLabs for this game. The water tower, hay barn, mine staging, bar stools and camp logs are modelled in `tools/blender/build_climbs.py`.
