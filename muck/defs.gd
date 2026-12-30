class_name D
## Every number and every word of the campaign.

static var S := 56               # the map is square; the endless village has a bigger one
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
	"sty": {"name": "Pigsty", "w": 4, "h": 3, "cost": 55, "wood": 12, "stone": 0, "hp": 160, "work": 6.0, "say": "Comes with two pigs. They have piglets, they get fat, and then there is bacon."},
	"fold": {"name": "Sheep Pen", "w": 4, "h": 3, "cost": 60, "wood": 12, "stone": 0, "hp": 160, "work": 6.0, "say": "Comes with two sheep. Clip them for warm coats, and there is cheese."},
	"stable": {"name": "Stable", "w": 3, "h": 2, "cost": 75, "wood": 20, "stone": 5, "hp": 160, "work": 8.0, "say": "Comes with a horse. Horses sleep in it, and pull bigger loads of wood and stone home."},
	"kennel": {"name": "Kennels", "w": 2, "h": 2, "cost": 35, "wood": 10, "stone": 0, "hp": 100, "work": 4.0, "say": "Comes with a puppy. Dogs with a bed bark sooner and bite twice as hard."},
	"field": {"name": "Wheat Field", "w": 4, "h": 4, "cost": 25, "wood": 0, "stone": 0, "hp": 1, "work": 0.0, "say": "Tell them to sow each spring. They will never remember."},
	"bakery": {"name": "Bakery", "w": 3, "h": 2, "cost": 80, "wood": 15, "stone": 10, "hp": 140, "work": 9.0, "say": "One sheaf of wheat, two loaves. Bread keeps all winter."},
	"flowers": {"name": "Flower Bed", "w": 1, "h": 1, "cost": 10, "wood": 0, "stone": 2, "hp": 40, "work": 2.0, "say": "Cheers up the huts nearby. Pick the flowers once it is dug."},
	"garden": {"name": "Garden", "w": 3, "h": 3, "cost": 45, "wood": 10, "stone": 10, "hp": 120, "work": 8.0, "say": "Hedges, a seat and a bath for birds. Everybody nearby cheers up, and they come to sit in it."},
	"mill": {"name": "Watermill", "w": 3, "h": 2, "cost": 95, "wood": 25, "stone": 15, "hp": 170, "work": 10.0, "say": "Stands beside water. Turns wheat into flour, and flour makes half as much bread again."},
	"granary": {"name": "Granary", "w": 2, "h": 2, "cost": 70, "wood": 25, "stone": 5, "hp": 150, "work": 8.0, "say": "Spare food goes in here and does not go off. Keep a cat, because the rats can read."},
	"smoke": {"name": "Smokehouse", "w": 2, "h": 2, "cost": 60, "wood": 15, "stone": 10, "hp": 130, "work": 7.0, "say": "Fish and bacon go in. Half as much again comes out, and it never goes off."},
	"jail": {"name": "Jail", "w": 3, "h": 2, "cost": 80, "wood": 15, "stone": 25, "hp": 200, "work": 9.0, "say": "The constable comes with it. Thieves go in the pillory, and then in the cell, and then they say sorry."},
	"inn": {"name": "Inn", "w": 3, "h": 2, "cost": 85, "wood": 30, "stone": 10, "hp": 170, "work": 9.0, "say": "Strangers sleep in it and pay in the morning. Now and then one leaves by the window, and now and then one stays for good."},
	"green": {"name": "Village Green", "w": 5, "h": 5, "cost": 60, "wood": 10, "stone": 5, "hp": 300, "work": 7.0, "say": "Every feast is held on it from now on. Once a year there is a cheese fair, and people come from miles off to be ill."},
	"playground": {"name": "Playground", "w": 3, "h": 3, "cost": 45, "wood": 20, "stone": 0, "hp": 120, "work": 7.0, "say": "Swings, a seesaw and a slide. The children shriek on it all day, and their parents cheer up, because it is not in the house."},
	"fishing": {"name": "Fishing Hut", "w": 2, "h": 2, "cost": 55, "wood": 15, "stone": 0, "hp": 90, "work": 7.0, "say": "Goes near water. They stand there all day, and now and then there is a fish."},
	"dairy": {"name": "Royal Dairy", "w": 3, "h": 2, "cost": 90, "wood": 25, "stone": 20, "hp": 180, "work": 9.0, "say": "Milk nobody drinks goes to the King at dawn, for gold. The village eats first. He does not know that."},
	"market": {"name": "Market", "w": 3, "h": 2, "cost": 80, "wood": 30, "stone": 10, "hp": 140, "work": 8.0, "say": "Strangers walk in and spend money, here and in the shops. They want to know if it comes in blue."},
	"cot": {"name": "Crooked Cottage", "w": 2, "h": 2, "cost": 70, "wood": 20, "stone": 10, "hp": 120, "work": 7.0, "say": "A witch comes with it. Hens and wheat nearby do better than they should."},
	"gym": {"name": "Gym", "w": 3, "h": 2, "cost": 90, "wood": 20, "stone": 15, "hp": 160, "work": 9.0, "say": "They pay you to lift your own rocks. Whoever goes chops, digs, builds and hits harder, and will want you to look."},
	"beauty": {"name": "Beauty Studio", "w": 2, "h": 2, "cost": 80, "wood": 15, "stone": 10, "hp": 120, "work": 8.0, "say": "Strangers walk in and pay well for it, and now and then one stays for good. The men notice."},
	"barber": {"name": "Barber", "w": 2, "h": 2, "cost": 70, "wood": 15, "stone": 10, "hp": 120, "work": 8.0, "say": "Hair, beards and the odd tooth. Barbers hear everything. He will tell you what is coming."},
	"pub": {"name": "Pub", "w": 3, "h": 2, "cost": 75, "wood": 25, "stone": 10, "hp": 150, "work": 8.0, "say": "They pay for a drink, and then they are no use to anybody for a while. It does cheer them up."},
	"folly": {"name": "Folly", "w": 3, "h": 3, "cost": 200, "wood": 30, "stone": 40, "hp": 400, "work": 14.0, "say": "It is not for anything. It is enormous. Pay for it a storey at a time, and each one is built in the style of the day."},
	"cemetery": {"name": "Cemetery", "w": 4, "h": 3, "cost": 40, "wood": 5, "stone": 15, "hp": 160, "work": 8.0, "say": "The undertaker comes with it. He fetches the dead on his cart and gives them a headstone. Behind a wall, they stay down. Mostly."},
	"hospital": {"name": "Hospital", "w": 3, "h": 2, "cost": 100, "wood": 20, "stone": 15, "hp": 180, "work": 10.0, "say": "The doctor comes with it. Rashes, legs, bellies and things people would rather not discuss."},
	"tower": {"name": "Guard Tower", "w": 2, "h": 2, "cost": 90, "wood": 20, "stone": 15, "hp": 260, "work": 11.0, "say": "Turns a farmhand into a soldier for 30 gold."},
	"church": {"name": "Church", "w": 3, "h": 3, "cost": 130, "wood": 25, "stone": 30, "hp": 240, "work": 13.0, "say": "Trains priests. Fewer of the dead get up."},
	"wizard": {"name": "Wizard's House", "w": 2, "h": 2, "cost": 140, "wood": 20, "stone": 20, "hp": 160, "work": 13.0, "say": "Trains wizards. Fire, foresight and, in an emergency, a cow."},
	# Havoc Mode only
	"wall": {"name": "Wall", "w": 1, "h": 1, "cost": 2, "wood": 3, "stone": 0, "hp": 170, "work": 1.6, "say": "Sharp logs. Draw a line of them with your finger. Keeps out raiders, and most salesmen."},
	"gate": {"name": "Gate", "w": 1, "h": 1, "cost": 10, "wood": 6, "stone": 2, "hp": 240, "work": 3.0, "say": "Opens for your own people, traders and friends. Everybody else has to knock, with an axe."},
	"watch": {"name": "Watchtower", "w": 1, "h": 1, "cost": 60, "wood": 20, "stone": 8, "hp": 220, "work": 7.0, "say": "Sees a long way, shoots at raiders and has a good stare at anybody who might be a spy."},
	"post": {"name": "Guard Post", "w": 2, "h": 1, "cost": 45, "wood": 14, "stone": 5, "hp": 180, "work": 5.0, "say": "There is a bell. When trouble comes near he rings it and every soldier you have comes running."},
}
const WALLS := ["wall", "gate"]
const HAVOC := ["wall", "gate", "watch", "post"]
const HAUL := {"wood": 6, "stone": 6}      # from one tree, from one rock
const CHOP := {"wood": 4.0, "stone": 6.0}
const PENS := ["pasture", "sty", "fold"]           # fenced, with one gate
const FLAT := ["field", "pasture", "sty", "fold", "green", "gate"]  # you can walk over it
const STOCK := ["cow", "pig", "sheep"]
const SAME := ["folly", "dairy", "market", "cot", "flowers", "garden", "cemetery", "sty", "fold", "kennel", "green"]      # built the same way whatever the year
const BUILD := ["hut", "well", "coop", "pasture", "sty", "fold", "stable", "kennel", "field", "bakery", "mill", "granary", "smoke", "fishing", "gym", "beauty", "barber", "pub", "dairy", "market", "inn", "green", "cot", "flowers", "garden", "playground", "hospital", "cemetery", "tower", "jail", "church", "wizard", "folly"]
const ALWAYS := ["flowers", "garden", "cemetery"]      # always allowed, never needed, and the same through the ages
const UNDER := [["Mr Moribund", "He measured you as you walked past."], ["Mr Graves", "It was that or baker."], ["Old Mr Coffin", "Never in a hurry. Nor are his customers."], ["Mr Berry", "He has heard the joke."]]
const VICARS := [["Reverend Pew", "He has lost his trousers. He says it was the wind."], ["Father Goodbody", "He does a wedding in under a minute if he is hungry."], ["Reverend Mumble", "Nobody has ever heard the end of his sermon."], ["Canon Thunder", "He is deaf, so you will hear him coming."]]
const DOCS := [["Dr Leech", "He washed his hands last year."], ["Dr Quill", "She has read half of a book about it.", true], ["Dr Bonesaw", "It is a family name. He hopes."], ["Dr Pox", "She has had most of it herself.", true]]
const CREW := {"undertaker": ["cemetery", UNDER], "vicar": ["church", VICARS], "doctor": ["hospital", DOCS], "witch": ["cot", Hag.NAMES], "guest": ["", Town.NAMES], "police": ["jail", Law.COPS], "fireman": ["", Doom.FIREMEN], "thief": ["", Law.THIEVES], "robot": ["", Robo.NAMES]}      # who comes with which building. A third entry means a woman
const EXTRA := ["dairy", "market", "cot", "fishing", "gym", "beauty", "barber", "pub", "hospital", "sty", "fold", "stable", "kennel", "playground"]      # always allowed, and they change with the ages
const OUTING := {"gym": 9.0, "beauty": 9.0, "barber": 7.0, "pub": 11.0}      # how long each takes
const PLOTS := 13      # one cemetery holds this many
const PRETTY := ["flowers", "garden"]
const TRAIN := {"tower": ["soldier", 30], "church": ["priest", 50], "wizard": ["wizard", 60]}

