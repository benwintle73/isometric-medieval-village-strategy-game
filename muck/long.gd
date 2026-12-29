class_name Long
## The village that never ends: one bigger map, a stream of jobs, and five ages of building.
const S := 96                    # how wide its land is
const CROWD := 170               # nobody is born past this, so a phone can keep up
const LAND := {"id": "long", "name": "Forever", "seed": 1, "gold": 420, "men": 3, "women": 3, "cows": 5, "tame": 1, "goal": [],
	"build": ["hut", "well", "coop", "pasture", "field", "bakery", "tower", "church", "wizard"], "have": ["hut", "hut", "well", "coop"], "wild": 1, "raid": ["mix", 150.0, 1]}

static var hurry := 1.0      # the tests get through the years faster
const AGES := [      # eleven seconds to a year: about forty minutes each at the normal speed
	{"name": "Mud and Thatch", "from": 65, "say": "The Pharaoh has gone, and he took the good weather with him.\n\nSomebody has put straw on top of a hut. It leaks, it smells and mice live in it. Everybody wants one."},
	{"name": "Brick and Slate", "from": 200, "say": "Somebody has found out how to bake mud. They are calling it brick and they will not stop talking about it.\n\nEvery house has been rebuilt overnight. The wizard has bought a telescope. He says it is for the stars."},
	{"name": "Steam and Soot", "from": 440, "say": "A man has boiled a kettle so hard that it did some work. Now everybody wants one.\n\nThere will be chimneys. There will be a police station with a clock on it, so that people know exactly how late the police are. Two families can share a house if they do not mind hearing each other."},
	{"name": "Glass and Concrete", "from": 700, "say": "Welcome to the modern world. It has flat roofs that leak, cars that do not start and bread in bags.\n\nThree families can share a building now. The cows have a solar panel. The wizard has a very large dish and has stopped explaining himself."},
	{"name": "Domes and Robots", "from": 840, "say": "It is 2050. The houses are round, the cars hover and nobody has touched a door handle for years.\n\nThere are robots. They will build, mend and bring you a cup of tea, and now and then it is the right cup of tea. The cows have learned to fly. The wizard has uploaded himself and says there is plenty of room in there."},
]
const NAMES := {
	"hut": ["Hut", "Brick House", "Terraced House", "Modern Home", "Smart Home"], "well": ["Well", "Village Pump", "Water Tank", "Water Tower", "Rain Maker"], "coop": ["Hen House", "Poultry House", "Egg Shed", "Egg Farm", "Egg Lab"],
	"pasture": ["Pasture", "Paddock", "Dairy Yard", "Dairy Farm", "Cow Port"], "field": ["Wheat Field", "Wheat Field", "Wheat Field", "Wheat Field", "Wheat Field"], "bakery": ["Bakery", "Bakehouse", "Bread Factory", "Supermarket", "Food Printer"],
	"fishing": ["Fishing Hut", "Fishmonger", "Fish Dock", "Seafood Bar", "Fish Tank"], "gym": ["Gym", "Boxing Club", "Iron Works Gym", "Fitness Club", "Zero-G Gym"], "beauty": ["Beauty Studio", "Hair Salon", "Beauty Parlour", "Beauty Bar", "Face Studio"], "pub": ["Alehouse", "Tavern", "Gin Palace", "Craft Beer Bar", "Moon Bar"], "barber": ["Barber", "Barber Surgeon", "Barber Shop", "Barber Lounge", "Laser Barber"],
	"inn": ["Inn", "Coaching Inn", "Station Hotel", "Motorway Hotel", "Capsule Hotel"],
	"jail": ["Jail", "Lock-up", "Police Station", "Police HQ", "Robo Jail"],
	"mill": ["Watermill", "Corn Mill", "Flour Works", "Power Mill", "Fusion Mill"], "granary": ["Granary", "Corn Store", "Grain Elevator", "Cold Store", "Time Vault"], "smoke": ["Smokehouse", "Kipper House", "Kipper Works", "Barbecue Joint", "Flavour Lab"],
	"playground": ["Playground", "Swing Green", "Iron Playground", "Adventure Park", "Rocket Park"],
	"hospital": ["Hospital", "Cottage Hospital", "Infirmary", "Medical Centre", "Med Bay"],
	"stable": ["Stable", "Coach House", "Cab Yard", "Riding School", "Hover Stable"],
	"tower": ["Guard Tower", "Watch House", "Barracks", "Army Base", "Laser Fort"], "church": ["Church", "Spired Church", "Brick Church", "Modern Church", "Star Cathedral"], "wizard": ["Wizard's House", "Observatory", "Laboratory", "Science Centre", "Wizard's Cloud"]}
