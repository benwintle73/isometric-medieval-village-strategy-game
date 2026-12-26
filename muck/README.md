# Village Havoc

A mission-based medieval village game: couples, cows, wheat, wolves, and a king who writes letters.
Inspired by the village games of the late nineties. Names, writing, code and art here are its own.

Play: https://benwintle73.github.io/isometric-medieval-village-strategy-game/muck/ (phone or computer)

Sixteen missions, in two parts. Chop trees, dig stone, sow in spring, lure cows into a pasture, sell people their own dinner, tax them, train soldiers, wizards and priests, and do not upset the giant.

**Endless** is the other way to play: one village on a bigger map, no missions and no end. Jobs keep arriving (up to three at once), the village grows from a Puddle to a Great City, and every 200 years or so (about forty minutes at normal speed) the buildings, streets and clothes move on: thatch, then brick and slate, then steam and soot, then glass and concrete. It keeps its own save, next to the campaign. See `long.gd`; the later buildings come from `tools/art/ages.py`.

| | Computer | Phone |
|---|---|---|
| Choose | Left click, or drag a box | Tap. Hold a second person to add them |
| Give an order | Right click | Tap the place, cow, beast or building |
| Look around | Right drag or WASD, wheel | Drag, pinch |
| Pause, speed | Space, 1 to 5 | The arrow, top right: Slowest to Fastest |

**Log in** (top right of the title) takes a made-up name and a password, no email, and keeps both villages and the campaign progress in step between phone, tablet and computer. Nobody has to: without it everything stays on the device, and it carries on without internet. `cloud.gd` is the game's end, `tools/cloud.sql` the other: a Supabase database that hands out nothing except through six functions, passwords only as bcrypt. The key in `cloud.gd` is the publishable one.

## From source

Open this folder in Godot 4.8. Rules: `defs.gd sim.gd unit.gd site.gd`. Picture: `view.gd puppet.gd body.gd scan.gd shaders/`. Interface: `hud.gd main.gd`.

    tools/check.sh     every script compiles
    tools/long.sh      the bot plays the endless village through all four ages
    tools/play.sh      a bot plays all sixteen missions (SEED=n another map, IDLE=1 do nothing and lose)
    tools/cloud.sh     two devices and one login, against a stand-in for the server
    tools/rules.sh     fences hold and couples keep to their own, over long games
    tools/hands.sh     real mouse and finger events through the whole game
    tools/era.sh       every change of age: the title, the clothes, the buildings, the tune, and no bubble over another
    tools/want.sh      the hedge witch, the callers at the door and choosing an ambition
    tools/art/         rebuilds the models and textures

## Credits

All CC0: surface scans and plant models from Poly Haven (polyhaven.com); human base mesh, shapes and weights from MakeHuman (makehumancommunity.org).
Voices: every spoken line acted by Qwen3-TTS VoiceDesign (Apache 2.0) from a description of the character, nobody's real voice, `tools/art/act.py` then `voices.py`. `voices/` has them twice: full for computers and tablets, small for phones. After a web export copy both next to index.html.
Pets: two horses, four dogs (the first is always Summer the boxer), two cats, all named, as are the cows. Nothing hurts them. Dogs follow somebody, bark at wolves and bite them. Flower beds and gardens (`flora.gd`, `tools/art/garden.py`) cheer up the huts nearby.
Each age begins with something invented (fire, the wheel, iron, printing, steam, electricity). The change rolls out from the middle of the village and takes the clothes and the buildings with it. Every age has its own tune, `tools/make_music.py`. Clothes are cut by `tools/art/wardrobe.py`, the inventions by `tools/art/invent.py`.
Rivers are drawn, then dug. Bridges go only where they are asked for, straight from bank to bank, and can be turned, moved, widened or taken away (`span.gd`). A bed that meets water fills from it a tile at a time, and one that does not waits for the next shower (`river.gd`, `tools/make_rain.py`).
Jobs and goals fold away behind one button and notices take turns along the bottom, so the village stays in view.
Everybody has a nature, written on their card, and it shows in what they do. A hedge witch calls with an offer, strangers come to the shops, rumours get about, and the village can choose to be a Royal Dairy, a Market Town or a Refuge for Witches.
Every cemetery brings an undertaker, who fetches the dead and buries them: farm cart, glass carriage, motor hearse, modern hearse, one for each age.
The gym makes people stronger and the beauty studio and the barber make them irresistible, so they flirt in passing. A fishing hut by the water brings in food all year. Buildings, hearses and barbells come from `tools/art/town.py`; `tools/shops.sh` tries them all in all four ages.
The icon (`assets/icon.png`, `web/fav.png`) and the two loading pictures (`web/load1.jpg`, `web/load2.jpg`) were supplied for the game. After a web export copy those three from `web/` next to index.html. The folder and the saves keep the first name, `muck`, so nobody loses a village.
Baby, rooster, cow, hen, dog, cat, snores, sneezes, laughs, birds and crickets: real CC0 recordings, by way of ESC-50, `tools/art/field.py`.
Fonts: Alegreya and Grenze Gotisch, SIL Open Font Licence, text in `assets/fonts/OFL.txt`.
