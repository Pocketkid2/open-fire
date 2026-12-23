class_name DayClock
extends RefCounted
## What time it is on the map. Every round starts at an hour drawn at random, and
## a whole day goes by in 20 minutes. Both sides work it out from the tick, so
## there is nothing to send while it runs.

const DAY_MINUTES := 20.0
## How far the sun goes in a tenth of a second, in hours.
const STEP := 24.0 / (DAY_MINUTES * 60.0) / 10.0

## The hour at tick `since`, 0 to 24.
var start := 12.0
var since := 0
## With --no-day-cycle the sun stands still where each map was made to have it.
var running := true


## A round begins at `tick`, at any hour.
func new_round(tick: int, rng: RandomNumberGenerator) -> void:
	since = tick
	start = rng.randf() * 24.0


## 0 to 24, on a map that was made for the hour `own`.
func hour(tick: float, own: float) -> float:
	if not running:
		return own
	return fposmod(start + (tick - since) / (DAY_MINUTES * 60.0 * NetConfig.TICK_RATE) * 24.0, 24.0)


func write(w: StreamPeerBuffer) -> void:
	w.put_u8(int(running))
	w.put_float(start)
	w.put_u32(since)


func read(r: StreamPeerBuffer) -> void:
	running = r.get_u8() != 0
	start = r.get_float()
	since = r.get_u32()