const SAYS := {
	"hut": ["", "Straight walls. One couple, four children and a door that shuts.", "Two couples, side by side, listening.", "Three couples. The car does not start.", "Four couples. The house knows what you did."],
	"well": ["", "You pump. Water comes out. It is usually water.", "A great big tub on legs. Do not look in it.", "Clean water from high up. Nobody trusts it.", "It squeezes the wet out of the air. The air was not asked."],
	"coop": ["", "The hens have windows now. More eggs.", "Tin roof, more hens, more eggs.", "A great many hens. A very great many eggs.", "A hen designed it. You can tell. More eggs than anybody needs."],
	"pasture": ["", "Five cows and a painted fence.", "Five cows and an iron fence they cannot chew.", "Five cows and a solar panel.", "Five cows, two runways and a great deal of ducking."],
	"bakery": ["", "A shop window, so you can see what you cannot afford.", "Three loaves from a sheaf, and a chimney you can see from the next county.", "Four loaves from a sheaf. All of them square.", "Five loaves from a sheaf. Press the button. Not that button."],
	"fishing": ["", "The fish come with paper round them now. More fish.", "Bigger nets, more fish, and a smell you can lean on.", "Tiny fish on enormous plates. A great many of them.", "The fish book their own appointments. More of them than ever."],
	"gym": ["", "They hit each other and then shake hands. They come out tougher.", "Iron, sweat and one small window. They come out tougher.", "Open day and night. They come out tougher, and tell you about it.", "The weights do not weigh anything. They come out tougher anyway."],
	"beauty": ["", "The women come out with bigger hair. The men notice.", "Steam, curlers and scandal. The men notice.", "It takes three hours to look like that. The men notice.", "You pick a face from the menu. The men notice, once they work out who it is."],
	"pub": ["", "Gravy, gossip and a fiddle. They come out singing.", "Mirrors, brass and no sense at all. They come out singing.", "It tastes of grapefruit and costs a day's pay. They still come out singing.", "No atmosphere, but the beer is good. They come out singing, and floating."],
	"barber": ["", "Hot towels and cold razors. The women notice.", "A shave, a trim and an opinion. The women notice.", "Two hours on one beard. The women notice.", "It takes one second. Keep still for that second. The women notice."],
	"inn": ["", "The coach stops here because it is stuck in the arch. Three beds.", "Forty windows, four beds and a clock that is always right about being late.", "Five rooms. They are all the same room. It smells of carpet.", "You sleep in a drawer. They shut the drawer. Six beds."],
	"jail": ["", "The constable has a proper hat. The prisoners have a proper bucket.", "A blue lamp, a big desk and a constable who writes everything down twice.", "There is a car. The constable is not allowed to drive it.", "The bars are made of light. Everybody leans on them once."],
	"mill": ["", "Four floors, one river and a miller with a bad chest. Quicker flour.", "The wheel is iron now. So is the foreman. Quicker still.", "The river makes the electricity and the electricity makes the flour. Nobody has told the river.", "It could power the moon. It makes flour. The river still turns up every day out of habit."],
	"granary": ["", "Brick, with steps. The rats use the steps. Holds more.", "You can see it from the next county. So can the rats. Holds a great deal more.", "A fridge you can walk into, and get shut in. Holds the most.", "Food goes in and time stops. So does anybody who goes in for a biscuit. Holds the most."],
	"smoke": ["", "Two chimneys and a smell that gets there before you do. Quicker.", "Ten thousand kippers a week. The cats have moved in across the road.", "Slow cooked for fourteen hours by a man with a beard and opinions.", "It tastes of smoke. There is no smoke. Nobody will say what it is."],
	"playground": ["", "Painted swings and a slide with a hat on. The parents pretend not to want a go.", "Everything is iron. It is freezing in winter and boiling in summer. They love it.", "Rubber floor, a rocket and a sign that says no to everything. They still come home muddy.", "The rocket is real. Nobody has told the parents."],
	"hospital": ["", "Clean sheets, some weeks. The doctor has a bell now.", "Forty beds and one saw. They boil it these days.", "Please take a number. Your number is four hundred and six.", "It scans you, mends you and tells you off. All before you have sat down."],
	"stable": ["", "Bigger loads of wood and stone. The horses have a clock.", "Bigger loads, and a boy with a shovel who never stops.", "Bigger loads. The horses have better insurance than you.", "The biggest loads yet. The horses have a car wash and use it daily."],
	"tower": ["", "Trains soldiers. Has a nice little hat on.", "Trains soldiers. There is a clock, so you know how late they are.", "Trains soldiers. There is a car. Nobody has the keys.", "Trains soldiers. It has one big red eye and it is looking at you."],
	"church": ["", "Trains priests. Fewer of the dead get up.", "Trains priests. Most of the dead stay down, out of respect for the brickwork.", "Trains priests. It looks like a tent and cost like a palace.", "Trains priests. All glass and light. The vicar now arrives by beam, sideways."],
	"wizard": ["", "Trains wizards. He says the telescope is for the stars.", "Trains wizards. Mind the green bit.", "Trains wizards. They call themselves scientists now. Same hats.", "Trains wizards. He lives inside it now. Turn it off and on again and he sulks."]}
