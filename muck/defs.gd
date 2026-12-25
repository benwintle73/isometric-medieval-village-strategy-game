class_name D
## Every number and every word of the campaign.

const S := 56                    # the map is square
const DAY := 60.0                # seconds
const DAYS := 2                  # per season
const SEASONS := ["Spring", "Summer", "Autumn", "Winter"]
const YEAR := DAY * DAYS * 4
const NIGHT := 0.70              # the fraction of a day at which it gets dark
const AGE := 1.0 / 11.0          # years lived per second
const ADULT := 18.0
const OLD := 62.0

const MEAL := [3, 6, 10, 16]     # what a meal costs, by price
const PRICES := ["Cheap", "Fair", "Dear", "Robbery"]
const PRICE_MOOD := [14, 0, -20, -46]
const TAX := [0, 4, 9, 18]
const TAXES := ["None", "Low", "High", "Cruel"]
const TAX_MOOD := [6, 0, -16, -36]

const B := {
	"hut": {"name": "Hut", "w": 2, "h": 2, "cost": 50, "wood": 15, "stone": 0, "hp": 120, "work": 7.0, "say": "One couple and up to four children. No hut, no babies."},
	"well": {"name": "Well", "w": 1, "h": 1, "cost": 35, "wood": 0, "stone": 8, "hp": 150, "work": 5.0, "say": "Everybody drinks. Nobody asks what the bucket brought up."},
	"coop": {"name": "Hen House", "w": 2, "h": 2, "cost": 45, "wood": 10, "stone": 0, "hp": 80, "work": 6.0, "say": "Eggs all year. The quickest way to feed people."},
	"pasture": {"name": "Pasture", "w": 5, "h": 4, "cost": 70, "wood": 15, "stone": 0, "hp": 200, "work": 8.0, "say": "Holds five cows. Lead them in, milk them, and leave two alone together for calves."},
	"field": {"name": "Wheat Field", "w": 4, "h": 4, "cost": 25, "wood": 0, "stone": 0, "hp": 1, "work": 0.0, "say": "Tell them to sow each spring. They will never remember."},
	"bakery": {"name": "Bakery", "w": 3, "h": 2, "cost": 80, "wood": 15, "stone": 10, "hp": 140, "work": 9.0, "say": "One sheaf of wheat, two loaves. Bread keeps all winter."},
	"tower": {"name": "Guard Tower", "w": 2, "h": 2, "cost": 90, "wood": 20, "stone": 15, "hp": 260, "work": 11.0, "say": "Turns a farmhand into a soldier for 30 gold."},
	"church": {"name": "Church", "w": 3, "h": 3, "cost": 130, "wood": 25, "stone": 30, "hp": 240, "work": 13.0, "say": "Trains priests. The dead stay where you put them."},
	"wizard": {"name": "Wizard's House", "w": 2, "h": 2, "cost": 140, "wood": 20, "stone": 20, "hp": 160, "work": 13.0, "say": "Trains wizards. Fire, foresight and, in an emergency, a cow."},
}
const HAUL := {"wood": 6, "stone": 6}      # from one tree, from one rock
const CHOP := {"wood": 4.0, "stone": 6.0}
const BUILD := ["hut", "well", "coop", "pasture", "field", "bakery", "tower", "church", "wizard"]
const TRAIN := {"tower": ["soldier", 30], "church": ["priest", 50], "wizard": ["wizard", 60]}

const UNIT := {
	"folk": {"hp": 60, "dmg": 7, "rate": 1.0, "speed": 2.3},
	"soldier": {"hp": 150, "dmg": 15, "rate": 0.8, "speed": 2.6},
	"priest": {"hp": 80, "dmg": 5, "rate": 1.0, "speed": 2.3},
	"wizard": {"hp": 75, "dmg": 11, "rate": 1.3, "speed": 2.2},
	"cow": {"name": "Cow", "hp": 90, "dmg": 0, "rate": 1.0, "speed": 1.5},
	"wolf": {"name": "Wolf", "hp": 55, "dmg": 9, "rate": 0.9, "speed": 3.0},
	"wasp": {"name": "Giant Wasp", "hp": 34, "dmg": 8, "rate": 0.7, "speed": 3.3},
	"zombie": {"name": "Zombie", "hp": 70, "dmg": 11, "rate": 1.3, "speed": 1.15},
	"giant": {"name": "Giant", "hp": 1600, "dmg": 46, "rate": 2.1, "speed": 1.5},
	"nest": {"name": "Wasp Nest", "hp": 260, "dmg": 0, "rate": 1.0, "speed": 0.0},
	"crypt": {"name": "Old Crypt", "hp": 520, "dmg": 0, "rate": 1.0, "speed": 0.0},
}
const SMALL := ["wolf", "wasp", "zombie"]      # what farmhands will take on
const BEASTS := ["wolf", "wasp", "zombie", "giant", "nest", "crypt"]

