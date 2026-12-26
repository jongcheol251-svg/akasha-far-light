class_name Router
extends RefCounted
## 공유기에게 문 하나를 열어 달라고 부탁한다(UPnP). 되면 친구가 바로 들어올 수 있고, 안 되면 아무 일도 없다.
## 답을 기다리는 동안 게임이 멈추지 않게 따로 돌리고, 방을 닫을 때 연 문을 닫는다

const LEASE := 21600
const NAME := "AKASHA"

## 시험용: 공유기를 찾는 대신 이것이 돌려주는 UPNP를 쓴다
static var finder: Callable = Callable()
static var on: bool = true

## 바깥에서 보이는 [주소, 포트]. 안 되었으면 비어 있다
var spot: Array = []
var _thread: Thread = null
var _upnp: UPNP = null
var _port: int = 0


func ask(port: int) -> void:
	# 화면이 없는 시험에서는 진짜 공유기를 건드리지 않는다
	if not on or (not Look.can_draw() and not finder.is_valid()):
		return
	_port = port
	# 쓸 것의 종류를 미리 불러 둔다. 따로 도는 쪽에서 처음 부르면 엔진이 싫어한다
	UPNPDevice.new()
	_upnp = UPNP.new()
	_thread = Thread.new()
	_thread.start(_open.bind(port))


func done() -> bool:
	return _thread == null or not _thread.is_alive()


## 끝났으면 결과를 받는다
func take() -> Array:
	if _thread != null and not _thread.is_alive():
		spot = _thread.wait_to_finish()
		_thread = null
	return spot


## 따로 도는 쪽에서 부른다
func _open(port: int) -> Array:
	_upnp = finder.call() if finder.is_valid() else _upnp
	if _upnp == null or (not finder.is_valid() and _upnp.discover(2000, 2, "InternetGatewayDevice") != UPNP.UPNP_RESULT_SUCCESS):
		return []
	var gate := _upnp.get_gateway()
	if gate == null or not gate.is_valid_gateway():
		return []
	# 같은 번호가 이미 쓰이고 있으면 다른 번호로, 기한을 못 정하는 공유기면 기한 없이
	for outside: int in [port, port % 20000 + 30000, port % 15000 + 45000]:
		for lease: int in [LEASE, 0]:
			if gate.add_port_mapping(outside, port, NAME, "UDP", lease) == UPNP.UPNP_RESULT_SUCCESS:
				_port = outside
				var ip := gate.query_external_address()
				return [ip, outside] if ip != "" else []
	return []


## 연 문을 닫는다. 아직 여는 중이면 다 열린 뒤에 닫는다
func close() -> void:
	var before := _thread
	if before == null and spot.is_empty():
		return
	_thread = Thread.new()
	_thread.start(func() -> Array:
		if before != null:
			spot = before.wait_to_finish()
		if not spot.is_empty():
			_upnp.get_gateway().delete_port_mapping(spot[1], "UDP")
		return [])


func finish() -> void:
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null