const SWEEP := 6.0              # how fast a new age spreads out from the middle, in tiles a second
# what somebody had to think of first: its name, its picture, its noise, its colour, and what they say about it
const INVENT := {
	-2: ["Fire", "ifire", "inv_fire", Color(1.0, 0.50, 0.14), "Somebody rubbed two sticks together and lost both eyebrows."],
	-1: ["The Wheel", "iwheel", "inv_wheel", Color(1.0, 0.80, 0.36), "It rolled down the hill, through a tent and into the river. They made another one."],
	0: ["Iron", "ianvil", "inv_iron", Color(1.0, 0.42, 0.20), "Somebody got a rock so hot that it turned into a shovel."],
	1: ["Printing", "ipress", "inv_print", Color(0.95, 0.88, 0.66), "The first book was about bricks. The second was about the vicar."],
	2: ["Steam", "itrain", "inv_steam", Color(0.90, 0.92, 0.95), "Somebody left the kettle on, and it left the station."],
	3: ["Electricity", "ibulb", "inv_zap", Color(0.62, 0.86, 1.0), "Do not lick it. We have asked everybody not to lick it."],
	4: ["Robots", "irobot", "inv_robot", Color(0.35, 1.0, 0.90), "It rolls, it talks and it makes toast. It has already asked for Fridays off."]}
const FIRST := -2                # where it all starts
const EARLY := [      # before there was anything you would call a village. These go by quickly
	{"name": "Fur and Clubs", "from": 0, "say": "Ug."},
	{"name": "Sand and Pyramids", "from": 30, "say": "Somebody has stacked some rocks into a point, and now everybody has to do it.\n\nThe tents are coming down. There will be mud houses, white linen and a great deal of eye make-up. The church is a pyramid. Do not ask how they got the top one up there."}]
const WAS := {      # what things were called then: caves, then pyramids
	"hut": ["Hide Tent", "Mud House"], "well": ["Water Hole", "Dipping Well"], "coop": ["Egg Nest", "Goose House"], "pasture": ["Cow Pen", "Cattle Yard"], "bakery": ["Hot Rock", "Bread Oven"], "fishing": ["Fishing Rock", "Reed Hut"],
	"gym": ["Boulder Gym", "Wrestling Yard"], "beauty": ["Mud Bath", "Perfume House"], "pub": ["Bad Berry Hole", "Beer House"], "barber": ["Sharp Stone", "Shaving House"], "hospital": ["Medicine Tent", "Healing House"], "mill": ["Rolling Rock", "Grain Wheel"], "granary": ["Food Hole", "Beehive Store"], "smoke": ["Smoky Sticks", "Fish Racks"], "inn": ["Strangers' Tent", "House of Pillows"], "jail": ["Stick Cage", "House of Bars"], "playground": ["Mammoth Slide", "Little Sphinx"], "stable": ["Horse Shelter", "Chariot House"],
	"tower": ["Lookout", "Watchtower"], "church": ["Standing Stones", "Pyramid"], "wizard": ["Shaman's Tent", "Star Temple"]}
