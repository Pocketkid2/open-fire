class_name NetTransport
extends Node
## Thin wrapper over ENet: raw byte packets, reliable or unreliable, plus a
## built-in bad-network simulator for testing.
##
## Nothing here is polled automatically. The owner calls poll() when it wants
## incoming packets and flush() when it wants queued ones on the wire, which
## keeps network timing tied to the simulation tick.

signal peer_connected(peer: int)
signal peer_disconnected(peer: int)
signal connected
signal connection_failed
signal disconnected(silent: float) ## and for how many seconds nothing had come from the server
signal packet(peer: int, data: PackedByteArray)

const SERVER_PEER := 1
## A goodbye goes out this often, since nobody stays to send it again.
const GOODBYES := 3
## A server lets this many times more connections open than it has room for
## players, so that some that never say a word do not keep the players out.
const SPARE := 4

## Simulated one-way conditions applied to everything this side sends.
var sim_lag_ms := 0.0
var sim_jitter_ms := 0.0
var sim_loss := 0.0

var bytes_out := 0
var bytes_in := 0
var packets_out := 0
var packets_in := 0

var _peer: ENetMultiplayerPeer
var _heard := {} # peers now connected (for a client the server) -> msec when they were last heard
var _is_server := false
var _was_connected := false
var _delayed: Array = [] # [deliver_usec, peer, data, reliable]
var _last_reliable_usec := 0
var _rng := RandomNumberGenerator.new()


func host(port: int, max_clients: int) -> Error:
	_peer = ENetMultiplayerPeer.new()
	var err := _peer.create_server(port, max_clients * SPARE)
	if err != OK:
		_peer = null
		return err
	_is_server = true
	_peer.peer_connected.connect(func(id: int) -> void:
		_heard[id] = Time.get_ticks_msec()
		_set_up(_peer.get_peer(id))
		peer_connected.emit(id))
	_peer.peer_disconnected.connect(func(id: int) -> void:
		if _heard.has(id):
			peer_disconnected.emit(id)
			_heard.erase(id))
	return OK


func join(address: String, port: int) -> Error:
	_peer = ENetMultiplayerPeer.new()
	var err := _peer.create_client(address, port)
	if err != OK:
		_peer = null
		return err
	_is_server = false
	_was_connected = false
	return OK


func is_active() -> bool:
	return _peer != null


func is_server() -> bool:
	return _is_server


func close() -> void:
	if _peer:
		_peer.close()
		_peer = null
	_heard.clear()
	_delayed.clear()
	_was_connected = false


## A client hangs up with `goodbye` as its last packet. ENet's own message that
## a peer disconnects is left out: arriving in the same tick, it would make ENet
## throw the goodbye away unread. The server answers with drop().
func leave(goodbye: PackedByteArray) -> void:
	if _peer and not _is_server and _peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		for i in GOODBYES:
			_put(SERVER_PEER, goodbye, false)
			flush()
		_peer.get_peer(SERVER_PEER).reset()
	close()


func kick(peer: int) -> void:
	if _peer and _is_server and _heard.has(peer): # they may have hung up already
		_peer.disconnect_peer(peer)


## Forget a peer that said goodbye, without waiting for an answer and without
## peer_disconnected.
func drop(peer: int) -> void:
	if _peer and _is_server and _heard.erase(peer):
		_peer.disconnect_peer(peer, true)


## Where a peer connects from: "" once they are gone.
func address(peer: int) -> String:
	var link := _peer.get_peer(peer) if _peer and _heard.has(peer) else null
	return link.get_remote_address() if link else ""


## How long a message to a peer and the answer take, in milliseconds, and how
## much more it may be at times. ENet measures it with its own messages, so it is
## not for the game at the other end to say. What the simulator adds here counts
## twice: it is meant to be told to both ends.
func round_trip(peer: int) -> Vector2:
	var link := _peer.get_peer(peer) if _peer and _heard.has(peer) else null
	if link == null:
		return Vector2.ZERO
	return Vector2(link.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME) + 2.0 * sim_lag_ms + sim_jitter_ms,
			2.0 * link.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME_VARIANCE) + sim_jitter_ms)


## Measure the way to a peer and back again. ENet only does it by itself while
## it hears nothing from them.
func ping(peer: int) -> void:
	var link := _peer.get_peer(peer) if _peer and _heard.has(peer) else null
	if link:
		link.ping()


func peers() -> Array:
	return _heard.keys()


## How many are connected, whether they have joined the match yet or not.
func peer_count() -> int:
	return _heard.size()


