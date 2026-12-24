extends Node
# Room codes over Steam: the host makes a lobby tagged with a short code, the friend
# searches for that code, then the two connect through Steam's network.
# Uses Valve's public test app (480), so Steam shows the game as "Spacewar".

const APP_ID := 480
const GAME := "mimic_night_shift_dpr"    # 480 is shared by many people: only match our own lobbies
const VERSION := "3"
const LETTERS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"   # no 0/O or 1/I mix-ups

var net                     # net.gd
var api: Object = null      # the Steam singleton, only once it has started
var want := ""              # "", "host" or "join"
var lobby := 0
var code := ""

# returns "" when Steam is ready, otherwise what to tell the player
func start() -> String:
	if api:
		return ""
	if not Engine.has_singleton("Steam"):
		return "The Steam files are missing. Unzip the whole game folder again."
	var steam := Engine.get_singleton("Steam")
	var result: Dictionary = steam.steamInitEx(APP_ID, false)
	if int(result.get("status", 1)) != 0:
		return "Could not reach Steam. Open Steam, log in, then try again."
	use(steam)
	return ""

func use(steam: Object) -> void:
	api = steam
	api.initRelayNetworkAccess()
	api.lobby_created.connect(_created)
	api.lobby_match_list.connect(_found)
	api.lobby_joined.connect(_entered)

func _process(_delta: float) -> void:
	if api:
		api.run_callbacks()

func host() -> void:
	net.close()
	var problem := start()
	if problem != "":
		net.ui.lobby_status(problem)
		return
	want = "host"
	code = ""
	for i in 5:
		code += LETTERS[randi() % LETTERS.length()]
	net.ui.lobby_status("Making a room...")
	api.createLobby(2, 4)          # public (so the code can find it), four people

func join(typed: String) -> void:
	net.close()
	var wanted := typed.strip_edges().to_upper()
	if wanted.length() != 5:
		net.ui.lobby_status("Type the host's 5-letter room code.")
		return
	var problem := start()
	if problem != "":
		net.ui.lobby_status(problem)
		return
	want = "join"
	net.ui.lobby_status("Looking for room %s..." % wanted)
	api.addRequestLobbyListStringFilter("game", GAME, 0)
	api.addRequestLobbyListStringFilter("version", VERSION, 0)
	api.addRequestLobbyListStringFilter("code", wanted, 0)
	api.addRequestLobbyListDistanceFilter(3)      # anywhere in the world
	api.requestLobbyList()

func _created(result: int, id: int) -> void:
	if want != "host":             # the player backed out while Steam was still working
		if result == 1:
			api.leaveLobby(id)
		return
	var peer: MultiplayerPeer = make_peer(0) if result == 1 else null
	if not peer:
		if result == 1:
			api.leaveLobby(id)
		want = ""
		net.ui.lobby_status("Steam could not make a room. Try again.")
		return
	lobby = id
	api.setLobbyData(id, "game", GAME)
	api.setLobbyData(id, "version", VERSION)
	api.setLobbyData(id, "code", code)
	net.began_hosting(peer)
	net.ui.lobby_status("Waiting for friends...")

func _found(lobbies: Array) -> void:
	if want != "join":
		return
	if lobbies.is_empty():
		want = ""
		net.ui.lobby_status("No room with that code. Check it, and that the host is still waiting.")
		return
	api.joinLobby(lobbies[0])

func _entered(id: int, _permissions: int, _locked: bool, response: int) -> void:
	if want == "host":             # Steam also reports this for our own room
		return
	if want != "join":
		if response == 1:
			api.leaveLobby(id)
		return
	if response != 1:
		want = ""
		net.ui.lobby_status("Could not enter that room. It may be full.")
		return
	lobby = id
	var owner_id: int = api.getLobbyOwner(id)
	if owner_id == api.getSteamID():
		leave()
		net.ui.lobby_status("Both players need their own Steam account.")
		return
	var peer: MultiplayerPeer = make_peer(owner_id)
	if not peer:
		leave()
		net.ui.lobby_status("Could not connect through Steam. Try again.")
		return
	net.began_joining(peer)
	net.ui.lobby_status("Connecting...")

# host_id 0 means "I am the host"
func make_peer(host_id: int) -> MultiplayerPeer:
	var peer: MultiplayerPeer = ClassDB.instantiate("SteamMultiplayerPeer")
	var error: int = peer.create_host(0) if host_id == 0 else peer.create_client(host_id, 0)
	return peer if error == OK else null

func leave() -> void:
	if api and lobby != 0:
		api.leaveLobby(lobby)
	lobby = 0
	code = ""
	want = ""