const SAID := {
	"hut": ["One couple, four children and most of a mammoth.", "One couple, four children and a flat roof to sleep on."], "well": ["A hole with water in it. Mind the edge.", "A bucket on a long stick. It took a genius three years."],
	"coop": ["The birds do not know they live here. Eggs.", "Geese, hens and shouting. Eggs."], "pasture": ["Five cows, some sticks and a lot of hope.", "Five cows. One of them thinks it is a god."], "bakery": ["You put the dough on the rock. You wait. You burn your hand.", "Two loaves from a sheaf, with a little sand in."],
	"fishing": ["You stand on a rock and shout at the fish.", "Fish, reeds and a crocodile nobody mentions."], "gym": ["They lift the rock. They put the rock down. They come out tougher.", "Oil, sand and grunting. They come out tougher."],
	"beauty": ["Mud on the face. The men notice.", "Perfume, eyeliner and a cat. The men notice."], "pub": ["Somebody left some berries in a skin. Now everybody loves everybody.", "The beer has bits in. You drink it through a straw. They come out sideways."], "barber": ["A man with a sharp stone and no training. The women notice.", "They shave everything off. The women notice."],
	"hospital": ["He puts leaves on it. Then he hits it. Then he asks for a chicken.", "They know a great deal about bodies here. Mostly dead ones."], "mill": ["River turns log. Log turns rock. Rock turns grain. Everybody goes home early.", "Half as much bread again, and only a little sand in it."], "granary": ["Food goes in hole. Lid goes on hole. Ug sits on lid. It does not go off.", "Three clay beehives, full to the top. There are no bees. Do not ask twice."], "smoke": ["Fish on stick. Stick over fire. Fish lasts all winter. Stick does not.", "Hung up in the sun and the smoke. It never goes off, and nor does the smell."], "inn": ["One bear skin, eleven strangers. They pay in teeth, but good teeth.", "They sleep on the roof because it is cooler. Now and then one rolls off."], "jail": ["Some sticks round some person. Whoever has the club is in charge.", "The constable walks sideways, like everybody else. The thieves do not see him coming."], "playground": ["It was a mammoth. Now it is a slide. The children do not mind, and nor does he.", "A small sphinx to slide down. He has the face of somebody being slid down."], "stable": ["Bigger loads of wood and stone. The horse sleeps by the fire. You do not.", "Bigger loads, and a very fast way to fall off."],
	"tower": ["Trains soldiers. They have clubs. So do the wolves, probably.", "Trains soldiers. They all stand sideways."], "church": ["Trains priests. Nobody knows what the stones are for. They will not say.", "Trains priests. The dead stay down, with a lot of rock on top."],
	"wizard": ["Trains wizards. He shakes a bone at it. Quite often it works.", "Trains wizards. He knows when it will flood. It is always today."]}
static func age(e: int) -> Dictionary: return EARLY[e - FIRST] if e < 0 else AGES[e]
static func k(style: int) -> int: return maxi(0, style)      # nothing before thatch counts as better or worse than thatch
static func hold(style: int) -> int: return HOLD[k(style)]
const HOLD := [1, 1, 2, 3, 4]       # couples under one roof
const DEAR := [1.0, 1.7, 2.8, 4.5, 6.5]     # what building costs, age by age
const LOAVES := [2, 2, 3, 4, 5]
const RANKS := [[0, "Puddle"], [14, "Hamlet"], [24, "Village"], [40, "Big Village"], [60, "Town"], [85, "Market Town"], [115, "City"], [150, "Great City"]]

static func title(type: String, style: int) -> String: return WAS[type][style - FIRST] if style < 0 and WAS.has(type) else NAMES[type][style] if style > 0 and NAMES.has(type) else D.B[type].name
static func words(type: String, style: int) -> String: return SAID[type][style - FIRST] if style < 0 and SAID.has(type) else SAYS[type][style] if style > 0 and SAYS.has(type) else D.B[type].say
static func price(type: String, style: int) -> int: return int(D.B[type].cost * ((DEAR[style] if style >= 0 else [0.6, 0.8][style - FIRST]) if not type in D.SAME else 1.0) / 5) * 5
static func model(type: String, style: int) -> String:
	if style < 0 and WAS.has(type): return "gym" if type == "gym" and style == -2 else ("c" if style == -2 else "e") + type
	return "a%d%s" % [style, type] if style > 0 and type != "field" and not type in D.SAME else type
