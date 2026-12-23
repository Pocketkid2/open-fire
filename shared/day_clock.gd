class_name DayClock
extends RefCounted
## What time it is on the map. Both sides work it out from the tick, so there is
## nothing to send while it runs.

## Names for --time and the menu, and the hour each stands for.
const NAMED := {"dawn": 6.5, "morning": 8.5, "noon": 12.0, "evening": 17.25, "night": 22.5}

## How long a day takes when quick play has them pass.
const QUICK_PLAY_MINUTES := 20

## The hour at tick `since`. Under 0 is the one the map was made for.
var start := -1.0
## How long a whole day takes. 0 stands still.
var minutes := 0.0
var since := 0


## "night", "21.5" or "21:30". Anything else is the map's own time.
static func parse(text: String) -> float:
	var t := text.strip_edges().to_lower()
	if NAMED.has(t):
		return NAMED[t]
	var parts := t.split(":")
	if parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int():
		return fposmod(int(parts[0]) + clampi(int(parts[1]), 0, 59) / 60.0, 24.0)
	return fposmod(t.to_float(), 24.0) if t.is_valid_float() and t.to_float() >= 0.0 else -1.0


## 0 to 24, on a map whose own time is `own`.
func hour(tick: float, own: float) -> float:
	var at := own if start < 0.0 else start
	if minutes > 0.0:
		at += (tick - since) / (minutes * 60.0 * NetConfig.TICK_RATE) * 24.0
	return fposmod(at, 24.0)


## Another map. A clock that goes by the map's own time starts over with it.
func on_new_map(tick: int) -> void:
	if start < 0.0:
		since = tick


func write(w: StreamPeerBuffer) -> void:
	w.put_float(start)
	w.put_float(minutes)
	w.put_u32(since)


func read(r: StreamPeerBuffer) -> void:
	start = r.get_float()
	minutes = r.get_float()
	since = r.get_u32()
