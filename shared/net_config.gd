class_name NetConfig
extends RefCounted
## Constants shared by client and server. Changing any of these changes the wire
## protocol or the simulation, so bump PROTOCOL_VERSION when you do.

const PROTOCOL_VERSION := 34

## Simulation rate. The engine's physics tick is forced to this at startup.
const TICK_RATE := 60
const TICK_DT := 1.0 / TICK_RATE

## Server sends one world snapshot every this many ticks (2 = 30 Hz).
const SNAPSHOT_INTERVAL := 2

const DEFAULT_PORT := 27565
const MAX_PLAYERS := 32

## Seconds one end waits for a sign from the other before it takes the
## connection for lost.
const GIVE_UP_SECONDS := 15.0

## Each input packet repeats this many recent commands so a lost packet costs nothing.
const INPUT_REDUNDANCY := 3

## How far behind the newest snapshot remote players are drawn, in ticks.
const INTERP_TICKS := 5.0

## Upper bound on lag compensation, in ticks (30 = 500 ms).
const MAX_REWIND_TICKS := 30.0

## A player's command says which tick they were looking at. It may be as old as
## their connection explains, as measured by the server, and INTERP_TICKS, and
## this many ticks more: snapshots go out only every other tick, and commands
## may have to wait their turn.
const REWIND_SLACK := 5.0

## Ticks of position history the server keeps per player for lag compensation.
const HISTORY_SIZE := 64

const TEAM_NAMES: Array[String] = ["Orange", "Blue"]
const TEAM_COLORS: Array[Color] = [Color(0.96, 0.47, 0.16), Color(0.2, 0.52, 0.96)]