static func rank(n: int) -> String:
	var r := ""
	for q in RANKS: if n >= q[0]: r = q[1]
	return r

# ------------------------------------------------------------------ jobs
# what sort, then who asks and what for. %d is how many
const ASK := {
	"people": [["King Osbert the Loud", "I like a crowd. Make it %d people, and tell them to look pleased."], ["The Royal Census", "We counted your village and got bored too soon. Get to %d so that it is worth the walk."], ["Mrs Trotter, No. 2", "It is too quiet. Get us up to %d people so I have somebody to talk about."]],
	"cows": [["The Royal Dairy", "The King has taken to baths of milk. Have %d cows behind fences."], ["A Cow", "Moo. (We think it wants there to be %d of them, fenced.)"], ["The Duke of Muckle", "I bet a man that you could not keep %d cows. Please keep %d cows. I need the money."]],
	"meals": [["The Royal Kitchens", "Put %d meals by. The King is coming. He may not. It is still wise."], ["The Doctor", "They are eating as fast as you cook. Get %d meals ahead of them."], ["An Old Man", "I remember the bad winter. We ate the table. Put %d meals by."]],
	"born": [["The Royal Matchmaker", "%d more babies, please. You know how it is done. If you do not, ask next door. We can all hear them."], ["The Midwife", "I am paid by the baby. %d more and I can retire."]],
	"earn": [["The Royal Treasury", "Earn %d gold. How is your business. A tenth of it is ours."], ["Mr Pinch, Collector", "I would like to see you earn %d gold. I would like to stand quite close while you do it."]],
	"wood": [["The Carpenter", "Chop me %d wood. I have a very good idea for a chair."], ["The Royal Navy", "We need %d wood for a boat. The last one was made of bread."]],
	"stone": [["The Mason", "Dig out %d stone. The King wants a statue. He wants it bigger than he is."], ["The Highways Man", "%d stone to fill a hole in the road. We lost a horse in it. And a road."]],
	"soldiers": [["The Captain of the Guard", "Have %d soldiers. Two is a queue. More is an army."], ["A Nervous Man", "I heard a noise. Could there be %d soldiers, please. By tonight, if possible."]],
	"wolf": [["The Huntsman", "See off %d wolves. I would do it myself, but they know me."], ["A Hen", "Cluck. (%d wolves, dead. She was very firm about it.)"]],
	"coats": [["Granny Frost", "Get %d of you into a wool coat. I can see your knees from here."], ["The Royal Draught", "It is chilly in the palace. Somehow %d of you in coats will help."]],
	"bread": [["The Baker", "Bake %d loaves. My mother is coming and she counts."], ["The Royal Toast Office", "%d loaves. Sliced, when somebody works out how."]],
	"weds": [["The Vicar", "%d more couples under one roof. They are doing it in the hay and I have to bless that hay."], ["Mrs Trotter, No. 2", "Marry off %d couples. I have bought a hat."]],
	"build": [["The Royal Planner", "Build %d more: %s. I have already drawn it on the map, in ink."], ["The Neighbours", "We would like %d more: %s. Not next to us."]],
	"happy": [["The Royal Jester", "Get the village mood up to %d. I have tried jokes. They threw a cabbage."], ["The King's Doctor", "They look glum. Get the mood up to %d. Try lower prices. Do not try leeches."]],
	"item": [["The Royal Lost Property Office", "The King has lost his %s again. It is out there in the wild somewhere. Go and look."], ["King Osbert the Loud", "I put my %s down for one minute. Find it. Say nothing to the Queen."]],
	"nest": [["The Beekeeper", "Those are not bees. Please burn out the wasp nest. I am in the pond and I am not coming out."]],
	"crypt": [["The Bishop", "There is an old crypt out there and the lid is loose. Knock it down by daylight."]],
	"giant": [["King Osbert the Loud", "There is a giant. He has sat on a duke. It was one of the good dukes. Fell him."]]}
const DONE := ["Done, and hardly anybody hurt.", "The King nodded. He may have been asleep.", "Very good. Nobody expected that.", "Lovely. It will not last.", "Paid in full, with only one bent coin."]
const SHORT := {"coats": "Coats worn", "people": "People", "cows": "Cows fenced", "meals": "Meals put by", "born": "Babies born", "earn": "Gold earned", "wood": "Wood chopped", "stone": "Stone dug", "soldiers": "Soldiers", "wolf": "Wolves killed", "bread": "Loaves baked", "weds": "Couples wed", "happy": "Village mood", "nest": "Burn out the nest", "crypt": "Knock down the crypt", "giant": "Fell the giant"}
const GOODS := ["teapot", "shovel", "crown", "cheese"]

