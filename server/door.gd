class_name Door
extends RefCounted
## Who may come in, and who may throw others out: the bans, the word that makes a
## player an admin, and a password, for a server that is not for everybody.
##
## The first two are files that can be read and changed by hand, beside the settings of
## whoever runs the server. A player who runs the game on that same computer has
## the word already; anybody else types it in once. It is never sent: the player
## answers a number the server made up with a hash of the two (answer()).

const BANS := "bans.txt"
const WORD := "admin.txt"
const BANS_HEAD := "# One ban a line: internet address, id of the copy of the game, day, name. A dash is for not known.\n# Delete a line to let that player back in. It counts at once.\n"
## No letters or numbers that look alike.
const LETTERS := "abcdefghjkmnpqrstuvwxyz23456789"
## Wrong words from one connection before it is closed.
const TRIES := 5
## Wrong passwords from one internet address before it has to wait, and for how many
## seconds. A short password could be found by trying otherwise.
const GUESSES := 10
const WAIT := 60
## The most that are sent to an admin, newest first.
const LISTED := 100


class Ban:
	var place := "" ## as Door.place() gives it; "" when it is not known, or this computer
	var id := ""
	var day := ""
	var name := ""

	## What an admin's game calls it by.
	func key() -> String:
		return id if id != "" else place


var bans: Array[Ban] = []
var word := ""
## What one has to know to be let in, "" for nothing: then anybody may join.
var password := ""
var _guesses := {} # where from -> [how many wrong ones, since when in msec]

var _folder := ""
var _read_at := -1


## Kept in `folder`, which is made if need be. Without one, nothing is kept.
func _init(folder := "") -> void:
	_folder = folder
	if _folder == "":
		word = make_word()
		return
	word = read_word(_folder)
	if word == "":
		word = make_word()
		var f := FileAccess.open(_folder.path_join(WORD), FileAccess.WRITE)
		if f != null:
			f.store_line(word)
	_read_bans()


## Where the word is to be found.
func word_file() -> String:
	return ProjectSettings.globalize_path(_folder.path_join(WORD))


func bans_file() -> String:
	return ProjectSettings.globalize_path(_folder.path_join(BANS))


static func read_word(folder: String) -> String:
	var f := FileAccess.open(folder.path_join(WORD), FileAccess.READ)
	return f.get_line().strip_edges() if f != null else ""


static func make_word() -> String:
	var bytes := Crypto.new().generate_random_bytes(12)
	var out := ""
	for i in bytes.size():
		if i > 0 and i % 4 == 0:
			out += "-"
		out += LETTERS[bytes[i] % LETTERS.length()]
	return out


## What proves that somebody knows the word, `asked` being the server's bytes.
static func answer(asked: PackedByteArray, the_word: String) -> PackedByteArray:
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256, the_word.strip_edges().to_utf8_buffer(), asked)


func proves(asked: PackedByteArray, given: PackedByteArray) -> bool:
	return Crypto.new().constant_time_compare(answer(asked, word), given)


## Whether `given`, the answer to `asked`, opens the door. An admin need not know
## the password as well, so on the server's own computer nobody has to type it.
func opens(asked: PackedByteArray, given: PackedByteArray) -> bool:
	return password == "" or proves(asked, given) or Crypto.new().constant_time_compare(answer(asked, password), given)


## Somebody at `address` gave a wrong password. Behind a tunnel everybody seems to be
## on this computer, and one of them must not lock the others out.
func guessed(address: String) -> void:
	var from := place(address)
	if from == "":
		return
	for other: String in _guesses.keys():
		if Time.get_ticks_msec() - int(_guesses[other][1]) > WAIT * 1000:
			_guesses.erase(other)
	if not _guesses.has(from):
		_guesses[from] = [0, Time.get_ticks_msec()]
	_guesses[from][0] += 1


func must_wait(address: String) -> bool:
	var so_far: Array = _guesses.get(place(address), [0, 0])
	return so_far[0] >= GUESSES and Time.get_ticks_msec() - int(so_far[1]) <= WAIT * 1000


## An internet address as bans go by it. The far half of an IPv6 address
## changes by itself every day, and the near half stands for the household.
## "" for this computer: everybody seems to come from there when the server is
## reached through a tunnel.
static func place(address: String) -> String:
	if is_here(address):
		return ""
	if not address.contains(":"):
		return address
	var near := address.get_slice("::", 0).split(":", false)
	while near.size() < 4:
		near.append("0")
	return ":".join(near.slice(0, 4)).to_lower()


static func is_here(address: String) -> bool:
	return address == "" or address == "localhost" or address.begins_with("127.") or address == "::1" or address == "0:0:0:0:0:0:0:1"


## The id of a copy of the game: 32 hexadecimal digits, or "".
static func tidy_id(id: String) -> String:
	return id if id.length() == 32 and id.is_valid_hex_number() and not id.begins_with("-") else ""


func is_banned(address: String, id: String) -> bool:
	_read_bans()
	var from := place(address)
	for b in bans:
		if (b.id != "" and b.id == id) or (b.place != "" and b.place == from):
			return true
	return false


func ban(who: String, address: String, id: String) -> void:
	_read_bans()
	var b := Ban.new()
	b.name = Console.tidy(who).strip_edges()
	b.place = place(address)
	b.id = id
	b.day = Time.get_date_string_from_system()
	if b.key() == "":
		return
	bans.append(b)
	_write_bans()


## Whether there was such a ban.
func lift(key: String) -> bool:
	_read_bans()
	var keep := bans.filter(func(b: Ban) -> bool: return b.key() != key)
	if key == "" or keep.size() == bans.size():
		return false
	bans.assign(keep)
	_write_bans()
	return true


## Again whenever somebody has changed the file.
func _read_bans() -> void:
	if _folder == "":
		return
	var path := _folder.path_join(BANS)
	var changed := int(FileAccess.get_modified_time(path)) if FileAccess.file_exists(path) else 0
	if changed == _read_at:
		return
	_read_at = changed
	bans.clear()
	var f := FileAccess.open(path, FileAccess.READ)
	while f != null and not f.eof_reached():
		var line := f.get_line().strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		var parts := line.split(" ", false, 3)
		var b := Ban.new()
		b.place = "" if parts[0] == "-" else place(parts[0])
		b.id = tidy_id(parts[1]) if parts.size() > 1 else ""
		b.day = parts[2] if parts.size() > 2 else ""
		b.name = Console.tidy(parts[3]) if parts.size() > 3 else ""
		if b.key() != "":
			bans.append(b)


func _write_bans() -> void:
	if _folder == "":
		return
	var path := _folder.path_join(BANS)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("The bans could not be saved to %s." % bans_file())
		return
	f.store_string(BANS_HEAD)
	for b in bans:
		f.store_line("%s %s %s %s" % [b.place if b.place != "" else "-", b.id if b.id != "" else "-", b.day, b.name])
	f.close()
	_read_at = int(FileAccess.get_modified_time(path))
