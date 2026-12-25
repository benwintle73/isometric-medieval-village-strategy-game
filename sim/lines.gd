class_name Lines
## What people say. Keyed by event; some lines belong to one person only.

const L := {
	"sow": ["In you go. Best behaviour.", "One for the crow, one for the frost, one for the pot.", "It's mud. It's always been mud."],
	"tend": ["Weeds. The only thing here with ambition.", "Grow, you layabouts."],
	"cut": ["Mind your ankles.", "That's bread, that is. Eventually."],
	"haul": ["It was lighter in the field.", "Mind your backs!", "No, no. I'll carry it. Alone. Uphill."],
	"chop": ["Sorry, tree.", "It started it."],
	"build": ["Nearly straight.", "That'll hold. Don't lean on it.", "Measure once, swear twice."],
	"forage": ["Edible. Probably.", "This one's looking at me."],
	"fish": ["Caught a boot. Left boot.", "Shh. They can hear you being hungry."],
	"bake": ["It's meant to be black there."],
	"eat": ["Needs salt.", "I've had worse. I made worse.", "Ah. Lumps."],
	"dear": ["How much?!", "For porridge?", "I'll just smell it, then."],
	"poor": ["We've not the coin.", "My stomach thinks my purse is dead."],
	"bare": ["Bare shelves. Again."],
	"cheap": ["At that price I'll have the lumpy one as well."],
	"order": ["Right you are.", "If I must.", "On my way.", "Was going to anyway."],
	"order_night": ["In the dark? Lovely.", "I had a bed, you know."],
	"cleared": ["Back to normal, then.", "Oh good. My own ideas again."],
	"sleep": ["Bed. Finally."],
	"flee": ["Nope!", "Not today!", "It's got TEETH!"],
	"hurt": ["OW.", "That's my good arm!"],
	"brave": ["You told me to stay. I'm staying.", "I'm not leaving the barley. Tell them that."],
	"kill": ["And STAY soggy!", "One less for supper."],
	"guard": ["All quiet. I don't care for it.", "Who goes there? Oh. A hen."],
	"cold": ["I can't feel my hat."],
	"frost": ["There it goes. All that weeding."],
	"idle": ["Nothing to do. Don't tell anyone.", "I'm supervising."],
	"bell": ["Everybody IN!", "That's the bell. That's the BELL."],
	"mourn": ["I keep laying the extra bowl.", "Quiet, isn't it."],
	"wade": ["Cold! Cold cold cold.", "Something touched my foot."],
	"train": ["Which end do I hold?"],
	"child": ["I found a worm!", "Are slubs ticklish?", "I'm nearly fourteen."],
	"wed": ["We're to share a roof. He snores. I'm told."],
}
const OWN := {
	"osric": {"sow": ["My father sowed this field. Badly."], "cut": ["Every ear. EVERY ear."], "idle": ["A field doesn't watch itself."], "order": ["Is it to do with barley?"]},
	"hesper": {"order": ["I'd already started.", "Somebody has to."], "haul": ["I've counted it. Twice."], "dear": ["I can do sums, you know."], "sow": ["Straight lines, Osric."]},
	"wren": {"flee": ["Mum? MUM."], "order": ["Me? Really?"], "guard": ["I was BORN for this. In spring."], "haul": ["Watch me carry two! ...One."]},
	"maud": {"order": ["In my day we had orders AND biscuits.", "At my age. Fine."], "haul": ["These knees predate the barn."], "eat": ["I've buried better cooks."], "idle": ["I'm not idle. I'm retired."], "flee": ["I'm walking quickly. It's different."], "dear": ["I remember when porridge was a ha'penny and came with a chair."]},
	"col": {"fish": ["That one winked.", "The big one's down there. We've an understanding."], "forage": ["Tamsin likes the red ones. No reason."], "order": ["Is Tamsin going?"], "wade": ["The fish are laughing."]},
	"tamsin": {"build": ["Who built the last one? ...Oh. Me."], "idle": ["The barn leans. I've said it leans."], "order": ["Does it need nails?"], "chop": ["You'll make a fine door."], "sleep": ["The barn loft has character. And owls."]},
}

static func pick(key: String, who: String, rng: RandomNumberGenerator) -> String:
	var own: Array = OWN.get(who, {}).get(key, [])
	if own.size() > 0 and rng.randf() < 0.6:
		return own[rng.randi() % own.size()]
	var a: Array = L.get(key, [])
	return a[rng.randi() % a.size()] if a.size() > 0 else ""

const BOY := ["Alder", "Perkin", "Wat", "Hob", "Ned", "Rafe", "Tobin", "Giles"]
const GIRL := ["Bramble", "Elfrida", "Joan", "Marjory", "Nell", "Sib", "Posy", "Ysolt"]