static func count(s: Sim, j: Dictionary) -> int:
	var x := 0
	match j.k:
		"people": x = s.folk().size()
		"cows": x = s.tame()
		"meals": x = s.meals()
		"born": x = s.born
		"earn": x = s.earned
		"wood", "stone", "bread", "weds", "coats": x = s.tally.get(j.k, 0)
		"soldiers": x = s.folk().filter(func(u): return u.job == "soldier").size()
		"wolf", "nest", "crypt", "giant": x = s.kills.get(j.k, 0)
		"build": x = s.of(j.x).size()
		"happy": x = mood(s)
		"item": x = 1 if s.got.has(j.x) else 0
	return clampi(x - j.base, 0, j.n)
static func mood(s: Sim) -> int: return int(s.folk().reduce(func(a, u): return a + u.mood, 0.0) / maxf(1, s.folk().size()))
static func label(j: Dictionary) -> String:
	if j.k == "item": return "Find the %s" % j.x.capitalize()
	if j.k == "build": return "Build: %s" % title(j.x, j.get("age", 0))
	return SHORT[j.k]

## Something the village could sensibly be asked for next
static func ask(s: Sim) -> Dictionary:
	var pop := s.folk().size(); var r := s.rng; var pool: Array = []; var now: Array = s.jobs.map(func(j): return j.k); var army := s.folk().filter(func(u): return u.job == "soldier").size()
	var j := {"id": s.next, "x": "", "base": 0, "by": 0, "age": s.era}; s.next += 1
	# the first few teach the ropes
	for q in [["pasture", 1], ["hut", 3], ["field", 1], ["tower", 1], ["garden", 1], ["bakery", 1], ["church", 1], ["cemetery", 1], ["wizard", 1]]:
		if s.of(q[0], false).size() < q[1] and s.jobs_done >= [0, 0, 2, 3, 3, 4, 6, 7, 9][["pasture", "hut", "field", "tower", "bakery", "garden", "church", "cemetery", "wizard"].find(q[0])] and not s.jobs.any(func(o): return o.x == q[0]):
			j.k = "build"; j.x = q[0]; j.n = q[1] - s.of(q[0]).size(); j.base = s.of(q[0]).size(); return _word(s, j, 60)
	if pop < CROWD * 0.88: pool += ["people", "people", "born", "weds"]
	if s.of("pasture").size() and s.tame() < 45: pool.append("cows")
	if s.of("fold").size(): pool.append("coats")
	if s.meals() < maxi(50, s.need() * 5): pool.append("meals")
	pool += ["earn", "wood", "stone", "build", "build"]
	if s.of("tower").size() and army < maxi(4, pop / 5): pool.append("soldiers")
	if s.raid_n > 1 and s.of("tower").size(): pool.append("wolf")
	if s.of("bakery").size() and s.of("field").size(): pool.append("bread")
	if mood(s) < 68: pool += ["happy", "happy"]
	if pop >= 13: pool += ["item", "item"]
	if army >= 5 and pop >= 22: pool += ["nest", "crypt"]
	if army >= 8 and pop >= 40: pool += ["giant", "giant"]
	pool = pool.filter(func(k): return not k in now and not k in s.lately)
	if pool.is_empty(): return {}
	j.k = pool[r.randi() % pool.size()]
	var fee := 50 + pop * 2
	match j.k:
		"people": j.n = mini(CROWD - 4, pop + maxi(3, int(pop * 0.22))); fee += 30
		"cows": j.n = s.tame() + r.randi_range(2, 4)
		"meals": j.n = clampi(int((s.meals() * 1.2 + pop * 1.1) / 5) * 5, 25, maxi(60, s.need() * 6))
		"born": j.n = 3 + pop / 12
		"earn": j.n = (150 + pop * 12) / 50 * 50
		"wood": j.n = (24 + s.jobs_done * 2) / 6 * 6
		"stone": j.n = (18 + s.jobs_done * 2) / 6 * 6
		"soldiers": j.n = army + r.randi_range(2, 3)
		"wolf": j.n = 3 + s.raid_n / 4
		"bread": j.n = 20 + pop / 10 * 5
		"weds": j.n = 1 + pop / 25
		"happy": j.n = mini(78, mood(s) + 12)
		"coats": j.n = 4 + pop / 12
		"build":
			var c: Array = []
			if s.empty_hut() == null: c += ["hut", "hut", "hut"]
			if s.of("coop").size() * 6 < pop: c += ["coop", "coop"]
			if s.of("well").size() * 12 < pop: c += ["well", "well"]
			if s.of("field").size() * 14 < pop: c.append("field")
			if s.of("bakery").size() * 26 < pop: c.append("bakery")
			for q in [["fishing", 26], ["gym", 45], ["beauty", 45], ["barber", 45], ["pub", 40], ["hospital", 60], ["sty", 34], ["fold", 34], ["stable", 60], ["kennel", 60], ["playground", 50], ["inn", 70], ["mill", 70], ["granary", 60], ["smoke", 70], ["jail", 90], ["green", 1000]]: if pop >= 14 and s.of(q[0]).size() * q[1] < pop and (not q[0] in ["fishing", "mill", "smoke"] or s.near_water()) and (q[0] != "mill" or s.of("field").size() > 0 and s.of("bakery").size() > 0) and (q[0] != "smoke" or s.of("fishing").size() + s.of("sty").size() > 0): c.append(q[0])
			if s.of("tower").size() * 40 < pop: c.append("tower")
			if s.of("church").size() * 60 < pop: c.append("church")
			if s.of("pasture").size() * 14 < pop: c.append("pasture")
			c = c.filter(func(t): return s.of(t, false).size() == s.of(t).size())
			if c.is_empty(): return {}
			j.x = c[r.randi() % c.size()]; j.n = 2 if j.x == "hut" and pop > 20 else 1; fee += int(s.price_of(j.x) * j.n * 0.6)
		"item":
			j.x = GOODS[r.randi() % 4]; j.n = 1; fee += 60; var p := _wild(s, 17, 34, 4); if p.x < 0: return {}
			s.got.erase(j.x); s._item(j.x, p); j.at = p
		"nest", "crypt", "giant":
			j.n = 1; fee += {"nest": 120, "crypt": 180, "giant": 350}[j.k]; var p := _wild(s, 24, 44, 11); if p.x < 0: return {}
			var u := s._spawn(j.k, p); u.hold = p; u.wait = 0.0; j.u = u.id; j.at = p
	if j.k in ["born", "earn", "wood", "stone", "bread", "weds", "coats"]: j.base = s.earned if j.k == "earn" else (s.born if j.k == "born" else s.tally.get(j.k, 0))
	if j.k in ["wolf", "nest", "crypt", "giant"]: j.base = s.kills.get(j.k, 0)
	if j.k == "build": j.base = s.of(j.x).size()
	if j.k in ["meals", "wood", "stone", "bread", "earn", "cows"] and s.jobs_done > 4 and r.randf() < 0.4: j.by = s.day() + 7; fee *= 2
	return _word(s, j, fee)
