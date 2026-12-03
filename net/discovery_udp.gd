class_name NetDiscoveryUdp
extends NetDiscovery.Link
## NetDiscovery's link on the home network: one UDP port (NetDiscovery.PORT), a broadcast to ask and a reply to the asker's own port to
## answer. It opens a port, so it runs in the game and in CI (net/tools/discovery_check.gd), never in a check on Orb's PC. Packets are
## decoded with bytes_to_var, which never builds objects, and anything over NetDiscovery.MAX_BYTES is dropped unread. It prints nothing
## of its own: a failed bind sets `failed` (no address in it), and nothing here writes the code or an address anywhere.

var udp := PacketPeerUDP.new()
var failed: String = ""
var broadcastTo: String = "255.255.255.255"   # where "*" goes: the home network's broadcast (the CI check sends to the host's loopback address)
var _portOf: Dictionary = {}                  # an asker's address -> the port its question came from, so the answer reaches it


func _init(port: int = NetDiscovery.PORT, bindAddr: String = "*") -> void:
	udp.set_broadcast_enabled(true)
	if udp.bind(port, bindAddr) != OK:
		failed = "the discovery port"


func send(to: String, pk: Dictionary) -> void:
	if failed != "":
		return
	var dest: String = broadcastTo if to == "*" else to
	udp.set_dest_address(dest, int(_portOf.get(dest, NetDiscovery.PORT)))
	udp.put_packet(var_to_bytes(pk))


func receive() -> Array:
	var out: Array = []
	if failed != "":
		return out
	while udp.get_available_packet_count() > 0:
		var b: PackedByteArray = udp.get_packet()
		var from: String = udp.get_packet_ip()
		var port: int = udp.get_packet_port()
		if b.size() > NetDiscovery.MAX_BYTES:
			continue
		var pk = bytes_to_var(b)
		if pk is Dictionary:
			_portOf[from] = port
			out.append({"from": from, "pk": pk})
	return out


func close() -> void:
	udp.close()