const UNIT := {
	"folk": {"hp": 60, "dmg": 7, "rate": 1.0, "speed": 2.3},
	"soldier": {"hp": 150, "dmg": 15, "rate": 0.8, "speed": 2.6},
	"priest": {"hp": 80, "dmg": 5, "rate": 1.0, "speed": 2.3},
	"wizard": {"hp": 75, "dmg": 11, "rate": 1.3, "speed": 2.2},
	"cow": {"name": "Cow", "hp": 90, "dmg": 0, "rate": 1.0, "speed": 1.5},
	"undertaker": {"name": "Undertaker", "hp": 100, "dmg": 0, "rate": 1.0, "speed": 1.35},
	"vicar": {"name": "Vicar", "hp": 100, "dmg": 0, "rate": 1.0, "speed": 2.0},
	"witch": {"name": "Hedge Witch", "hp": 100, "dmg": 0, "rate": 1.0, "speed": 1.9},
	"fireman": {"name": "Fireman", "hp": 100, "dmg": 0, "rate": 1.0, "speed": 1.5},
	"police": {"name": "Constable", "hp": 100, "dmg": 0, "rate": 1.0, "speed": 2.2},
	"thief": {"name": "Thief", "hp": 100, "dmg": 0, "rate": 1.0, "speed": 2.2},
	"guest": {"name": "Visitor", "hp": 100, "dmg": 0, "rate": 1.0, "speed": 2.2},
	"doctor": {"name": "Doctor", "hp": 100, "dmg": 0, "rate": 1.0, "speed": 2.2},
	"robot": {"name": "Robot", "hp": 100, "dmg": 0, "rate": 1.0, "speed": 2.6},
	"pig": {"name": "Pig", "hp": 60, "dmg": 0, "rate": 1.0, "speed": 1.5},
	"sheep": {"name": "Sheep", "hp": 50, "dmg": 0, "rate": 1.0, "speed": 1.5},
	"horse": {"name": "Horse", "hp": 100, "dmg": 0, "rate": 1.0, "speed": 1.7},
	"dog": {"name": "Dog", "hp": 100, "dmg": 4, "rate": 0.9, "speed": 2.6},
	"cat": {"name": "Cat", "hp": 100, "dmg": 0, "rate": 1.0, "speed": 1.7},
	"wolf": {"name": "Wolf", "hp": 55, "dmg": 9, "rate": 0.9, "speed": 3.0},
	"wasp": {"name": "Giant Wasp", "hp": 34, "dmg": 8, "rate": 0.7, "speed": 3.3},
	"zombie": {"name": "Zombie", "hp": 70, "dmg": 11, "rate": 1.3, "speed": 1.15},
	"giant": {"name": "Giant", "hp": 1600, "dmg": 46, "rate": 2.1, "speed": 1.5},
	"nest": {"name": "Wasp Nest", "hp": 260, "dmg": 0, "rate": 1.0, "speed": 0.0},
	"raider": {"name": "Raider", "hp": 70, "dmg": 9, "rate": 1.1, "speed": 2.2},
	"camp": {"name": "Enemy Camp", "hp": 800, "dmg": 0, "rate": 1.0, "speed": 0.0},
	"crypt": {"name": "Old Crypt", "hp": 520, "dmg": 0, "rate": 1.0, "speed": 0.0},
}
const PETS := ["horse", "dog", "cat"]          # nothing ever hurts these
## name, then whether she is a she. The first boxer is always Summer
const CALLED := {
	"dog": [["Summer", true, 0], ["Remi", false, 4], ["Bruno", false, 1], ["Biscuit", false, 5], ["Frankie", false, 7], ["Pip", true, 6], ["Rosie", true, 2], ["Duchess", true, 8], ["Tyson", false, 3], ["Meg", true, 4], ["Nugget", true, 6], ["Gravy", false, 9], ["Hank", false, 0], ["Dolly", true, 7], ["Shadow", true, 10], ["Shep", false, 4]],
	"cat": [["Tiddles", false], ["Marmalade", false], ["Soot", true], ["Lady Paws", true], ["Colin", false], ["Mittens", true], ["Kevin", false], ["Pudding", true]],
	"pig": ["Crackling", "Sir Loin", "Hamlet", "Duchess", "Pork Chop", "Gammon", "Percy", "Big Brenda", "Truffles", "Chipolata", "Lord Trotter", "Rasher", "Snouty", "Kevin"],
	"sheep": ["Shaun", "Baabara", "Woolly Jumper", "Mint Sauce", "Lambert", "Fluff", "Ewenice", "Cardigan", "Dolores", "Ramsay", "Sheila", "Nimbus", "Doris", "Merlin"],
	"horse": [["Rebel", false], ["Dobbin", false], ["Clover", true], ["Thunder", false], ["Midnight", true], ["Honey", true], ["Captain", false], ["Bramble", true], ["Trevor", false]],
	"cow": ["Buttercup", "Daisy", "Gertrude", "Bluebell", "Moolissa", "Bessie", "Doreen", "Clementine", "Petal", "Brenda", "Primrose", "Big Sue", "Peaches", "Maureen", "Truffle", "Marigold", "Barbara", "Dumpling", "Heather", "Nora", "Poppy", "Winnie", "Blossom", "Pam", "Custard", "Hilda", "Tulip", "Sheila", "Muffin", "Ethel"]}