# who casts it, mana, what it says on the button
const SPELL := {
	"fire": {"name": "Fireball", "by": "wizard", "mana": 35, "say": "Hurts everything where it lands."},
	"see": {"name": "Reveal", "by": "wizard", "mana": 25, "say": "Shows traps and hidden things."},
	"cow": {"name": "Conjure Cow", "by": "wizard", "mana": 90, "say": "Do not ask where it was before."},
	"heal": {"name": "Heal", "by": "priest", "mana": 25, "say": "Mends everyone standing nearby."},
	"smite": {"name": "Smite", "by": "priest", "mana": 30, "say": "Zombies take this very badly."},
	"bless": {"name": "Blessing", "by": "priest", "mana": 50, "say": "Cheers the whole village up. Babies follow."},
}

const BOYS := ["Bartholomew", "Montgomery", "Maximilian", "Archibald", "Cornelius", "Ignatius", "Thaddeus", "Peregrine", "Leopold", "Augustus", "Reginald", "Mortimer", "Horatio", "Ferdinand", "Algernon", "Octavius", "Percival", "Humphrey", "Balthazar", "Ptolemy", "Barnabas", "Crispin", "Lysander", "Roderick"]
const GIRLS := ["Wilhelmina", "Persephone", "Anastasia", "Guinevere", "Gwendolyn", "Philippa", "Henrietta", "Clementine", "Evangeline", "Seraphina", "Theodora", "Cordelia", "Arabella", "Georgiana", "Marguerite", "Rosalind", "Esmeralda", "Josephine", "Penelope", "Araminta", "Millicent", "Constance", "Euphemia", "Winifred"]
const COUPLES := [["Ben", "Sonia"], ["Nathan", "Hayley"]]      # found every village. They are for each other and nobody else, ever
const DAUGHTERS := ["Ruby", "Ella", "Tahlia", "Jazmin"]          # the first girls born. Grown up, they may settle down with anyone not spoken for. The rude jokes leave them out

