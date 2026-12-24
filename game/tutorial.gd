extends RefCounted
# the basics. What each visitor does is in the manager's book (B)

# [title, model or "", model height to frame, text]
const PAGES := [
	["THE JOB", "clerk_a", 2.0, "Each night: serve 5 real customers and finish 5 jobs.\n\nWASD move    SHIFT sprint    CTRL crouch (quiet)    TAB job list    B manual    E use    HOLD E for some jobs    F flashlight\n1 sword   2 camera   3 flare gun   4 hot sauce    LEFT CLICK use it    ESC pause\nCO-OP: T then a number to talk.\n\nYellow arrows show jobs. Green arrows show where to put things.\nYour heart beats faster when something is close.\nCoffee gives back one nerve, once a night."],
	["CUSTOMERS", "customer_granny", 2.2, "Look at them, then press E to open their ID.\nAsk the five questions. Open the station records and compare.\n\nMimics slip up: extra teeth, a third eye, black eyes, a photo that is someone else, an expired or impossible ID, a misspelt name, or answers that don't match the records.\nAt the drive-thru, the car outside shows the real colour.\n\nReal person: SERVE."],
	["THIEVES AND DELIVERIES", "thief", 2.2, "Thieves walk in, grab stock and run. Get close and press E to stop them.\n\nDELIVERIES: take the parcel from the back wall, load the truck, get in, drive east, knock, and check their ID like any customer. W gas, S brake, A/D steer, E to get out."],
]
