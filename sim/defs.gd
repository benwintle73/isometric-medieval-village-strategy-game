class_name Defs
## Every number the player can feel lives here, so balance is one file.

const W := 48
const H := 48
const DAY_LEN := 100.0          # seconds at 1x
const DAYS_PER_SEASON := 4
const DAYS_PER_YEAR := 16
const SEASONS := ["Spring", "Summer", "Autumn", "Winter"]

# Fractions of a day. 0.0 is dawn.
const T_WARN := 0.38            # the bell speaks
const T_CALL_IN := 0.60         # the bell calls everyone in
const T_DUSK := 0.62            # creatures leave the marsh
const T_PAYDAY := 0.66
const T_BED := 0.72

const WAGE := 2
const GUARD_WAGE := 4
const PRICE_START := 2
const PRICE_MAX := 5
const MEAL := 75.0              # fullness restored by a meal
const FOOD_DRAIN := 75.0        # per day
const WATER_DRAIN := 85.0
const REST_DRAIN := 78.0
const WALK := 2.0
const WORK_AGE := 14
const RETIRE_AGE := 62
const OLD_AGE := 70
const INFANT_AGE := 4
const CARRY_FOOD := 6
const CARRY_TIMBER := 3
const TRAIN_COST := 12
const TIMBER_TARGET := 28
const FOODS := ["bread", "forage", "fish", "grain"]
const NEEDED_SURVIVORS := 4

const BUILDINGS := {
	"barn": {"name": "Long Barn", "w": 4, "h": 3, "hp": 130.0, "timber": 0, "coin": 0, "work": 0.0, "store": true,
		"blurb": "Holds everything worth stealing. If it falls, so does the hamlet."},
	"cottage": {"name": "Cottage", "w": 2, "h": 2, "hp": 80.0, "timber": 9, "coin": 8, "work": 26.0, "beds": 4, "build": true,
		"blurb": "Sleeps four. Couples need one of their own before they will marry, and room before they will have children."},
	"field": {"name": "Barley Field", "w": 4, "h": 3, "hp": 1.0, "timber": 0, "coin": 2, "work": 0.0, "build": true,
		"blurb": "Sow in spring, reap in autumn, before the first frost. Dark soil by the river yields more, but so does temptation: the marsh is close."},
	"fishery": {"name": "Fishing Stage", "w": 2, "h": 2, "hp": 40.0, "timber": 4, "coin": 3, "work": 14.0, "build": true,
		"blurb": "Must stand beside the river. Foragers fish here all year, even in winter."},
	"granary": {"name": "Granary", "w": 2, "h": 2, "hp": 60.0, "timber": 6, "coin": 4, "work": 18.0, "store": true, "build": true,
		"blurb": "A second place to put things down. Build it near a far field to shorten the carrying."},
	"bakery": {"name": "Bakery", "w": 3, "h": 2, "hp": 70.0, "timber": 8, "coin": 8, "work": 24.0, "build": true,
		"blurb": "Two grain become three loaves, if somebody will stand at the oven."},
	"watchpost": {"name": "Watch Post", "w": 2, "h": 2, "hp": 90.0, "timber": 7, "coin": 8, "work": 22.0, "build": true,
		"blurb": "Trains any grown villager as a guard, for coin. They stop doing whatever they were good at."},
	"brazier": {"name": "Brazier", "w": 1, "h": 1, "hp": 20.0, "timber": 2, "coin": 2, "work": 6.0, "build": true,
		"blurb": "Lit at dusk for one timber a night. Marsh folk lose their nerve near fire."},
	"well": {"name": "Well", "w": 1, "h": 1, "hp": 50.0, "timber": 3, "coin": 4, "work": 16.0, "build": true,
		"blurb": "Water, free of charge. The only thing in the hamlet that is."},
	"market": {"name": "Market Stall", "w": 2, "h": 1, "hp": 50.0, "timber": 0, "coin": 0, "work": 0.0,
		"blurb": "Every household buys its meals here. You set the price; everyone has a view on it."},
	"bridge": {"name": "The Crossing", "w": 7, "h": 2, "hp": 60.0, "timber": 10, "coin": 0, "work": 50.0,
		"blurb": "Four planks and a rumour. A brave soul can wade it. Nobody can carry timber over it until it is mended."},
	"bell": {"name": "The Old Bell", "w": 2, "h": 2, "hp": 100.0, "timber": 7, "coin": 8, "work": 44.0,
		"blurb": "Restored, it warns of raids hours ahead, calls folk indoors, and its note frays the nerves of anything from the marsh."},
}
const BUILD_ORDER := ["field", "cottage", "fishery", "granary", "bakery", "watchpost", "brazier", "well"]

const OCCUPATIONS := {
	"farmer": {"name": "Farmer", "does": "sows, weeds and reaps"},
	"hauler": {"name": "Carrier", "does": "keeps the market stocked and brings in sheaves"},
	"builder": {"name": "Builder", "does": "builds, mends and fells timber"},
	"woodcutter": {"name": "Woodcutter", "does": "fells timber"},
	"forager": {"name": "Forager", "does": "gathers wild food and fishes"},
	"baker": {"name": "Baker", "does": "turns grain into bread"},
	"guard": {"name": "Guard", "does": "keeps watch, and keeps things out"},
}
const OCC_ORDER := ["farmer", "hauler", "builder", "woodcutter", "forager", "baker"]

const JOBS := {
	"farmer": ["sheaves", "cut", "sow", "tend"],
	"hauler": ["market", "water", "sheaves", "supply", "build"],
	"builder": ["build", "repair", "chop"],
	"woodcutter": ["chop"],
	"forager": ["forage"],
	"baker": ["bake"],
}
const COMMON_JOBS := ["market", "sheaves", "cut", "sow", "build", "water", "repair", "tend", "chop", "forage"]
const LIGHT_JOBS := ["market", "water"]

# day (0-based within the year), slubs, grubbocks
const RAIDS := [[3, 1, 0], [6, 2, 0], [8, 2, 0], [10, 3, 0], [11, 4, 0], [13, 4, 0], [15, 5, 1]]

const CREATURES := {
	"slub": {"name": "Slub", "hp": 52.0, "dmg": 9.0, "rate": 1.3, "speed": 1.45, "nerve": 38.0, "loot": 5,
		"blurb": "Two parts mud, one part appetite. Wants the barley. Will settle for whoever is standing in it."},
	"grubbock": {"name": "Grubbock", "hp": 150.0, "dmg": 20.0, "rate": 2.0, "speed": 1.15, "nerve": 46.0, "loot": 99,
		"blurb": "What slubs hope to be when they grow up. Wants the barn itself."},
}