const BREED := ["Boxer", "Boxer", "Boxer", "Boxer", "Sheepdog", "Labrador", "Terrier", "Sausage dog", "Greyhound", "Labrador", "Labrador"]      # by look; the first four are boxers in four coats
const SMALL := ["wolf", "wasp", "zombie", "raider"]      # what farmhands will take on
const BEASTS := ["wolf", "wasp", "zombie", "giant", "nest", "crypt", "raider", "camp"]

# who casts it, mana, what it says on the button
const SPELL := {
	"fire": {"name": "Fireball", "by": "wizard", "mana": 35, "say": "Hurts everything where it lands."},
	"see": {"name": "Reveal", "by": "wizard", "mana": 25, "say": "Shows traps and hidden things."},
	"cow": {"name": "Conjure Cow", "by": "wizard", "mana": 90, "say": "Do not ask where it was before."},
	"heal": {"name": "Heal", "by": "priest", "mana": 25, "say": "Mends everyone standing nearby."},
	"smite": {"name": "Smite", "by": "priest", "mana": 30, "say": "Zombies take this very badly."},
	"bless": {"name": "Blessing", "by": "priest", "mana": 50, "say": "Cheers the whole village up. Babies follow."},
}

const LADS := ["Max", "Brenton", "Bob", "Archie", "Fraser", "Julian", "Oscar"]      # and these are never far away
const LASSES := ["Julie", "Kelly", "Eliza", "Kylie", "Georgia", "Heather"]
const BOYS := ["Bartholomew", "Montgomery", "Maximilian", "Archibald", "Cornelius", "Ignatius", "Thaddeus", "Peregrine", "Leopold", "Augustus", "Reginald", "Mortimer", "Horatio", "Ferdinand", "Algernon", "Octavius", "Percival", "Humphrey", "Balthazar", "Ptolemy", "Barnabas", "Crispin", "Lysander", "Roderick"]
const GIRLS := ["Wilhelmina", "Persephone", "Anastasia", "Guinevere", "Gwendolyn", "Philippa", "Henrietta", "Clementine", "Evangeline", "Seraphina", "Theodora", "Cordelia", "Arabella", "Georgiana", "Marguerite", "Rosalind", "Esmeralda", "Josephine", "Penelope", "Araminta", "Millicent", "Constance", "Euphemia", "Winifred"]
const COUPLES := [["Ben", "Sonia"], ["Nathan", "Hayley"]]      # found every village. They are for each other and nobody else, ever
const FRIENDS := ["Octavia", "Emily", "Alisha", "Keira"]      # born in between them, so that they grow up together
const PALS := ["Koda"]          # and the first boy
const KIN := ["Ruby", "Ella", "Tahlia", "Jazmin", "Octavia", "Emily", "Alisha", "Keira", "Koda", "Max", "Brenton", "Bob", "Archie", "Fraser", "Julian", "Oscar", "Julie", "Kelly", "Eliza", "Kylie", "Georgia", "Heather"]          # all of those. The rude jokes leave them out
const DAUGHTERS := ["Ruby", "Ella", "Tahlia", "Jazmin"]          # the first girls born. Grown up, they may settle down with anyone not spoken for. The rude jokes leave them out

