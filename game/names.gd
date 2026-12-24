extends RefCounted
# player names: short, readable, and nothing rude

# roots that are refused anywhere inside a name
const BAD := ["fuck", "shit", "bitch", "cunt", "dick", "cock", "pussy", "porn", "sex", "nigg", "nigr", "fag", "rape", "nazi", "hitler", "slut", "whore", "penis", "vagin", "boob", "tits", "anus", "asshole", "bastard", "retard", "kys", "killyourself", "jizz", "dildo", "wank",
	"sharmot", "sharmut", "khawal", "5awal", "a7a", "kosom", "kosomak", "ksomk", "metnak", "mtnak", "zeby", "zebi", "kos", "manyok", "3ars", "gazma"]
# short words are only refused when they are the whole word, so "Kostas" or "Essex" style names still pass
const WHOLE := ["ass", "cum", "fag", "sex", "kos", "a7a", "tit"]
const RESERVED := ["host", "friend", "admin", "you", "manager", "p1", "p2", "p3", "p4"]

static func plain(s: String) -> String:
	var t := s.to_lower()
	for pair in [["0", "o"], ["1", "i"], ["!", "i"], ["3", "e"], ["4", "a"], ["@", "a"], ["$", "s"], ["8", "b"]]:
		t = t.replace(pair[0], pair[1])
	return t

# "" if the name is fine, otherwise why not
static func problem(name: String) -> String:
	var n := name.strip_edges()
	if n.length() < 2:
		return "Too short: use at least 2 characters."
	if n.length() > 12:
		return "Too long: 12 characters at most."
	var rx := RegEx.create_from_string("^[A-Za-z0-9 _-]+$")
	if not rx.search(n):
		return "Only English letters, numbers, spaces, - and _."
	if not RegEx.create_from_string("[A-Za-z]").search(n):
		return "Put at least one letter in it."
	var low := n.to_lower()
	if low in RESERVED:
		return "That name is taken by the game."
	var words := low.replace("-", " ").replace("_", " ").split(" ", false)
	var forms: Array = []
	for f in [low, plain(low)]:
		var joined: String = f.replace(" ", "").replace("-", "").replace("_", "")
		var squeezed := ""                       # fuuuck -> fuck
		for c in joined:
			if squeezed == "" or squeezed[-1] != c:
				squeezed += c
		forms.append(joined)
		forms.append(squeezed)
	for bad in BAD:
		if bad in WHOLE:
			if bad in words or bad in forms:
				return "Pick a cleaner name."
		else:
			for f in forms:
				if bad in f:
					return "Pick a cleaner name."
	return ""

static func clean(name: String, fallback: String) -> String:
	return name.strip_edges() if problem(name) == "" else fallback
