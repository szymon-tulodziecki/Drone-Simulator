class_name UdpListener
extends Node

const PORT := 8889

@export var drone: Drone

var _socket := PacketPeerUDP.new()


func _ready() -> void:
	var result := _socket.bind(PORT, "127.0.0.1")
	if result != OK:
		push_error("Cannot listen on UDP port %d: %s" % [PORT, error_string(result)])
		set_process(false)


func _process(_delta: float) -> void:
	while _socket.get_available_packet_count() > 0:
		var command := _socket.get_packet().get_string_from_utf8().strip_edges()
		if command != "command":
			drone.queue_command(command)
		_socket.set_dest_address(_socket.get_packet_ip(), _socket.get_packet_port())
		_socket.put_packet("ok".to_utf8_buffer())