const GROWN := ["love", "baby", "milk", "fight", "soldier", "wizard", "priest", "select", "pester", "idle", "chop", "mine", "pardon", "nookie", "n0", "n1", "n2", "n3", "n4", "gym", "flex", "salon", "glow", "barber", "pub", "tipsy", "trim", "flirt", "coy", "ward", "pig", "sheep", "coat", "sick_leg", "sick_belly", "sick_rash", "sick_flu", "sick_itch", "doc_leg", "doc_belly", "doc_rash", "doc_flu", "doc_itch", "doc_hurt", "vicar", "vow", "guest", "propose", "yes", "no", "won", "lost", "valentine", "mill", "smoke", "rats"]     # not in front of the children
const TALK := {
	"nookie": ["Hey heyyy!", "Wahey!", "Oi oi!", "Ooh, you devil!", "Mind the candle!", "Not with the cow watching!"],
	# how it went, from "is that it?" to the whole valley knowing. His and hers
	"n0_m": ["Is that it?", "Sorry. Cramp.", "That's never happened before.", "Give us a minute.", "Ta-da! No?"],
	"n0_f": ["Is that it?", "Oh. Have you finished?", "I've had longer sneezes.", "Never mind, love.", "Was that you or the draught?"],
	"n1_m": ["Mmm. Very pleasant.", "There we are, then.", "Ooh. That'll do nicely.", "Not bad for a Tuesday."],
	"n1_f": ["Mmm. That was quite nice.", "Ooh. Not bad at all.", "Better than turnips.", "Mm-hmm. Seven out of ten."],
	"n2_m": ["Ooh! Hello!", "Phwoar!", "Ha ha! Get in!", "Ooh, you saucy thing!", "Hey hey hey!"],
	"n2_f": ["Ooh! Ooh, hello!", "Hee hee hee! Oh, you!", "Ooh, that's the one!", "Oh my word!", "Hey hey hey!"],
	"n3_m": ["Woo-hoo-hoo! Still got it!", "Oh yes! Oh yes! Oh yes!", "Whoa! Whoa! Wahey!", "Oh ho ho! Look at me go!", "Ooh! Ooh! Ooh! Mind my back!"],
	"n3_f": ["Woo-hoo! Again! Again!", "Oh! Oh my! Oh my goodness!", "Yes! Yes! Yes! Wahey!", "Ooh! Ooh! Ooh! Don't you dare stop!", "Ha ha ha! Where did you learn that?"],
	"n4_m": ["Yeeee-hah! I am the king of the castle!", "Woo! Woo! Woo-hoo! Tell my mother I was magnificent!", "Aaah! Ha ha ha! I can see heaven! It's full of cheese!", "Waheyyy! Somebody write this down!"],
	"n4_f": ["Woooo! Ring the church bells! Ring them all!", "Oh! Oh! Oh, my giddy aunt! Waheyyy!", "Yes! Yes! Yes! Hallelujah! Fetch the vicar!", "Aaah! Ha ha ha! I've gone cross-eyed!"],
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
	"swing": ["Higher! Higher! Not that high!", "I can see my house! It's right there!", "Look, no hands! Look, no teeth!", "I'm a bird! I'm a very loud bird!", "Push me! Harder! I said harder, Grandad!"],
	"seesaw": ["You're heavy. What did you eat, a cow?", "Don't you dare get off. Don't you dare!", "Up! Down! Up! I feel sick! Again!", "My bottom's gone to sleep!", "I burped on the seesaw and it went up!"],
	"slide": ["Wheeeeeee! Again! Again!", "My trousers stopped. I didn't.", "I went down on my face, and it was brilliant!", "There's a frog on the slide. He won't take turns.", "Is there a worm in my hair? Can I keep him?"],
	"play": ["You're it! No takebacks!", "My dad can eat a whole chair.", "I'm five and three quarters and a million.", "Mum said five more minutes. That's about a year.", "I'm not dirty. I'm camouflaged.", "Worms! Mud! Turnips!", "I'm never having a bath again. Ever. Not even one.", "If I spin round enough I turn into a goat.", "I was winning! What are we playing?", "Bagsy me the horse! Neigh! You're the cart."],
	"kid": ["Are we there yet?", "I found a frog!", "I'm telling Mum.", "Why has the cow got five legs?", "I ate a worm. Then I ate his friend.", "Dad says you're a big turnip.", "I put the frog in Dad's hat.", "I'm not crying, I've got mud in it."],
	"cold": ["I can't feel me toes.", "Colder than a witch's elbow.", "My nose fell off. I put it back.", "I'm wearing everything I own. And the cat."],
	"homeless": ["A roof would be nice.", "I slept in a hedge.", "The hedge snores.", "I've been sleeping with the pigs. They complained."],
	"pester": ["Stop poking me!", "Do that again and I'll bite.", "You're worse than my mother.", "Buy me a drink first.", "Ooh! Do that again.", "Have you got nothing better to do?", "That's my bum, that is."],
	"idle_m": ["My wife ran off with a scarecrow.", "He's a better listener, she says.", "I've a mighty scythe. Ask anybody.", "I lost my trousers. Then I lost the bet.", "It's the cold weather. It's normally bigger."],
	"idle_f": ["My husband's like bread. Thick and slow to rise.", "He said he'd fix the roof. That was three kings ago.", "All men are the same. Some have a cow.", "I've seen bigger marrows on a sparrow.", "I asked for a ring. He gave me ringworm."],
	"gym": ["One more. One more. No, that was it.", "Is it meant to make that noise? Am I?", "I've been here an hour. I've lifted my dinner.", "Lift with your knees, they said. My knees said no."],
	"flex_m": ["Feel that. Go on, feel it.", "I can't put my arms down. Look. They won't go down.", "Do you like them? I've given them both names.", "Stand back. I might burst out of this shirt."],
	"flex_f": ["Go on, feel that arm. I could carry you home.", "Look out, boys. I can open my own jars.", "I could pick up that cow. I won't. But I could."],
	"salon_f": ["No! She never! With him?", "Don't tell a soul. I've only told nine people.", "And I said to her, is that your nose, or can you smell something?", "Ooh, do mine like hers. But better than hers.", "He said he was chopping wood. There was no wood, Sandra!", "Ha ha ha! Stop it, my face has to set!", "Ooh, that tickles! Do it again."],
	"glow_f": ["Don't touch the hair. You may look.", "Ooh, I feel ten years younger. Tell everyone.", "Is everybody looking? Good."],
	"ward": ["Is that saw clean?", "The doctor says I'll live. He sounded surprised.", "They've sewn me up with wool. It itches.", "I only came in for a splinter."],
	"sick_leg": ["My leg! It's never pointed that way before!"],
	"sick_belly": ["Ooh, my belly. It's like I've swallowed a hedgehog."],
	"sick_rash": ["It's spreading! It's got as far as my elbows!"],
	"sick_flu": ["Aah, aah, choo! Sorry. Was that your soup?"],
	"sick_itch": ["It itches. No, I'm not saying where.", "I got it off a toilet seat, doctor. We haven't got a toilet."],
	"doc_leg": ["It's broken, all right. Legs don't bend there.", "Good news. You've got another one."],
	"doc_belly": ["It's your appendix. Nobody knows what it's for. Bite on this.", "You'll feel a small pinch. Then a very large one."],
	"doc_rash": ["That's a nasty rash. Don't touch it. Don't touch me, either.", "Have you been rolling in nettles? Be honest."],
	"doc_flu": ["Open wide. Wider. Good grief, close it.", "Plenty of rest, and stop sneezing on my sandwich."],
	"doc_itch": ["Right. Who have you been kissing?", "Cream, twice a day. And stay out of the hayloft."],
	"doc_hurt": ["Who did this? Was it the wolf? It's usually the wolf.", "Hold still. I've only done this on a turnip."],
	"propose_m": ["Marry me! I've got a cow. Well, half a cow.", "Will you marry me? Quick, my knee's in something.", "I love you more than pie. Marry me!", "Be my wife! I've washed and everything."],
	"yes_f": ["Yes! Yes! Oh, get up, you daft lump!", "Oh, go on, then. Yes!", "Yes! I thought you'd never ask. I'd nearly asked your brother."],
	"no_f": ["No. But I'll keep the ring.", "Marry you? I've seen you eat soup.", "Not today, love. Ask me again when you've had a wash.", "No! Ha! Oh, you were serious."],
	"won_m": ["She said yes! She said yes! Woohoo!", "Yes! Did you hear that? She said yes!"],
	"lost_m": ["Right. I'll just stay down here, then.", "That's all right. It was the cow's idea."],
	"vicar": ["Do you take this one? Speak up, the goat's asleep.", "You may now kiss. That's enough. That's enough!", "If anybody objects, say so now, or forever hold your pig."],
	"vow_m": ["I do. I think. Yes, I do.", "I do! Where's the cake?"],
	"vow_f": ["I do. Somebody has to.", "I do. But he's having a bath first."],
	"guest": ["Ooh, don't they look lovely?", "I give it a week.", "Throw the rice, not the pan!", "I always cry at weddings. It's the cooking."],
	"pig": ["Morning, handsome. Not you. The pig.", "He's eaten my lunch. And the bag.", "Don't look at me like that. You're bacon."],
	"sheep": ["Hold still, love. Just a trim.", "Baa yourself.", "That's a jumper, that is. It just doesn't know it yet."],
	"coat": ["It's itchy, but it's mine.", "Warm as toast, and I smell of sheep."],
	"barber_m": ["Just a trim. No, a trim. A trim!", "A little off the top. Not the ear!", "Something for the weekend? It's only Tuesday."],
	"trim_m": ["Smell that. That's proper soap, that is.", "My head's cold, but I look magnificent.", "My mother wouldn't know me. Nor would the dog."],
	"flirt_m": ["Well, hello. Have you done something to your hair?", "Did it hurt? When you fell off that cow?", "I've got my own turnips, you know.", "You smell lovely. Is that soap?", "Cor! Hello, gorgeous."],
	"flirt_f": ["Hello, handsome. Is that a new bucket?", "Ooh, look at the arms on you!", "You scrub up well. You should do it more often.", "Are you married, or just tired?", "If you're not busy later, neither am I."],
	"coy_m": ["Who, me? Steady on.", "I've gone all hot. Is it hot?", "I'll, er, I'll carry something. Anything."],
	"coy_f": ["Ooh, get away with you!", "I bet you say that to all the cows.", "Keep talking. I'm not busy."],
	"fish": ["It was this big. No, bigger. Your arms are too short.", "Something bit me. I've decided it counts.", "Shh! You'll wake the fish.", "I've caught a boot. It's my boot."],
}

