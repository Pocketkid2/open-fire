#!/usr/bin/env python3
"""Cuts the game's recorded sounds out of freely licensed sound libraries.

The files this writes are already in assets/audio/sfx/, so you only need this
to change how they are cut or mixed. It needs Python 3 and ffmpeg, and the
source libraries unpacked somewhere (see CREDITS.md for where they come from):

    python3 tools/make_sfx.py \
        --firearms "/path/to/Prepared SFX Library" \
        --handgun-reload /path/to/reload.wav \
        --shotgun-rack /path/to/Rack.mp3 \
        --rifle-bolt /path/to/30-06_bolt.wav \
        --footsteps /path/to/Fantozzi-footsteps/flac \
        --pieces /path/to/sfx_breaking_and_falling \
        --film-crashes /path/to/Red_Library_Crashes \
        --film-explosions /path/to/Red_Library_Explosions

Any source left out is skipped, and the game synthesizes whatever has no file.
The output is plain 16-bit mono .wav: these are short, and uncompressed sound
costs nothing to play and starts on the exact sample.

Gunshots. Each source file holds a few single shots a couple of seconds apart,
recorded close to the gun, and a second file holds the same gun from further
away. A take is one close shot with the further recording mixed in quietly
under it for the ring of the place, cut to length, faded out and brought up
to a common loudness. The "_sup" takes are the close shot alone with its top
and bottom filtered away, standing in for a suppressor.

Blasts and windows are built up in layers the way film sound is: an old
recording of the real thing for the body, something sharp and close laid over
the start, and pieces coming down afterwards.
"""

import argparse
import array
import math
import os
import re
import subprocess
import sys
import tempfile
import wave

RATE = 44100

# set name -> (close recording, further recording, seconds to keep)
SHOTS = {
    "carbine": ("AR-15/D_32P.wav", "AR-15/D_24P.wav", 0.9),
    "battle": ("SKS/U_14P.wav", "SKS/U_19P.wav", 1.0),
    "lmg": ("AK-47/C_28P.wav", "AK-47/C_31P.wav", 1.0),
    "smg": ("Carl Gustav M45/G_31P.wav", "Carl Gustav M45/G_20P.wav", 0.8),
    "dmr": ("Tikka/W_29P.wav", "Tikka/W_24P.wav", 1.4),
    "bolt": ("Mosin Nagant/M_21P.wav", "Mosin Nagant/M_26P.wav", 1.6),
    "shotgun": ("Nova/O_21P.wav", "Nova/O_17P.wav", 1.4),
    "pistol": ("Walther PPQ/X_39P.wav", "Walther PPQ/X_31P.wav", 0.8),
    "mpistol": ("PPSh/P_30P.wav", "PPSh/P_16P.wav", 0.7),
    "revolver": ("Smith & Wesson 642/V_27P.wav", "Smith & Wesson 642/V_22P.wav", 1.1),
}
MAX_TAKES = 4
TAIL_LEVEL = 0.3  # the further recording, against a close shot of 1.0
TAIL_DUCK = 0.09  # seconds over which it comes in, so its own bang does not double the close one
# A close microphone hears a gunshot as a spike a few milliseconds long with
# little after it, which is far quieter to the ear than its peak suggests.
# The spike is rounded off (see to_loudness) to bring the body of the shot up.
SHOT_LUFS = -18.0
SHOT_MAX_DRIVE = 4.0
# A little weight and air added to the close recording before that.
SHOT_EQ = "highpass=f=40,bass=g=3:f=120,treble=g=3:f=5000"
SUP_SECONDS = 0.42
SUP_LUFS = -22.0

# sound name -> (source option, start, end, playback rate)
HANDLING = {
    "mag_out": ("handgun_reload", 0.05, 0.34, 1.0),
    "mag_in": ("handgun_reload", 0.52, 0.95, 1.0),
    "rack": ("handgun_reload", 0.98, 1.45, 1.0),
    # No free recording of a rifle's charging handle turned up. A pistol slide
    # played slower is the same kind of part, only heavier.
    "bolt": ("handgun_reload", 0.98, 1.45, 0.8),
    "pump": ("shotgun_rack", 0.54, 1.13, 1.0),
    "bolt_action": ("rifle_bolt", 3.93, 5.04, 1.0),
}


