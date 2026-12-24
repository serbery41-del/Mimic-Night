extends RefCounted
# the manager's manual. Each night it only has pages for what is coming that night.

# id -> [name, model, camera height, text]
const PAGES := {
	"mimic": ["THE MIMIC", "mimic_true", 2.8, "Looks like a customer. It can't copy everything: compare the face with the photo, ask about their life, check the station records, and look for wrong teeth or eyes.\n\nBEAT IT: the sword (1 or R).\nNever draw on a real person."],
	"long": ["THE LONG MAN", "long_man", 3.6, "Stands inside the station. Moves only when nobody is looking at him.\n\nBEAT HIM: keep your eyes on him, take out the camera (2) and photograph him."],
	"biter": ["THE SNACK BITER", "snack_biter", 1.7, "One stock box is alive. Shine a light on a box before you lift it: this one looks back.\n\nBEAT IT: throw hot sauce (4) at the box."],
	"crawler": ["THE PUMP CRAWLER", "pump_crawler", 2.0, "Skitters at you out in the yard. It drinks from the pumps.\n\nBEAT IT: slam the red PUMP SHUT-OFF behind the pumps."],
	"listener": ["THE LISTENER", "listener", 2.6, "No eyes. It hears footsteps, sword swings and your microphone.\n\nBEAT IT: stand still or CROUCH (hold Ctrl) and be quiet until it gets bored."],
	"moth": ["THE MOTH", "moth", 2.6, "Flies to light, faster if your flashlight is on.\n\nBEAT IT: fire a flare (3). It chases the flare and burns. More flares in storage."],
	"static": ["THE STATIC", "static", 3.2, "The office screen starts crackling and counting down.\n\nBEAT IT: press E at the screen and tune your signal until the waves match."],
	"lurker": ["THE ONE WHO CALLS / THIEVES", "thief", 2.2, "Thieves grab stock and run: get close and press E.\n\nSometimes a voice calls you outside. DO NOT FOLLOW. If you did, shine your flashlight up at the pump canopy roof, then use the sword."],
	"beams": ["HIGH BEAMS", "high_beams", 2.6, "A car with no driver pulls into the drive-thru.\n\nBEAT IT: stand at the window, look at it and switch your flashlight on (F) three times."],
	"manager": ["THE MANAGER", "manager", 2.6, "(This page is torn out. Somebody wrote over what is left:)\n\nIf he ever says you never clocked out: CLOCK OUT at the time clock. Fuel the truck. Go."],
	"grim_reaper": ["GRIM REAPER", "grim_reaper", 3.0, "When the clock runs backwards, he is walking.\n\nPunch your time card again before he reaches you."],
	"bear": ["THE BEAR", "bear", 2.8, "Bins crash outside. It wants the trash.\n\nTake the bag by the front door to the dumpster."],
	"old_jubilee": ["OLD JUBILEE", "old_jubilee", 2.8, "Winding. Ticking. Drums.\n\nCut the power at the fuse box until he winds down. Then turn it back on."],
	"krampus": ["KRAMPUS", "krampus", 3.2, "Chains. He only takes the lazy.\n\nHe spills something. Clean it up while he watches."],
	"plague_doctor": ["PLAGUE DOCTOR", "plague_doctor", 3.0, "Coughing on the radio.\n\nBrew him a coffee at the counter and offer him the cup."],
	"scarecrow": ["SCARECROW", "scarecrow", 3.0, "Straw on the floor.\n\nKeep your flashlight OFF him. Light wakes him. Leave him in the dark and he goes."],
	"wendigo": ["WENDIGO", "wendigo", 3.6, "A friend's voice calls your name. It is not your friend.\n\nFire a flare at it (3)."],
	"mummy": ["MUMMY", "mummy", 2.8, "Dust and a slow shuffle.\n\nOne bandage is loose. Cut it with the sword."],
	"lantern_head": ["LANTERN HEAD", "lantern_head", 2.9, "An orange glow.\n\nHit it with hot sauce (4). The pumpkin can't keep its flame."],
	"giggles": ["GIGGLES", "giggles", 3.0, "A balloon drifts in.\n\nPop it with the sword. Then DON'T MAKE A SOUND."],
	"porcelain_doll": ["PORCELAIN DOLL", "porcelain_doll", 2.2, "Somewhere new every time you look.\n\nPhotograph her. Then carry her to the lockers and shut her in."],
	"whistler": ["THE WHISTLER", "whistler", 3.0, "His whistle lies: LOUD means far, QUIET means close.\n\n- Find the night dog. It stays with you all night and runs him off.\n- Crack the whip (sold at the market across the road, key 5) when he is in reach.\n- Crouch behind the counter until the whistle gets loud.\n- Close the curtains at the window he is looking in."],
}
const NIGHT := {
	1: ["mimic"],
	2: ["mimic", "long", "biter"],
	3: ["mimic", "long", "biter", "crawler", "listener"],
	4: ["mimic", "long", "biter", "crawler", "listener", "moth", "static", "lurker"],
	5: ["mimic", "long", "biter", "crawler", "listener", "moth", "static", "lurker", "beams", "manager"],
	6: ["grim_reaper", "bear", "old_jubilee", "krampus", "plague_doctor", "scarecrow", "wendigo", "mummy", "lantern_head", "giggles", "porcelain_doll", "whistler"],
}
const FIRST := ["HOW TO SURVIVE", "", 0.0, "WASD move    Shift sprint    Ctrl crouch (quiet)\nE use    F flashlight    Tab job list    B this book\nG drop\n1 sword   2 camera   3 flare   4 hot sauce\nT quick chat (co-op)\n\nServe the customers, finish the jobs, stay alive until 6 AM.\nReal IDs: NV- numbers, a date that exists, not expired (today 23 DEC 2026). Mimics slip only for a moment: keep watching.\nLow sanity: step outside, or buy from the market across the road.\nOffer less than the price if you dare. Too low and he throws you out.\n\nTurn the page for tonight's visitors."]