static func _word(s: Sim, j: Dictionary, fee: int) -> Dictionary:
	var a: Array = ASK[j.k][s.rng.randi() % ASK[j.k].size()]; var tx: String = a[1]
	j.who = a[0]; j.gold = fee / 5 * 5
	if j.k == "build": tx = tx % [j.n, title(j.x, s.era)]
	elif j.k == "item": tx = tx % j.x
	elif tx.count("%d") == 2: tx = tx % [j.n, j.n]
	elif "%d" in tx: tx = tx % j.n
	if s.era < 0:      # nobody has thought of kings yet
		var c: bool = s.era == -2; tx = tongue(s, tx)
		j.who = (["Chief Ug", "Mrs Ug", "Old Grunt", "Big Rock (it is a rock)", "The Shaman", "Little Ug"] if c else ["The Pharaoh", "The Pharaoh's Mother", "A Very Old Cat", "The Royal Embalmer", "The Man Who Counts Bricks", "A Priest of the Goose"])[s.rng.randi() % 6]
	j.say = tx; return j
## A reachable spot out in the wild, r0 to r1 from the middle and clear of any building
static func _wild(s: Sim, r0: float, r1: float, clear: float) -> Vector2:
	for i in 120:
		var p := s.start + Vector2.from_angle(s.rng.randf() * TAU) * s.rng.randf_range(r0, r1); var t := Vector2i(p)
		if t.x < 4 or t.y < 4 or t.x > D.S - 5 or t.y > D.S - 5 or not s.open(t) or s.sites.any(func(b): return b.mid().distance_to(p) < clear): continue
		if s._reach(s.start + Vector2(0, 1), p): return Vector2(t) + Vector2(0.5, 0.5)
	return Vector2(-1, -1)

