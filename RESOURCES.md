# External resources

- **ShinyPeaberry bitmap font** by Emily Huo, from the [Peaberry Pixel Font v2.0](https://emhuo.itch.io/peaberry-pixel-font) release. Used on the start screen. Only the BMFont descriptor and its atlas image are included in `assets/fonts/`; the font is licensed under the SIL Open Font License 1.1 (see the original download's `OFL.txt`).
- **House.png** by Maeve (Maeve Devs), from [Tiny Farm RPG - Asset Pack [16x16]](https://maevedevs.itch.io/farm-rpg). Included from the free “Farm RPG FREE 16x16 - Tiny Asset Pack” download in `assets/images/`. The creator permits use in commercial and non-commercial projects; assets may not be resold or redistributed.
- **roads2W.png road tileset** from [Road Tiles by Kubi Games](https://kubigames.itch.io/road-tiles). Added to `assets/spritesheets/` as a 64×64 tile spritesheet (the source image is 512×192 pixels, forming an 8×3 grid).
- **Manhole.png** from [Modern Manhole Cover Round Metal Street](https://freepixel.art/asset/modern-city/modern-manhole-cover-round-metal-street_20260217_074251/). Added as an overworld interaction sprite.
- **SewerBackground.png** from [Pixel Art Sewer Background by Lil Cthulhu](https://lil-cthulhu.itch.io/pixel-art-sewer-background). Used as the Sewer scene background.

- **Rat Conglomerate animation** supplied by the project team: [original GIF](assets/sprites/Rat-conglomerate.gif). Frames in `assets/sprites/battle/rat_conglomerate/` were exported from the supplied GIF at its original 0.25-second timing. Idle loops frames 0–3; death plays frames 4–8 once.

- **Battle element symbols** supplied by the project team: [original Elements.gif](assets/sprites/Elements.gif). Exported in frame order as Neutral, Fire, Water, Poison, Electric, Ice, Heal, Boom, Stat Up, and Stat Down under `assets/sprites/battle/elements/`.
- **Side-facing party portraits** use frame 4 of the existing [Kelly](assets/sprites/Sprite-0001.gif), [Elementa](assets/sprites/Elementa.gif), [Torchy](assets/sprites/Bull_party.gif), [Oozui](assets/sprites/Slime_party.gif), [Laminar](assets/sprites/Lizard_party.gif), and [Cristowl](assets/sprites/Owl_party.gif) GIFs.

- **FREE Pixel Combat SFX** by **Helton Yan**, [original pack](https://heltonyan.itch.io/pixelcombat), licensed under [Creative Commons Attribution 4.0 International](https://creativecommons.org/licenses/by/4.0/). A curated set of 28 sounds is included in `assets/audio/sfx/pixel_combat/`, with one variant (001) per selection. Converted to 48 kHz/16-bit PCM WAV, near-silent padding trimmed with a short end fade; source stereo preserved. [Manifest](assets/audio/sfx/pixel_combat/manifest.json) records every original filename and intended use. No endorsement by the creator is implied.

### Sound-effect use

Battle audio uses the `SoundEffects` autoload and a separate `SFX` bus. Its `volume_db` and `muted` properties control sound effects without affecting music. Other scenes can call `SoundEffects.play("item_pickup")`, `SoundEffects.play("coin")`, `SoundEffects.play("interact")`, or the appropriate footstep cue. See the manifest for all cue names. Footsteps and inventory/quest sounds are available for future integration; they do not add those gameplay systems. Sounds are non-looping and have fixed pitch, with no randomized variants.

- **Tiny5** pixel font, from [Google Fonts](https://github.com/google/fonts/tree/main/ofl/tiny5). Used for compact battle names, HP/MP, and status labels. Licensed under the SIL Open Font License 1.1; license included at `assets/fonts/Tiny5-OFL.txt`.