## How many seconds ago a peer was last heard. A client asks about SERVER_PEER,
## a server also while peer_disconnected is being told about somebody.
func silence(peer: int) -> float:
	return (Time.get_ticks_msec() - int(_heard.get(peer, Time.get_ticks_msec()))) / 1000.0


## Receive everything that has arrived and deliver any delayed sends that are due.
func poll() -> void:
	if _peer == null:
		return
	_peer.poll()

	if not _is_server:
		var status := _peer.get_connection_status()
		if status == MultiplayerPeer.CONNECTION_CONNECTED and not _was_connected:
			_was_connected = true
			_heard[SERVER_PEER] = Time.get_ticks_msec()
			_set_up(_peer.get_peer(SERVER_PEER))
			connected.emit()
		elif status == MultiplayerPeer.CONNECTION_DISCONNECTED:
			var had := _was_connected
			var silent := silence(SERVER_PEER)
			close()
			if had:
				disconnected.emit(silent)
			else:
				connection_failed.emit()
			return

	while _peer and _peer.get_available_packet_count() > 0:
		var from := _peer.get_packet_peer()
		var data := _peer.get_packet()
		bytes_in += data.size()
		packets_in += 1
		if _heard.has(from):
			_heard[from] = Time.get_ticks_msec()
		packet.emit(from, data)
	_give_up()

	if not _delayed.is_empty():
		var now := Time.get_ticks_usec()
		var i := 0
		while i < _delayed.size():
			var d: Array = _delayed[i]
			if d[0] <= now:
				_put(d[1], d[2], d[3])
				_delayed.remove_at(i)
			else:
				i += 1


func send(peer: int, data: PackedByteArray, reliable: bool) -> void:
	if _peer == null:
		return
	if sim_lag_ms <= 0.0 and sim_jitter_ms <= 0.0 and sim_loss <= 0.0:
		_put(peer, data, reliable)
		return
	if not reliable and _rng.randf() < sim_loss:
		return
	var delay := sim_lag_ms + _rng.randf() * sim_jitter_ms
	var due := Time.get_ticks_usec() + int(delay * 1000.0)
	if reliable:
		# Reliable packets are ordered; jitter must never reorder them.
		due = maxi(due, _last_reliable_usec + 1)
		_last_reliable_usec = due
	_delayed.append([due, peer, data, reliable])


## Take whoever has been silent for too long for lost. This is not left to ENet,
## which only looks when it is about to send something again: twice as long after
## every try, so that five seconds become ten or more.
func _give_up() -> void:
	for id: int in _heard.keys():
		var silent := silence(id)
		if silent < NetConfig.GIVE_UP_SECONDS:
			continue
		if _is_server:
			peer_disconnected.emit(id)
			drop(id)
		else:
			close()
			disconnected.emit(silent)


func _set_up(link: ENetPacketPeer) -> void:
	_never_throttle(link)
	if link:
		# ENet must never be the one to give up. After a gap of 12 seconds its next
		# try may be another 12 away, and with a limit in between it would hang up
		# on somebody who is long back.
		var never := int(NetConfig.GIVE_UP_SECONDS * 4000.0)
		link.set_timeout(32, never, never)


## ENet throws away a share of unreliable packets whenever its round trip
## measurements look unsteady, up to all of them. Round trips are only measured
## when we poll, so on a fast link they always look unsteady, and the share it
## drops comes in runs long enough to beat the repeated inputs. Inputs and
## snapshots are small and already rate limited, so never let it drop any.
func _never_throttle(link: ENetPacketPeer) -> void:
	if link:
		link.throttle_configure(5000, ENetPacketPeer.PACKET_THROTTLE_SCALE, 0)


## Push queued packets onto the wire now instead of at the next poll.
func flush() -> void:
	if _peer and _peer.host:
		_peer.host.flush()


func _put(peer: int, data: PackedByteArray, reliable: bool) -> void:
	if _peer == null:
		return
	if not _is_server and _peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	if _is_server:
		if not _heard.has(peer):
			return # left while this packet was waiting in the lag simulator
		var link := _peer.get_peer(peer)
		if link == null or link.get_state() != ENetPacketPeer.STATE_CONNECTED:
			return # on its way out
	_peer.set_target_peer(peer)
	# Channel 0 lets ENet pick its built-in reliable or unreliable channel, so a
	# stalled reliable packet never holds up snapshots or inputs.
	_peer.transfer_channel = 0
	_peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE if reliable else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE
	if _peer.put_packet(data) == OK:
		bytes_out += data.size()
		packets_out += 1