## Twice a second
static func tick(s: Sim) -> void:
	# never quite the end
	if s.grown().size() < 2:
		for girl in [false, true]:
			var u := s._folk(girl, s.start + Vector2(1 if girl else 0, 4)); u.age = 19.0; u.mum = -200 - u.id
		s.gold = maxi(s.gold, 150); s.note("Two strangers have found an empty village. They have moved in and changed the locks.", "good", s.start)
	# the years
	var want := FIRST
	for i in range(FIRST, AGES.size()): if s.year() * hurry >= age(i).from: want = i
	if want > s.era: s.era = want; s.wave = s.time; s.ev("age", {"n": want})
	if s.wave >= 0:      # it spreads out from the middle, and every building it reaches is made new
		var reach := (s.time - s.wave) * SWEEP
		for b in s.sites:
			if b.done and b.style < s.era and b.type != "field" and not b.type in D.SAME and b.mid().distance_to(s.start) < reach: b.style = s.era; b.hp = D.B[b.type].hp; s.ev("rebuilt", {"id": b.id, "at": b.mid()})
		if reach > S * 1.5: s.wave = -1.0
	s.fix_t -= 0.5
	if s.fix_t <= 0:
		s.fix_t = (18.0 if s.era > 0 else 7.0) / hurry      # one house at a time
		var old := s.sites.filter(func(b): return b.done and b.style < s.era and b.type != "field" and not b.type in D.SAME)
		if old.size():
			old.sort_custom(func(a, b): return a.mid().distance_squared_to(s.start) < b.mid().distance_squared_to(s.start))
			var b: Site = old[0]; b.style += 1; b.hp = D.B[b.type].hp; s.ev("rebuilt", {"id": b.id, "at": b.mid()})
	var n := s.folk().size(); var r := rank(maxi(n, s.most))
	s.most = maxi(s.most, n)
	if r != s.rank: if s.rank != "": s.note("You are now a %s. There is a sign." % r, "good"); s.ev("rank")
	s.rank = r
	# the jobs
	for j in s.jobs.duplicate():
		if count(s, j) >= j.n:
			s.jobs.erase(j); s.jobs_done += 1; _lately(s, j.k); s.gold += j.gold; s.job_t = minf(s.job_t, 6.0)
			s.note("%s: done. %s +%d gold." % [label(j), DONE[s.rng.randi() % DONE.size()], j.gold], "coin", j.get("at", Vector2(-1, -1))); s.ev("jobdone")
		elif j.by > 0 and s.day() >= j.by: s.jobs.erase(j); _lately(s, j.k); s.note("%s: too late. %s got bored and went home." % [label(j), j.who], "bad")
	s.job_t -= 0.5
	if s.jobs.size() < (2 if s.jobs_done < 3 else 3) and s.job_t <= 0:
		s.job_t = 7.0; var j := ask(s)
		if not j.is_empty(): s.jobs.append(j); s.note("New job from %s: %s" % [j.who, j.say], "", j.get("at", Vector2(-1, -1)) if j.k != "item" else Vector2(-1, -1)); s.ev("newjob")
static func _lately(s: Sim, k: String) -> void:
	s.lately.append(k)
	if s.lately.size() > 3: s.lately.pop_front()
## Not that one, thank you
static func drop(s: Sim, id: int) -> void:
	for j in s.jobs.duplicate():
		if j.id != id: continue
		s.jobs.erase(j); _lately(s, j.k); s.job_t = 15.0
		if j.has("u") and s.unit(j.u): s.unit(j.u).alive = false
		if j.k == "item": s.items = s.items.filter(func(i): return i.t != j.x)
## Who is in charge depends on the year
static func tongue(s: Sim, tx: String) -> String:
	if s.era < 0: for q in [["King", "Chief" if s.era == -2 else "Pharaoh"]]: tx = tx.replace(q[0], q[1])
	return tx