const GROWN := ["love", "baby", "milk", "fight", "soldier", "wizard", "priest", "select", "pester", "idle", "chop", "mine", "pardon", "nookie"]     # not in front of the children
const TALK := {
	"nookie": ["Hey heyyy!", "Wahey!", "Oi oi!", "Ooh, you devil!", "Mind the candle!", "Not with the cow watching!"],
	"pardon": ["Pardon me.", "Better out than in.", "It was the cow.", "Who stepped on a duck?", "Ooh, that one had a tune.", "That's the turnips talking.", "Did somebody tread on a frog?"],
	"chop": ["Timber!", "Sorry, tree. It's you or the hut.", "Nice bit of wood, that.", "I've been eyeing you up, tree.", "Stand back! I've no idea where it'll land.", "I'm a lumberjack now. Mother will weep."],
	"mine": ["Rocks. My favourite.", "This one looks like the King.", "I hit it. It hit back.", "Hard work, rocks. Clue's in the name.", "Thick as a brick? I'll show you a brick."],
	"select": ["What now?", "Ooh, my back.", "I were just about to.", "Yes, m'lord?", "You called for me?", "I weren't doing nothing.", "Is it dinner?", "If it's about the smell, it weren't me.", "This had better be good.", "I was having a lovely sit down.", "Make it quick, I've left the pig in charge.", "Is this about the vicar's trousers?", "I'm not as daft as you look.", "Whatever it was, the goat did it."],
	"order": ["Right you are.", "If I must.", "On my way now.", "Lovely. Walking.", "Can do.", "Off I trot, then.", "I'll go. My legs won't like it.", "You're the one with the hat.", "Walking. It's what I trained for.", "I'd rather not, but here I go.", "Over there? But I live over here."],
	"fight": ["Have at it!", "Mind the face!", "I'll fetch it one!", "Right in the turnips!", "Come here and be hit!", "I've got a stick and no sense!", "This is for my cabbages!", "My wife hits harder than you!", "I'll knock you into next Tuesday!"],
	"hungry": ["I could eat a hedge.", "Me belly thinks me throat's been cut.", "Is there an egg going?", "I licked a turnip. It licked back.", "I've started looking at the cat.", "My dinner had eyes. It winked."],
	"thirsty": ["Dry as a vicar's joke.", "I'd drink a puddle.", "Water! Or cider.", "My tongue's like a badger's doormat.", "I'd wring out a sock for a drink."],
	"dear": ["How much for an egg?!", "Daylight robbery, that is.", "I'll be paying that off till I'm dead.", "That much? Does it come with a cow?", "I only want to eat it, not marry it.", "For that price it should cook itself."],
	"love": ["Evening, gorgeous.", "Fancy a look at my turnips?", "You smell almost clean.", "Get your clogs off, you've pulled.", "I've had a wash. Both ends.", "Come and see my big marrow.", "You've lovely teeth. Both of them.", "Close the shutters, the goat's looking.", "I'll show you mine if you hold the ladder."],
	"baby": ["It's got my nose!", "Another one!", "It were the cold nights.", "Only came in to get warm!", "That's what comes of long winters.", "It looks like the milkman.", "Nine months ago we ran out of candles."],
	"cow": ["Come on, Buttercup!", "This way, you daft lump.", "Come along, girl!", "Move your rump, your ladyship.", "Come on, you great leather sofa.", "Don't look at me like that, Buttercup."],
	"milk": ["Hold still, love.", "Cold hands, sorry.", "Nice weather for your udders.", "Wrong one. Sorry, Derek."],
	"scared": ["Run for it!", "It's got teeth!", "Not the face!", "Every man for himself! And I'm first!", "I've just remembered I'm a coward!", "Eat him, he's fatter!"],
	"idle": ["Nice bit of mud, that.", "Turned out grey again.", "I had a dream about cheese.", "You've got something in your beard.", "My cousin married a goose.", "I've got a rash shaped like Wales.", "Who put this mud here?", "The vicar's been at the cider again.", "I'm saving my bath for Easter.", "I married for love. Should've asked for a pig.", "I trod in something. It trod back.", "They say there's a world past that hedge.", "Mother said I'd amount to nothing. Look at me!", "I had a thought once. Didn't care for it.", "That goat knows something.", "It's not a smell, it's a tradition.", "I only came out here for a wee."],
	"soldier": ["Pointy end first.", "Point me at it.", "Ready, m'lord.", "I've been stabbed in worse places.", "Is this the pointy end? Ow. Yes.", "My sword's bigger than his.", "I joined for the hat."],
	"wizard": ["I foresaw you clicking me.", "Mind the robe.", "It's all in the wrists.", "I'm not drunk. I'm mystical.", "I turned my last wife into a newt. She's happier.", "Want to touch my staff?", "I can see your future. Wear a hat."],
	"priest": ["Bless this mess.", "Peace be upon thee, mostly.", "Have you tried repenting?", "Confess! Leave in the good bits.", "That was holy water. I thought it was gin.", "Thou shalt not. Well, not on a Sunday.", "The Lord loves you. Somebody has to."],
	"kid": ["Are we there yet?", "I found a frog!", "I'm telling Mum.", "Why has the cow got five legs?", "I ate a worm. Then I ate his friend.", "Dad says you're a big turnip.", "I put the frog in Dad's hat.", "I'm not crying, I've got mud in it."],
	"cold": ["I can't feel me toes.", "Colder than a witch's elbow.", "My nose fell off. I put it back.", "I'm wearing everything I own. And the cat."],
	"homeless": ["A roof would be nice.", "I slept in a hedge.", "The hedge snores.", "I've been sleeping with the pigs. They complained."],
	"pester": ["Stop poking me!", "Do that again and I'll bite.", "You're worse than my mother.", "Buy me a drink first.", "Ooh! Do that again.", "Have you got nothing better to do?", "That's my bum, that is."],
	"idle_m": ["My wife ran off with a scarecrow.", "He's a better listener, she says.", "I've a mighty scythe. Ask anybody.", "I lost my trousers. Then I lost the bet.", "It's the cold weather. It's normally bigger."],
	"idle_f": ["My husband's like bread. Thick and slow to rise.", "He said he'd fix the roof. That was three kings ago.", "All men are the same. Some have a cow.", "I've seen bigger marrows on a sparrow.", "I asked for a ring. He gave me ringworm."],
}

# ------------------------------------------------------------------ the campaign

