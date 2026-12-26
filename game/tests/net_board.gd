class_name NetBoard
extends RefCounted
## 시험용 쪽지 서버. ntfy.sh처럼 답하지만 이 컴퓨터 안(127.0.0.1)에서만 듣는다

var server := TCPServer.new()
var people: Array[Dictionary] = []
var letters: Array[String] = []
## 서버가 고장 난 것처럼 답한다
var broken: bool = false


func _init() -> void:
	server.listen(0, "127.0.0.1")
	Mailbox.place = {"host": "127.0.0.1", "port": server.get_local_port(), "tls": false}


func close() -> void:
	server.stop()
	people.clear()
	Mailbox.place = Mailbox.REAL


func tick() -> void:
	while server.is_connection_available():
		people.append({"to": server.take_connection(), "text": "", "room": ""})
	for who in people:
		var to: StreamPeerTCP = who["to"]
		to.poll()
		if to.get_status() != StreamPeerTCP.STATUS_CONNECTED or to.get_available_bytes() <= 0:
			continue
		who["text"] += to.get_utf8_string(to.get_available_bytes())
		var text: String = who["text"]
		if who["room"] != "" or not text.contains("\r\n\r\n"):
			continue
		var path := text.get_slice(" ", 1)
		if broken:
			to.put_data("HTTP/1.1 429 Too Many Requests\r\nContent-Length: 0\r\n\r\n".to_utf8_buffer())
			who["room"] = "-"
		elif text.begins_with("GET"):
			who["room"] = path.trim_suffix("/json")
			to.put_data("HTTP/1.1 200 OK\r\nContent-Type: application/x-ndjson\r\nTransfer-Encoding: chunked\r\n\r\n".to_utf8_buffer())
			_tell(to, {"event": "open"})
		else:
			var body := text.get_slice("\r\n\r\n", 1)
			if body.length() < int(text.to_lower().get_slice("content-length: ", 1).get_slice("\r\n", 0)):
				continue
			who["room"] = "-"
			letters.append(body)
			to.put_data("HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\n{}".to_utf8_buffer())
			for other in people:
				if other["room"] == path:
					_tell(other["to"], {"event": "message", "message": body})


static func _tell(to: StreamPeerTCP, said: Dictionary) -> void:
	var line := JSON.stringify(said) + "\n"
	to.put_data(("%x\r\n%s\r\n" % [line.length(), line]).to_utf8_buffer())
