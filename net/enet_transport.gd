class_name NetEnetTransport
extends NetTransport
## The native transport: Godot's built-in ENet (ENetConnection), one peer, one channel, every packet unsequenced
## (unreliable, unordered: what NetTransport promises and no more). listen() waits for the other peer; dial() connects to
## it. receive() also services the connection, so the host calls it once a frame.
## The listener has SLOTS peer slots but keeps one peer, the first to connect, and turns any later one away. A caller
## that hears nothing calls again from a new port every few seconds (NetLan.REDIAL_MS), and every call it dropped that
## reached the listener holds a slot, half open, until ENet gives up on it, about 30 s later: the caller's PC never says it
## left. With one slot, a host whose first frame after listen() ran long gave that slot to a dropped call and turned the
## live one away (CI's late-host failures on 9d6911e7, 2026-11-23).
## For tests, impair() puts a NetLoopback.Link in front of the socket on the sending side: each outgoing packet waits
## its one-way delay (with jitter) on the host's clock, or is dropped, before ENet sends it.

var conn: ENetConnection = null
var peer: ENetPacketPeer = null
var listening: bool = false
var lag: NetLoopback.Link = null   # the injected impairment, or null
var failed: String = ""
var disconnected: bool = false
var allowPrefix: String = ""   # a listener's: only a peer whose address starts with this may connect ("" is anyone). Legal RL-230's home network filter, on top of the firewall rule's

const SLOTS: int = 8   # a listener's peer slots: room for the dropped calls of a host whose first frames ran about 18 s late (one call every 3 s), plus the live one
static var listenSlots: int = SLOTS   # tests only: enet_check's --one-slot control sets 1, the old listener


## Start calling again from scratch: a call that went out before the other PC was listening gets no answer, and ENet gives up on it. The caller's only, before anything has been heard.
## ENet drops a peer whose reliable traffic goes unacknowledged: by default after about 5 s of a PC not servicing its link (set_timeout 32, 5000,
## 30000). A big planet's build ends in one long frame on a slow PC, so the joiner's link was dropped before the match, silently (Orb's LAN
## test of d0e047ef; World: a big planet's match start is one blocking call of 12 s on the main PC and several times that on the old one).
## These are the peers' limits now: three minutes at least, five at most. A friend who leaves mid-match is still caught in
## NetLan.DROP_MS by its own silence rule, so nothing a match does waits on these. oldTimeouts: tests only (enet_check's stall control).
const PEER_TIMEOUT: Array = [32, 180000, 300000]
const ENET_DEFAULT_TIMEOUT: Array = [32, 5000, 30000]
static var oldTimeouts: bool = false


static func _limits(p: ENetPacketPeer) -> void:
	if p == null:
		return
	var t: Array = ENET_DEFAULT_TIMEOUT if oldTimeouts else PEER_TIMEOUT
	p.set_timeout(int(t[0]), int(t[1]), int(t[2]))


func redial(addr: String, port: int) -> void:
	if conn != null:
		conn.destroy()
	peer = null
	disconnected = false
	conn = ENetConnection.new()
	if conn.create_host(1, 1) != OK:
		failed = "create_host failed"
		return
	peer = conn.connect_to_host(addr, port, 1)
	_limits(peer)
	if peer == null:
		failed = "connect failed"


## Bind addr:port and wait for one peer.
static func listen(addr: String, port: int) -> NetEnetTransport:
	var t := NetEnetTransport.new()
	t.conn = ENetConnection.new()
	t.listening = true
	var e: int = t.conn.create_host_bound(addr, port, listenSlots, 1)
	if e != OK:
		t.failed = "listen on port %d failed (error %d)" % [port, e]   # never the address: it can reach a peer's out file or a log (Legal RL-338)
	return t


## Connect to a peer listening on addr:port.
static func dial(addr: String, port: int) -> NetEnetTransport:
	var t := NetEnetTransport.new()
	t.conn = ENetConnection.new()
	var e: int = t.conn.create_host(1, 1)
	if e != OK:
		t.failed = "create_host failed (error %d)" % e
		return t
	t.peer = t.conn.connect_to_host(addr, port, 1)
	_limits(t.peer)
	if t.peer == null:
		t.failed = "connect to port %d failed" % port
	return t


static func allowed(addr: String, prefix: String) -> bool:
	return prefix == "" or addr.begins_with(prefix)


## Delay and drop outgoing packets like a loopback link: oneWay and jitter in ms, loss a share, seeded.
func impair(oneWay: float, jitter: float, loss: float, seed: int) -> void:
	lag = NetLoopback.Link.new(oneWay, jitter, loss, seed)


## True once the connection is up.
func connected() -> bool:
	return peer != null and peer.get_state() == ENetPacketPeer.STATE_CONNECTED


func send(now: float, pk: Dictionary) -> void:
	if lag != null:
		lag.send(now, pk)
		_flush(now)
	else:
		_put(pk)


func _flush(now: float) -> void:
	if lag != null:
		for pk in lag.receive(now):
			_put(pk)


func _put(pk: Dictionary) -> void:
	if not connected():
		return
	var b := NetTransport.encode(pk)
	if peer.send(0, b, ENetPacketPeer.FLAG_UNSEQUENCED) == OK:
		pktOut += 1
		bytesOut += b.size()
		conn.flush()   # ENet otherwise sends on the next service, a frame later


func receive(now: float) -> Array:
	_flush(now)
	var got: Array = []
	if conn == null or failed != "":
		return got
	while true:
		var ev: Array = conn.service(0)
		var kind: int = ev[0]
		if kind == ENetConnection.EVENT_NONE:
			break
		if kind == ENetConnection.EVENT_ERROR:
			failed = "ENet service error"
			break
		if kind == ENetConnection.EVENT_CONNECT:
			if listening:
				if peer == null and allowed(ev[1].get_remote_address(), allowPrefix):
					peer = ev[1]
					_limits(peer)
				else:
					ev[1].peer_disconnect_now()   # off the home network, or a second peer (one slot turned that away before it connected)
		elif kind == ENetConnection.EVENT_DISCONNECT:
			if ev[1] == peer:
				disconnected = true
		elif kind == ENetConnection.EVENT_RECEIVE:
			var from: ENetPacketPeer = ev[1]
			while from.get_available_packet_count() > 0:
				var b: PackedByteArray = from.get_packet()
				if from != peer:
					continue
				bytesIn += b.size()
				var pk: Variant = NetTransport.decode(b)
				if pk != null:
					pktIn += 1
					got.append(pk)
	return got


func isOpen() -> bool:
	return failed == "" and not disconnected


func close() -> void:
	if conn == null:
		return
	if connected():
		peer.peer_disconnect_now()
	conn.flush()
	conn.destroy()
	conn = null
	peer = null