def decode(path, start=0.0, seconds=None, filters="", rate=RATE):
    """One channel of `path` as floats."""
    cmd = ["ffmpeg", "-v", "error", "-ss", "%.4f" % max(start, 0.0)]
    if seconds is not None:
        cmd += ["-t", "%.4f" % seconds]
    cmd += ["-i", path, "-ac", "1", "-ar", str(rate)]
    if filters:
        cmd += ["-af", filters]
    cmd += ["-f", "f32le", "-"]
    raw = subprocess.run(cmd, capture_output=True, check=True).stdout
    out = array.array("f")
    out.frombytes(raw[: len(raw) // 4 * 4])
    return out


def peak(a):
    return max((abs(x) for x in a), default=0.0) or 1e-9


def onsets(path, gap=0.6):
    """Where each loud event in `path` starts, in seconds."""
    rate = 8000
    a = decode(path, rate=rate)
    win = rate // 400  # 2.5 ms
    env = [peak(a[i : i + win]) for i in range(0, len(a) - win, win)]
    top = max(env)
    out = []
    i = 0
    while i < len(env):
        if env[i] >= top * 0.125:
            start = i
            while start > 0 and env[start - 1] > top * 0.01 and i - start < 8:
                start -= 1
            out.append(start * win / rate)
            i += int(gap * rate / win)
        else:
            i += 1
    return out


def fade(a, seconds_in, seconds_out):
    n_in = int(seconds_in * RATE)
    n_out = min(int(seconds_out * RATE), len(a))
    for i in range(min(n_in, len(a))):
        a[i] *= i / n_in
    for i in range(n_out):
        # Falls away fast and then lingers, the way a ring dies.
        t = i / n_out
        a[len(a) - n_out + i] *= (1.0 - t) ** 2
    return a


def lufs(a):
    """Loudness as ffmpeg's EBU R128 meter hears it."""
    with tempfile.TemporaryDirectory() as tmp:
        path = os.path.join(tmp, "m.wav")
        write_wav(path, a)
        # The meter needs a few hundred milliseconds either side to settle.
        log = subprocess.run(
            ["ffmpeg", "-hide_banner", "-nostats", "-i", path, "-af", "apad=pad_dur=0.5,ebur128", "-f", "null", "-"],
            capture_output=True,
            check=True,
        ).stderr.decode("utf-8", "replace")
    found = re.findall(r"I:\s+(-?[0-9.]+) LUFS", log)
    return float(found[-1]) if found else -70.0


def write_wav(path, a):
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        ints = array.array("h", (int(max(-1.0, min(1.0, x)) * 32767) for x in a))
        if sys.byteorder == "big":
            ints.byteswap()
        w.writeframes(ints.tobytes())


def to_loudness(a, target, max_drive):
    """Brings `a` to `target` LUFS, rounding the peaks off instead of clipping them."""
    top = peak(a)
    a = array.array("f", (x / top for x in a))
    drive = 10 ** ((target - lufs(a)) / 20.0)
    if drive <= 0.92:
        return array.array("f", (x * drive for x in a)), drive
    drive = min(drive, max_drive)
    # tanh is a straight line for quiet samples and flattens towards 1 for loud ones.
    return array.array("f", (math.tanh(x * drive) * 0.92 for x in a)), drive


def build_shots(lib, out_dir):
    for name, (close_file, far_file, seconds) in SHOTS.items():
        close_path = os.path.join(lib, close_file)
        far_path = os.path.join(lib, far_file)
        if not os.path.exists(close_path):
            print("skip shot_%s: %s is missing" % (name, close_file))
            continue
        starts = onsets(close_path)[:MAX_TAKES]
        far_starts = onsets(far_path) if os.path.exists(far_path) else []
        for i, start in enumerate(starts):
            lead = 0.004
            shot = decode(close_path, start - lead, seconds, SHOT_EQ)
            top = peak(shot)
            shot = array.array("f", (x / top for x in shot))
            if far_starts:
                far = decode(far_path, far_starts[i % len(far_starts)] - lead, seconds, "highpass=f=80")
                far_top = peak(far)
                duck = int(TAIL_DUCK * RATE)
                for j in range(min(len(shot), len(far))):
                    rise = min(j / duck, 1.0)
                    shot[j] += far[j] / far_top * TAIL_LEVEL * rise * rise
            fade(shot, 0.002, seconds * 0.6)
            shot, drive = to_loudness(shot, SHOT_LUFS, SHOT_MAX_DRIVE)
            write_wav(os.path.join(out_dir, "shot_%s_%d.wav" % (name, i + 1)), shot)

            quiet = decode(close_path, start - lead, SUP_SECONDS, "highpass=f=220,lowpass=f=2000,lowpass=f=2600")
            fade(quiet, 0.002, SUP_SECONDS * 0.7)
            quiet, _ = to_loudness(quiet, SUP_LUFS, 1.0)
            write_wav(os.path.join(out_dir, "shot_%s_sup_%d.wav" % (name, i + 1)), quiet)
            print("shot_%s_%d  from %s at %.2f s, drive %.2f, %.1f LUFS" % (name, i + 1, close_file, start, drive, lufs(shot)))


def build_handling(sources, out_dir):
    for name, (source, start, end, rate) in HANDLING.items():
        path = sources.get(source)
        if not path:
            print("skip %s: no --%s given" % (name, source.replace("_", "-")))
            continue
        filters = "highpass=f=60"
        if rate != 1.0:
            # Slower and lower together, like a heavier part.
            filters += ",asetrate=%d,aresample=%d" % (int(RATE * rate), RATE)
        a = decode(path, start, end - start, "aresample=%d,%s" % (RATE, filters))
        # Start just before the first thing that happens.
        top = peak(a)
        first = next((i for i, x in enumerate(a) if abs(x) > top * 0.03), 0)
        a = a[max(first - int(0.004 * RATE), 0) :]
        fade(a, 0.003, 0.06)
        top = peak(a)
        a = array.array("f", (x / top * 0.9 for x in a))
        write_wav(os.path.join(out_dir, name + ".wav"), a)
        print("%s  %.2f s from %s" % (name, len(a) / RATE, os.path.basename(path)))


def build_steps(folder, out_dir):
    """Single footsteps on a hard floor: step_1.wav and up, one per source file."""
    names = sorted(f for f in os.listdir(folder) if "Stone" in f and f.lower().endswith((".flac", ".wav", ".ogg")))
    for i, f in enumerate(names):
        a = decode(os.path.join(folder, f), 0.0, None, "aresample=%d,highpass=f=50" % RATE)
        top = peak(a)
        first = next((k for k, x in enumerate(a) if abs(x) > top * 0.03), 0)
        a = a[max(first - int(0.003 * RATE), 0) :]
        fade(a, 0.002, 0.05)
        top = peak(a)
        a = array.array("f", (x / top * 0.8 for x in a))
        write_wav(os.path.join(out_dir, "step_%d.wav" % (i + 1)), a)
        print("step_%d  %.2f s from %s" % (i + 1, len(a) / RATE, f))


# Windows. Each is a real window being smashed (an old film-library recording,
# which has the weight of the pane but nothing above 9 kHz), a crisp close break
# laid over the start of it for the edge, and pieces landing afterwards.
# (film file, where it starts, close break, pieces, more pieces)
WINDOWS = [
    ("R28-13", 8.55, 1, 2, 4),
    ("R28-13", 12.63, 2, 4, 1),
    ("R28-11", 0.68, 5, 3, 2),
    ("R28-11", 4.50, 6, 1, 3),
    ("R28-12", 7.68, 3, 2, 1),
]
WINDOW_SECONDS = 1.9
WINDOW_LUFS = -16.0

# Grenades. Each is a real explosion from the same library for the body, a rifle
# shot slowed down for the crack at the front, a falling low note for the push of
# air (the recordings hold little below 80 Hz) and stones coming back down.
# (film file, where it starts, crack, stones, more stones)
BLASTS = [
    ("R09-47", 0.50, "Mosin Nagant/M_21P.wav", 1, 4),
    ("R30-06", 9.78, "Nova/O_21P.wav", 2, 5),
    ("R30-07", 12.58, "Mosin Nagant/M_21P.wav", 3, 7),
    ("R30-06", 24.72, "Nova/O_21P.wav", 6, 8),
]
BLAST_SECONDS = 2.9
BLAST_LUFS = -10.5
# From far off only the boom gets through, later and longer than the bang.
FAR_BLASTS = [("R09-47", 0.50), ("R30-06", 9.78), ("R09-50", 1.43)]
FAR_BLAST_SECONDS = 3.6
FAR_BLAST_LUFS = -17.0

# A grenade's body on the floor: (metal hit, gain of a stone knock under it)
BOUNCES = [(2, 0.4), (4, 0.4), (5, 0.3), (6, 0.5)]


# The sound of getting somebody. A real piece of metal being struck for the
# edge, a short low knock for the weight, and two notes ringing a fifth apart,
# the second a moment after the first. "kill_head" is the same with more shine.
# (metal hits, first note in Hz, seconds to the second note, brightness)
KILLS = {
    "kill": ((4, 6), 932.0, 0.062, 1.0),
    "kill_head": ((1, 4), 1109.0, 0.055, 1.7),
}
KILL_SECONDS = 0.62
KILL_LUFS = -15.0
# How a struck bar of steel rings: (times the note, loudness, seconds to die to
# a third). The first two pairs are a hair apart, so the ring shimmers.
KILL_RING = [
    (1.0, 0.80, 0.150),
    (1.004, 0.18, 0.190),
    (2.0, 0.34, 0.110),
    (2.756, 0.38, 0.080),
    (2.764, 0.10, 0.095),
    (4.07, 0.14, 0.045),
    (5.404, 0.12, 0.030),
]


def film(folder, number, start, seconds, filters):
    """A recording from the film library, by its number, from its first hard edge."""
    names = [n for n in sorted(os.listdir(folder)) if n.startswith(number)]
    if not names:
        sys.exit("%s has no recording %s" % (folder, number))
    a = decode(os.path.join(folder, names[0]), max(start - 0.06, 0.0), seconds + 0.12, filters)
    top = peak(a[: int(0.2 * RATE)])
    first = next((k for k, x in enumerate(a) if abs(x) > top * 0.12), 0)
    return level(a[max(first - int(0.002 * RATE), 0) :][: int(seconds * RATE)])


def level(a, at=1.0):
    """`a` with its peak at `at`."""
    top = peak(a)
    return array.array("f", (x / top * at for x in a))


def close_up(path, filters):
    """A whole close recording from its first sound."""
    a = decode(path, 0.0, None, filters)
    top = peak(a)
    first = next((k for k, x in enumerate(a) if abs(x) > top * 0.05), 0)
    return level(a[max(first - int(0.002 * RATE), 0) :])


def lay(under, over, at, gain):
    """Adds `over` to `under`, starting `at` seconds in, as far as there is room."""
    start = int(at * RATE)
    for j in range(min(len(over), len(under) - start)):
        under[start + j] += over[j] * gain


def build_windows(films, pack, out_dir):
    """Windows breaking: glass_1.wav and up."""

    def piece(kind, n, cut):
        return close_up(os.path.join(pack, "bfh1_glass_%s_%02d.ogg" % (kind, n)), "aresample=%d,highpass=f=%d" % (RATE, cut))

    for i, (number, start, crisp, fall, fall2) in enumerate(WINDOWS):
        body = film(films, number, start, WINDOW_SECONDS, "aresample=%d,highpass=f=110,treble=g=5:f=5000" % RATE)
        a = array.array("f", [0.0] * int(WINDOW_SECONDS * RATE))
        for j, x in enumerate(body):
            t = j / RATE
            a[j] = x * (0.45 * math.exp(-t / 0.12) + 0.55 * math.exp(-t / 0.55))
        lay(a, piece("breaking", crisp, 150), 0.0, 0.8)
        lay(a, piece("falling", fall, 700), 0.30, 0.45)
        lay(a, piece("falling", fall2, 900), 0.72, 0.3)
        fade(a, 0.001, 0.6)
        a, drive = to_loudness(a, WINDOW_LUFS, 3.0)
        write_wav(os.path.join(out_dir, "glass_%d.wav" % (i + 1)), a)
        print("glass_%d  %.2f s, drive %.2f, %.1f LUFS, peak %.2f" % (i + 1, len(a) / RATE, drive, lufs(a), peak(a)))


def build_blasts(films, lib, pack, out_dir):
    """Grenades going off: explosion_1.wav and up, explosion_far_1.wav and
    up from a distance, and bounce_1.wav and up for the grenade landing."""

    def stones(n):
        return close_up(os.path.join(pack, "bfh1_rock_falling_%02d.ogg" % n), "aresample=%d,highpass=f=350" % RATE)

    n = int(BLAST_SECONDS * RATE)
    for i, (number, start, crack_file, fall, fall2) in enumerate(BLASTS):
        body = film(films, number, start, BLAST_SECONDS, "aresample=%d,highpass=f=35,bass=g=4:f=110,treble=g=5:f=3500" % RATE)
        a = array.array("f", [0.0] * n)
        phase = 0.0
        for j in range(n):
            t = j / RATE
            # Most of it is over in a third of a second; the rest rolls away.
            x = body[j] if j < len(body) else 0.0
            a[j] = x * (0.85 * math.exp(-t / 0.17) + 0.42 * math.exp(-t / 0.95))
            phase += 2.0 * math.pi * (36.0 + 62.0 * math.exp(-t / 0.06)) / RATE
            a[j] += math.sin(phase) * min(t / 0.004, 1.0) * math.exp(-t / 0.2) * 0.45
        path = os.path.join(lib, crack_file)
        at = onsets(path)
        slow = int(RATE * 0.72)
        crack = decode(path, at[i % len(at)] - 0.003, 0.4, "aresample=%d,asetrate=%d,aresample=%d,highpass=f=60,treble=g=7:f=3000" % (RATE, slow, RATE))
        fade(crack, 0.0005, 0.3)
        lay(a, level(crack), 0.0, 0.95)
        # The very edge of it, at full speed: this is what makes it sound close.
        edge = decode(path, at[(i + 1) % len(at)] - 0.003, 0.09, "aresample=%d,highpass=f=1200,treble=g=6:f=5000" % RATE)
        fade(edge, 0.0005, 0.07)
        lay(a, level(edge), 0.0, 0.85)
        lay(a, stones(fall), 0.34, 0.24)
        lay(a, stones(fall2), 0.8, 0.17)
        fade(a, 0.0005, 1.1)
        a, drive = to_loudness(a, BLAST_LUFS, 4.5)
        write_wav(os.path.join(out_dir, "explosion_%d.wav" % (i + 1)), a)
        print("explosion_%d  drive %.2f, %.1f LUFS, peak %.2f" % (i + 1, drive, lufs(a), peak(a)))

    for i, (hit, knock) in enumerate(BOUNCES):
        a = close_up(os.path.join(pack, "bfh1_metal_hit_%02d.ogg" % hit), "aresample=%d,highpass=f=180,lowpass=f=9000" % RATE)
        a = a[: int(0.32 * RATE)]
        lay(a, close_up(os.path.join(pack, "bfh1_rock_hit_01.ogg"), "aresample=%d,highpass=f=120" % RATE), 0.0, knock)
        fade(a, 0.0005, 0.2)
        write_wav(os.path.join(out_dir, "bounce_%d.wav" % (i + 1)), level(a, 0.85))
        print("bounce_%d  %.2f s" % (i + 1, len(a) / RATE))

    n = int(FAR_BLAST_SECONDS * RATE)
    for i, (number, start) in enumerate(FAR_BLASTS):
        body = film(films, number, start, FAR_BLAST_SECONDS, "aresample=%d,highpass=f=35,bass=g=6:f=90,lowpass=f=900,lowpass=f=1400" % RATE)
        a = array.array("f", [0.0] * n)
        for j, x in enumerate(body):
            t = j / RATE
            a[j] = x * min(t / 0.012, 1.0) * (0.55 * math.exp(-t / 0.3) + 0.5 * math.exp(-t / 1.1))
        fade(a, 0.001, 1.5)
        a, drive = to_loudness(a, FAR_BLAST_LUFS, 3.0)
        write_wav(os.path.join(out_dir, "explosion_far_%d.wav" % (i + 1)), a)
        print("explosion_far_%d  drive %.2f, %.1f LUFS, peak %.2f" % (i + 1, drive, lufs(a), peak(a)))


def build_kills(pack, out_dir):
    """What plays when you get somebody: kill.wav and kill_head.wav."""
    n = int(KILL_SECONDS * RATE)
    for name, (hits, note, gap, shine) in KILLS.items():
        a = array.array("f", [0.0] * n)
        for hit, gain in zip(hits, (0.85, 0.45)):
            metal = close_up(os.path.join(pack, "bfh1_metal_hit_%02d.ogg" % hit), "aresample=%d,highpass=f=300" % RATE)
            for j in range(min(len(metal), n)):
                a[j] += metal[j] * gain * math.exp(-j / RATE / 0.035)
        phase = 0.0
        for j in range(n):
            t = j / RATE
            phase += 2.0 * math.pi * (58.0 + 130.0 * math.exp(-t / 0.022)) / RATE
            a[j] += math.sin(phase) * min(t / 0.002, 1.0) * math.exp(-t / 0.06) * 0.95
        for at, base, loud in ((0.004, note, 0.55), (0.004 + gap, note * 1.5, 0.8)):
            for times, gain, dies in KILL_RING:
                f = base * times
                up = gain * loud * (shine if times > 2.5 else 1.0)
                for j in range(int(at * RATE), n):
                    t = j / RATE - at
                    a[j] += math.sin(2.0 * math.pi * f * t) * min(t / 0.0015, 1.0) * math.exp(-t / dies) * up * 0.5
        # A few faint reflections, so it does not sound glued to the inside of the ear.
        dry = array.array("f", a)
        for back, gain in ((0.019, 0.13), (0.031, 0.10), (0.047, 0.08), (0.071, 0.06), (0.103, 0.04)):
            lay(a, dry, back, gain)
        fade(a, 0.0005, 0.25)
        a, drive = to_loudness(a, KILL_LUFS, 2.5)
        write_wav(os.path.join(out_dir, name + ".wav"), a)
        print("%s  %.2f s, drive %.2f, %.1f LUFS, peak %.2f" % (name, len(a) / RATE, drive, lufs(a), peak(a)))


def main():
    here = os.path.dirname(os.path.abspath(__file__))
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--firearms", help='the "Prepared SFX Library" folder of The Free Firearm Sound Library')
    ap.add_argument("--handgun-reload", help="reload.wav from zer0_sol's Handgun Reload Sound Effect")
    ap.add_argument("--shotgun-rack", help="Rack.mp3 from zer0_sol's Shotgun Reload Sound Effects")
    ap.add_argument("--rifle-bolt", help="30-06_bolt.wav from Gary's Handling Guns")
    ap.add_argument("--footsteps", help="the flac folder of Fantozzi's footsteps (the stone ones are used)")
    ap.add_argument("--pieces", help="the folder of rubberduck's 75 CC0 breaking / falling / hit sfx")
    ap.add_argument("--film-crashes", help="a folder with the Red Library Crashes recordings (flac); needs --pieces")
    ap.add_argument("--film-explosions", help="a folder with the Red Library Explosions recordings (flac); needs --pieces and --firearms")
    ap.add_argument("--out", default=os.path.join(here, "..", "assets", "audio", "sfx"))
    args = ap.parse_args()
    os.makedirs(args.out, exist_ok=True)
    if args.firearms:
        build_shots(args.firearms, args.out)
    if args.footsteps:
        build_steps(args.footsteps, args.out)
    if args.pieces:
        build_kills(args.pieces, args.out)
    if args.film_crashes and args.pieces:
        build_windows(args.film_crashes, args.pieces, args.out)
    if args.film_explosions and args.pieces and args.firearms:
        build_blasts(args.film_explosions, args.firearms, args.pieces, args.out)
    build_handling(
        {"handgun_reload": args.handgun_reload, "shotgun_rack": args.shotgun_rack, "rifle_bolt": args.rifle_bolt},
        args.out,
    )


if __name__ == "__main__":
    main()