# ------------------------------------------------------------------ the campaign

const PART := 6                  # missions on the first map; the rest are on the second
const M := [
	{"id": "banished", "name": "Banished", "icon": "hut", "at": Vector2(0.13, 0.76), "seed": 11, "gold": 260, "men": 2, "women": 2, "cows": 3, "tame": 0, "maureen": true,
		"build": ["hut", "well", "coop", "pasture"], "have": ["hut", "well"], "wild": 0,
		"goal": [["people", 7], ["cows", 4], ["maureen", 1]],
		"letter": "To whom it may concern (you),\n\nYou were asked whether the King looked fat in his new armour. You said \"compared to what?\"\n\nYou are therefore banished to Lower Muckle, which has two couples, some loose cows and a smell. One of the cows is mine. She answers to Maureen, or rather she does not. Make something of it. Grow the village to seven people and get four cows behind a fence, and His Majesty may forget why he is cross.\n\nKing Osbert the Loud",
		"won": "The King has forgotten why he was cross. He is now cross about something else."},
	{"id": "rent", "name": "The Rent Is Due", "icon": "bakery", "at": Vector2(0.30, 0.55), "seed": 27, "gold": 300, "men": 3, "women": 3, "cows": 4, "tame": 0,
		"build": ["hut", "well", "coop", "pasture", "field", "bakery", "tower"], "have": ["hut", "well", "coop"], "wild": 1, "raid": ["wolf", 110.0, 1],
		"goal": [["gold", 900], ["people", 10]],
		"letter": "Dear Peasant-in-Chief,\n\nHis Majesty is delighted that you are thriving, because it means you can pay rent. Nine hundred gold will do, with ten people left alive to be grateful.\n\nYou make money the way everybody does, by selling people things they cannot live without. Set the price of food as high as you dare. They will tell you when it is too high. Then they will leave.\n\nThere are wolves. We should have mentioned the wolves.\n\nThe Royal Treasury",
		"won": "The Treasury thanks you for your generous and entirely voluntary contribution."},
	{"id": "teapot", "name": "The King's Teapot", "icon": "teapot", "at": Vector2(0.46, 0.72), "seed": 38, "gold": 380, "men": 3, "women": 3, "cows": 4, "tame": 2,
		"build": ["hut", "well", "coop", "pasture", "field", "bakery", "tower"], "have": ["hut", "hut", "well", "coop"], "wild": 1, "raid": ["wolf", 150.0, 2],
		"find": "teapot", "guard": ["nest"], "goal": [["item", "teapot"], ["people", 10]],
		"letter": "Urgent,\n\nHis Majesty has lost his teapot. It was last seen being carried off by a wasp. The wasp was the size of a pig.\n\nTrain some soldiers. Take more than you think. Bring back the teapot and, if at all possible, the soldiers.\n\nThe Keeper of the Royal Crockery",
		"won": "Tea has been served. It tasted of wasp. His Majesty had two cups."},
	{"id": "dead", "name": "The Dead of Winter", "icon": "crypt", "at": Vector2(0.62, 0.46), "seed": 44, "gold": 450, "men": 4, "women": 4, "cows": 4, "tame": 2,
		"build": ["hut", "well", "coop", "pasture", "field", "bakery", "tower", "church"], "have": ["hut", "hut", "well", "coop"], "wild": 0, "raid": ["zombie", 60.0, 2],
		"guard": ["crypt"], "goal": [["kill", "crypt", 1], ["people", 12]],
		"letter": "To the living,\n\nThe residents of the old crypt have been getting up at night and wandering into the village for a bite. The villagers were the bite.\n\nBuild a church. A priest can send them back to bed. When you are strong enough, knock down the crypt by daylight. They are very much not morning people.\n\nThe Bishop, from a safe distance",
		"won": "All quiet. Please keep the church. It is holding the lid on."},
	{"id": "shovel", "name": "The Sacred Shovel", "icon": "shovel", "at": Vector2(0.75, 0.68), "seed": 59, "gold": 500, "men": 4, "women": 4, "cows": 5, "tame": 2,
		"build": ["hut", "well", "coop", "pasture", "field", "bakery", "tower", "church", "wizard"], "have": ["hut", "hut", "well", "coop"], "wild": 1, "raid": ["wolf", 130.0, 2],
		"find": "shovel", "guard": ["nest"], "traps": 16, "goal": [["item", "shovel"], ["gold", 700]],
		"letter": "Dear Friend,\n\nThe Sacred Shovel lies at the end of a very pleasant valley. Nobody who has walked up it has walked back, on account of the traps.\n\nA wizard can see traps. A wizard can also set fire to things. Be specific about which you want.\n\nBrother Mild, Order of the Reasonably Holy",
		"won": "The Sacred Shovel is home. It turns out it is mostly for digging."},
	{"id": "giant", "name": "Fee, Fi, Fo", "icon": "igiant", "at": Vector2(0.89, 0.30), "seed": 63, "gold": 600, "men": 5, "women": 5, "cows": 6, "tame": 3,
		"build": ["hut", "well", "coop", "pasture", "field", "bakery", "tower", "church", "wizard"], "have": ["hut", "hut", "hut", "well", "coop"], "wild": 1, "raid": ["mix", 110.0, 2],
		"guard": ["giant"], "goal": [["kill", "giant", 1], ["people", 20]],
		"letter": "Farewell,\n\nThere is a giant. He has eaten three knights, two horses and a bandstand.\n\nHis Majesty would like it dealt with and has thought of you at once. Eight soldiers and a wizard would be sensible. Six and a wizard would be a good story. Do it and you may come home.\n\nKing Osbert the Loud",
		"won": "You may come home. You look around at the mud, the cows and the smell, and find that you already are."},
	# ---- part two. "from" is the day it starts on, "by" the last day, "ever" a winter that stays, "levy" what the tax man takes and how often
	{"id": "table", "name": "The Long Table", "icon": "sheaf", "at": Vector2(0.13, 0.72), "seed": 71, "gold": 520, "men": 4, "women": 4, "cows": 4, "tame": 2,
		"build": ["hut", "well", "coop", "pasture", "field", "bakery", "tower"], "have": ["hut", "hut", "well", "coop"], "wild": 1, "raid": ["wolf", 160.0, 1],
		"goal": [["meals", 90], ["people", 20]], "by": 14, "late": "The King arrived to find nothing on the table but an elbow. He ate the tablecloth and left.",
		"letter": "Rejoice,\n\nHis Majesty is coming to dinner. He is bringing the court, the court's cousins and a man who only eats crusts.\n\nHave ninety meals put by and twenty people to wave. You have fourteen days. Eggs will do. Bread is better. Your villagers will keep eating the stock, so make it faster than they can chew.\n\nDo not serve turnip. He knows what turnips are for.\n\nThe Royal Kitchens",
		"won": "The King had thirds. He has asked for the recipe for egg."},
	{"id": "winter", "name": "The Long Winter", "icon": "isnow", "at": Vector2(0.214, 0.34), "seed": 82, "gold": 560, "men": 4, "women": 4, "cows": 5, "tame": 3,
		"build": ["hut", "well", "coop", "pasture", "tower"], "have": ["hut", "hut", "well", "coop", "coop"], "wild": 1, "from": 6, "ever": true, "raid": ["wolf", 140.0, 2],
		"goal": [["people", 18], ["gold", 900]],
		"letter": "Brrr,\n\nSomebody has annoyed a witch. We are not saying it was the King. It was the King. It is now winter and it is going to stay winter.\n\nNothing will grow. Hens lay half as much and look at you as if it were your fault. You have eggs, milk and each other, and you will be sick of all three.\n\nGet to eighteen people with nine hundred gold in the box and the witch says she will let it go.\n\nThe Royal Weather Office",
		"won": "The witch has let it go. It is raining now. Everybody is delighted."},
	{"id": "wolves", "name": "Wolf at the Door", "icon": "tower", "at": Vector2(0.299, 0.72), "seed": 93, "gold": 620, "men": 5, "women": 5, "cows": 5, "tame": 3,
		"build": ["hut", "well", "coop", "pasture", "field", "bakery", "tower"], "have": ["hut", "hut", "well", "coop"], "wild": 1, "raid": ["wolf", 62.0, 2],
		"goal": [["kill", "wolf", 25], ["people", 14]],
		"letter": "Dear Dinner,\n\nThe wolves have written to complain. They say the last lot of villagers were stringy.\n\nThere are a great many wolves and they are coming every day. Kill twenty-five. Farmhands can manage one between them. Soldiers can manage one each. Keep the cows in and the children nearer than the cows.\n\nYours at a safe distance,\n\nThe Royal Huntsman (retired, mostly)",
		"won": "Twenty-five wolves. Everybody in the village has a new hat."},
	{"id": "crown", "name": "The Missing Crown", "icon": "crown", "at": Vector2(0.383, 0.34), "seed": 104, "gold": 480, "men": 5, "women": 5, "cows": 5, "tame": 2,
		"build": ["hut", "well", "coop", "pasture", "field", "bakery", "tower", "church"], "have": ["hut", "hut", "well", "coop"], "wild": 1, "raid": ["zombie", 60.0, 3],
		"find": "crown", "guard": ["crypt"], "goal": [["item", "crown"], ["people", 18]],
		"letter": "Discreetly,\n\nHis Majesty was buried last Tuesday. It was a misunderstanding. He was asleep. He has been dug up again and is in a mood.\n\nThe crown is still down there and one of the residents has put it on. Go by day, take soldiers and a priest, and bring it back. If the dead one says he is the King, do not bow. It only encourages him.\n\nThe Royal Undertaker, with apologies",
		"won": "The crown is back on the right head. It has been washed. The head has not."},
	{"id": "babies", "name": "Little Accidents", "icon": "heart", "at": Vector2(0.468, 0.72), "seed": 115, "gold": 600, "men": 5, "women": 5, "cows": 5, "tame": 3,
		"build": ["hut", "well", "coop", "pasture", "field", "bakery", "tower", "church"], "have": ["hut", "hut", "hut", "well", "coop"], "wild": 1, "raid": ["wolf", 150.0, 2],
		"goal": [["born", 18]], "by": 13, "late": "Too few, too late. The King has decided to count the sheep instead.",
		"letter": "Ahem,\n\nThe King has counted his subjects and come up short. He would like some more. He has been told how it works and had to sit down.\n\nEighteen babies, please, in thirteen days. A couple needs a hut to themselves, a full belly and a reason to smile. Keep prices kind and taxes low. A priest's blessing is said to help. Nobody asks how.\n\nThe Royal Matchmaker",
		"won": "Eighteen babies. Nobody in the village has slept since Thursday."},
	{"id": "tax", "name": "The Tax Man", "icon": "icoin", "at": Vector2(0.552, 0.34), "seed": 126, "gold": 700, "men": 5, "women": 5, "cows": 5, "tame": 3,
		"build": ["hut", "well", "coop", "pasture", "field", "bakery", "tower"], "have": ["hut", "hut", "well", "coop", "coop"], "wild": 1, "raid": ["wolf", 140.0, 2], "levy": [140, 2],
		"goal": [["gold", 1200], ["people", 16]],
		"letter": "Final Notice,\n\nI am Mr Pinch. I shall be calling every second morning for a hundred and forty gold. It is for the upkeep of me.\n\nMiss one payment and I shall be disappointed. Miss a second and I shall take the village, the cows and that nice bucket.\n\nThe King says that if you can put twelve hundred gold together in spite of me, he will have me looked at.\n\nMr Pinch, Collector",
		"won": "Mr Pinch has been looked at. They did not like what they saw."},
	{"id": "cows", "name": "Cow Town", "icon": "pasture", "at": Vector2(0.637, 0.72), "seed": 137, "gold": 650, "men": 5, "women": 5, "cows": 7, "tame": 0,
		"build": ["hut", "well", "coop", "pasture", "field", "bakery", "tower", "wizard"], "have": ["hut", "hut", "well", "coop"], "wild": 1, "raid": ["wolf", 95.0, 3],
		"goal": [["cows", 18], ["people", 16]],
		"letter": "Moo,\n\nThe King has made a bet with a duke. The bet is that you own more cows than the duke. You do not. This is where you come in.\n\nEighteen cows behind fences. A pasture holds five. Two left alone together will see to the rest, and a wizard can fetch one from nowhere if you do not ask it questions.\n\nThe wolves have also heard about the cows.\n\nThe Royal Bookmaker",
		"won": "The duke has paid up. He paid in cows. You now have too many cows."},
	{"id": "double", "name": "Double Trouble", "icon": "nest", "at": Vector2(0.721, 0.34), "seed": 148, "gold": 600, "men": 6, "women": 6, "cows": 6, "tame": 3,
		"build": ["hut", "well", "coop", "pasture", "field", "bakery", "tower", "church", "wizard"], "have": ["hut", "hut", "hut", "well", "coop", "coop"], "wild": 1, "raid": ["zombie", 75.0, 2],
		"guard": ["nest", "crypt"], "goal": [["kill", "nest", 1], ["kill", "crypt", 1], ["people", 20]],
		"letter": "Oh dear,\n\nThe wasps have moved in next door to the crypt. They get on very well. They share a garden.\n\nWasps by day, the dead by night, and neither of them wipes its feet. We want both gone, and twenty people left to be pleased about it. Hit the nest first, because it hits back. Leave the crypt for a sunny morning.\n\nBring a wizard. Wasps do not like fire. Nobody does, but wasps especially.\n\nThe Bishop, from even further away",
		"won": "Both gone. There is a nice little plot going cheap, if you do not mind what is under it."},
	{"id": "cheese", "name": "The Great Cheese", "icon": "cheese", "at": Vector2(0.806, 0.72), "seed": 159, "gold": 800, "men": 6, "women": 6, "cows": 6, "tame": 3,
		"build": ["hut", "well", "coop", "pasture", "field", "bakery", "tower", "church", "wizard"], "have": ["hut", "hut", "hut", "well", "coop", "coop"], "wild": 1, "raid": ["mix", 110.0, 2],
		"find": "cheese", "guard": ["nest", "nest"], "traps": 24, "goal": [["item", "cheese"], ["cows", 8]],
		"letter": "My dear friend,\n\nThree hundred years ago the monks of Mild made a cheese so strong that they had to hide it up a valley and run.\n\nIt is ripe now. You can smell it from here. So can two nests of wasps, and the valley has twenty-four traps in it, because monks have a lot of spare time.\n\nFetch it. Send a wizard first to look for traps, and a soldier second, and hold your nose third.\n\nBrother Mild, Order of the Reasonably Holy",
		"won": "The Great Cheese is home. It has asked for its own room."},
	{"id": "inlaws", "name": "The In-Laws", "icon": "igiant", "at": Vector2(0.89, 0.34), "seed": 170, "gold": 750, "men": 6, "women": 6, "cows": 7, "tame": 4,
		"build": ["hut", "well", "coop", "pasture", "field", "bakery", "tower", "church", "wizard"], "have": ["hut", "hut", "hut", "hut", "well", "coop", "coop"], "wild": 1, "raid": ["mix", 120.0, 2],
		"guard": ["giant", "giant", "giant"], "goal": [["kill", "giant", 3], ["people", 26]],
		"letter": "Brace yourself,\n\nYou will remember the giant. He had brothers. Three of them. They have come to ask about him, and they have brought their own clubs.\n\nTwelve soldiers, two priests and a wizard would be wise. If you only have the wizard, make him very cross. Fight one at a time if they will let you. They will not let you.\n\nDo this and I shall never write to you again. I expect you will miss it.\n\nKing Osbert the Loud",
		"won": "The King has kept his word and stopped writing. It is very quiet. You rather miss it. There is a knock at the door."},
]