const M := [
	{"id": "banished", "name": "Banished", "at": Vector2(0.13, 0.76), "seed": 11, "gold": 260, "men": 2, "women": 2, "cows": 3, "tame": 0,
		"build": ["hut", "well", "coop", "pasture"], "have": ["hut", "well"], "wild": 0,
		"goal": [["people", 7], ["cows", 4]],
		"letter": "To whom it may concern (you),\n\nYou were asked whether the King looked fat in his new armour. You said \"compared to what?\"\n\nYou are therefore banished to Lower Muckle, which has two couples, some loose cows and a smell. Make something of it. Grow the village to seven people and get four cows behind a fence, and His Majesty may forget why he is cross.\n\nKing Osbert the Loud",
		"won": "The King has forgotten why he was cross. He is now cross about something else."},
	{"id": "rent", "name": "The Rent Is Due", "at": Vector2(0.30, 0.55), "seed": 27, "gold": 300, "men": 3, "women": 3, "cows": 4, "tame": 0,
		"build": ["hut", "well", "coop", "pasture", "field", "bakery", "tower"], "have": ["hut", "well", "coop"], "wild": 1, "raid": ["wolf", 110.0, 1],
		"goal": [["gold", 900], ["people", 10]],
		"letter": "Dear Peasant-in-Chief,\n\nHis Majesty is delighted that you are thriving, because it means you can pay rent. Nine hundred gold will do, with ten people left alive to be grateful.\n\nYou make money the way everybody does, by selling people things they cannot live without. Set the price of food as high as you dare. They will tell you when it is too high. Then they will leave.\n\nThere are wolves. We should have mentioned the wolves.\n\nThe Royal Treasury",
		"won": "The Treasury thanks you for your generous and entirely voluntary contribution."},
	{"id": "teapot", "name": "The King's Teapot", "at": Vector2(0.46, 0.72), "seed": 38, "gold": 380, "men": 3, "women": 3, "cows": 4, "tame": 2,
		"build": ["hut", "well", "coop", "pasture", "field", "bakery", "tower"], "have": ["hut", "hut", "well", "coop"], "wild": 1, "raid": ["wolf", 150.0, 2],
		"find": "teapot", "guard": ["nest"], "goal": [["item", "teapot"], ["people", 10]],
		"letter": "Urgent,\n\nHis Majesty has lost his teapot. It was last seen being carried off by a wasp. The wasp was the size of a pig.\n\nTrain some soldiers. Take more than you think. Bring back the teapot and, if at all possible, the soldiers.\n\nThe Keeper of the Royal Crockery",
		"won": "Tea has been served. It tasted of wasp. His Majesty had two cups."},
	{"id": "dead", "name": "The Dead of Winter", "at": Vector2(0.62, 0.46), "seed": 44, "gold": 450, "men": 4, "women": 4, "cows": 4, "tame": 2,
		"build": ["hut", "well", "coop", "pasture", "field", "bakery", "tower", "church"], "have": ["hut", "hut", "well", "coop"], "wild": 0, "raid": ["zombie", 60.0, 2],
		"guard": ["crypt"], "goal": [["kill", "crypt", 1], ["people", 12]],
		"letter": "To the living,\n\nThe residents of the old crypt have been getting up at night and wandering into the village for a bite. The villagers were the bite.\n\nBuild a church. A priest can send them back to bed. When you are strong enough, knock down the crypt by daylight. They are very much not morning people.\n\nThe Bishop, from a safe distance",
		"won": "All quiet. Please keep the church. It is holding the lid on."},
	{"id": "shovel", "name": "The Sacred Shovel", "at": Vector2(0.75, 0.68), "seed": 59, "gold": 500, "men": 4, "women": 4, "cows": 5, "tame": 2,
		"build": ["hut", "well", "coop", "pasture", "field", "bakery", "tower", "church", "wizard"], "have": ["hut", "hut", "well", "coop"], "wild": 1, "raid": ["wolf", 130.0, 2],
		"find": "shovel", "guard": ["nest"], "traps": 16, "goal": [["item", "shovel"], ["gold", 700]],
		"letter": "Dear Friend,\n\nThe Sacred Shovel lies at the end of a very pleasant valley. Nobody who has walked up it has walked back, on account of the traps.\n\nA wizard can see traps. A wizard can also set fire to things. Be specific about which you want.\n\nBrother Mild, Order of the Reasonably Holy",
		"won": "The Sacred Shovel is home. It turns out it is mostly for digging."},
	{"id": "giant", "name": "Fee, Fi, Fo", "at": Vector2(0.89, 0.30), "seed": 63, "gold": 600, "men": 5, "women": 5, "cows": 6, "tame": 3,
		"build": ["hut", "well", "coop", "pasture", "field", "bakery", "tower", "church", "wizard"], "have": ["hut", "hut", "hut", "well", "coop"], "wild": 1, "raid": ["mix", 110.0, 2],
		"guard": ["giant"], "goal": [["kill", "giant", 1], ["people", 20]],
		"letter": "Farewell,\n\nThere is a giant. He has eaten three knights, two horses and a bandstand.\n\nHis Majesty would like it dealt with and has thought of you at once. Eight soldiers and a wizard would be sensible. Six and a wizard would be a good story. Do it and you may come home.\n\nKing Osbert the Loud",
		"won": "You may come home. You look around at the mud, the cows and the smell, and find that you already are."},
]
