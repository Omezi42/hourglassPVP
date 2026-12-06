class_name RankedWaitFunnel
extends RefCounted
## ランクマッチの最初の待機を、始めてから対局が決まるかやめるまで数える
## (GameDesign.md 22章 / Architecture.md 10.9節)。2回目以降の待機は追わない。

var _host: Node
var _active := false
## 待機が終わった後に残ったタイマーを無効にするための番号。
var _serial := 0
var _switched_to_cpu := false
var _began_msec := 0


func _init(host: Node) -> void:
	_host = host


func begin() -> void:
	if _active or FunnelService.has_reached(FunnelService.RANKED_WAIT):
		return
	_active = true
	_switched_to_cpu = false
	_began_msec = Time.get_ticks_msec()
	FunnelService.reach(FunnelService.RANKED_WAIT)
	_count_seconds(_serial)


## 切り替えは覚えておくだけで、数えるのは待機が終わったとき(下の `end()`)。
func switched_to_cpu() -> void:
	_switched_to_cpu = _active


## 当たった / CPUへ / やめた のうち、終わり方に合う1つだけを数える。人と当たったら当たった、
## CPU戦へ切り替えたあとに当たらないまま終えたらCPUへ。`step` が空で切り替えてもいなければ何も数えない(通信の失敗など)。
func end(step: String = "") -> void:
	if not _active:
		return
	_active = false
	_serial += 1
	var final := step
	if _switched_to_cpu and step != FunnelService.RANKED_MATCHED:
		final = FunnelService.RANKED_CPU
	if final.is_empty():
		return
	FunnelService.reach(final)
	if final == FunnelService.RANKED_MATCHED:
		var waited := float(Time.get_ticks_msec() - _began_msec) / 1000.0
		FunnelService.reach(FunnelService.ranked_matched_band(waited))


func _count_seconds(serial: int) -> void:
	var elapsed := 0
	for seconds: int in FunnelService.RANKED_WAIT_SECONDS:
		await _host.get_tree().create_timer(seconds - elapsed).timeout
		elapsed = seconds
		if serial != _serial:
			return
		FunnelService.reach(FunnelService.ranked_wait_after(seconds))
