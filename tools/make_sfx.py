#!/usr/bin/env python3
"""Cuts the game's recorded sounds out of freely licensed sound libraries.

The files this writes are already in assets/audio/sfx/, so you only need this
to change how they are cut or mixed. It needs Python 3 and ffmpeg, and the
source libraries unpacked somewhere (see CREDITS.md for where they come from):

    python3 tools/make_sfx.py \
        --firearms "/path/to/Prepared SFX Library" \
        --handgun-reload /path/to/reload.wav \
        --shotgun-rack /path/to/Rack.mp3 \
        --handling-guns "/path/to/Gary Guns" \
        --foley /path/to/DailySounds_Real_Foley_SFX_CC-BY/WAV \
        --fifty /path/to/DOD_111640193.mp4 \
        --range-films /path/to/folder/with/the/other/DOD_*.mp4 \
        --film-footsteps /path/to/folder/with/the/Red_Library_Footsteps/tapes \
        --pieces /path/to/sfx_breaking_and_falling \
        --film-crashes /path/to/Red_Library_Crashes \
        --film-glass /path/to/SSE_Library_GLASS \
        --film-explosions /path/to/SSE_Library_EXPLOSIONS \
        --film-guns /path/to/SSE_Library_GUNS

Any source left out is skipped, and the game synthesizes whatever has no file.
The output is plain 16-bit mono .wav: these are short, and uncompressed sound
costs nothing to play and starts on the exact sample.

Gunshots. Each source file holds a few single shots a couple of seconds apart,
recorded close to the gun, and a second file holds the same gun from further
away. A take is one close shot, with the lowest part of a recording that has
some lifted under it for the thump, and the further recording mixed in quietly
for the ring of the place. It is cut to length, faded out and brought up to a
common loudness. Nothing is played faster or slower than it was recorded. A few
guns that are not in the library come out of films made on shooting ranges, cut
the same way.

Suppressed shots ("_sup"). A suppressor does not take the sound of a shot away,
it takes the edge off it: the whole shot is still there, as long as before, but
duller and quieter. So each is the finished shot with its top rolled off, and in
place of that top the crack of a real rifle with a suppressor on, out of one of
the films (which --range-films therefore has to hold). --suppressor picks another
way of making them, to compare: "filter" and "deep" only roll off the top, and
"real" is the filmed rifle alone.

Blasts and windows are built up in layers the way film sound is: an old
recording of the real thing for the body, and under and over it whatever the
old tape could not hold, which is the lowest and the highest part.
"""

import argparse
import array
import math
import os
import random
import re
import subprocess
import sys
import tempfile
import wave

RATE = 44100

# Every gun in the game has recordings of its own, played the way they were made.
#
# set name -> (close, low, further, seconds to keep, how much low, how much ring, loudness)
#   close     the microphone next to the gun: the crack and the body of the shot
#   low       where the thump is taken from: LOW_BAND of this one, lifted. The
#             close microphone hears it too, but far too quietly.
#   further   the same gun from a distance, for the ring of the place
#   loudness  of its loudest moment, in LUFS
SHOTS = {
    "carbine": ("AR-15/D_32P.wav", "AR-15/D_24P.wav", "AR-15/D_24P.wav", 1.2, 0.30, 0.34, -18.0),
    "burst": ("Savage 10 .300 Blackout/T_27P.wav", "AR-15/D_24P.wav", "Savage 10 .300 Blackout/T_17P.wav", 1.1, 0.28, 0.36, -18.0),
    "battle": ("SKS/U_14P.wav", "SKS/U_19P.wav", "SKS/U_19P.wav", 1.4, 0.36, 0.40, -17.5),
    "lmg": ("AK-47/C_28P.wav", "AK-47/C_28P.wav", "AK-47/C_31P.wav", 1.2, 0.36, 0.34, -18.0),
    "lmg_light": ("Model 1894/L_23P.wav", "Model 1894/L_23P.wav", "Model 1894/L_17P.wav", 1.0, 0.24, 0.30, -18.5),
    "smg": ("Carl Gustav M45/G_31P.wav", "Carl Gustav M45/G_31P.wav", "Carl Gustav M45/G_20P.wav", 0.9, 0.24, 0.30, -19.5),
    "smg_fast": ("PPSh/P_30P.wav", "PPSh/P_30P.wav", "PPSh/P_16P.wav", 0.8, 0.22, 0.22, -19.5),
    "dmr": ("Tikka/W_29P.wav", "Tikka/W_29P.wav", "Tikka/W_24P.wav", 1.9, 0.36, 0.45, -17.0),
    "scout": ("Marlin 336/I_22P.wav", "Marlin 336/I_22P.wav", "Marlin 336/I_17P.wav", 1.7, 0.36, 0.42, -17.5),
    "bolt": ("Mosin Nagant/M_21P.wav", "Mosin Nagant/M_26P.wav", "Mosin Nagant/M_26P.wav", 2.0, 0.46, 0.45, -16.5),
    "sniper": ("Arisaka/E_25P.wav", "Arisaka/E_25P.wav", "Arisaka/E_18P.wav", 2.0, 0.42, 0.45, -17.0),
    "shotgun": ("Nova/O_21P.wav", "Nova/O_17P.wav", "Nova/O_17P.wav", 1.7, 0.46, 0.45, -16.5),
    "shotgun_double": ("Mossberg/N_30P.wav", "Mossberg/N_26P.wav", "Mossberg/N_26P.wav", 1.7, 0.52, 0.50, -16.0),
    "shotgun_auto": ("Model 12/K_22P.wav", "Nova/O_17P.wav", "Model 12/K_17P.wav", 1.4, 0.40, 0.38, -17.0),
    "shotgun_short": ("Mossberg/N_26P.wav", "Mossberg/N_26P.wav", "Mossberg/N_26P.wav", 1.3, 0.36, 0.0, -16.5),
    "pistol": ("Walther PPQ/X_39P.wav", "Walther PPQ/X_39P.wav", "Walther PPQ/X_31P.wav", 0.9, 0.24, 0.32, -20.0),
    "mpistol": ("Bersa/F_47P.wav", "Bersa/F_47P.wav", "Bersa/F_41P.wav", 0.8, 0.22, 0.24, -20.0),
    "revolver": ("Smith & Wesson 642/V_27P.wav", "Mosin Nagant/M_26P.wav", "Smith & Wesson 642/V_22P.wav", 1.4, 0.32, 0.40, -17.5),
}
MAX_TAKES = 4
LOW_BAND = "highpass=f=42,highpass=f=42,lowpass=f=150,lowpass=f=150"
TAIL_DUCK = 0.09  # seconds over which the ring comes in, so its own bang does not double the close one
# A close microphone hears a gunshot as a spike a few milliseconds long with
# little after it, which is far quieter to the ear than its peak suggests.
# The spike is rounded off by this much to bring the body of the shot up.
SHOT_DRIVE = 2.2
# A little weight and air added to the close recording before that.
SHOT_EQ = "highpass=f=40,bass=g=3:f=120,treble=g=3:f=5000"

# Suppressed shots: way of making them -> what is done to the finished shot.
SUPPRESSORS = {
    "blend": "highpass=f=55,lowpass=f=1300",
    "filter": "highpass=f=55,lowpass=f=1700",
    "deep": "highpass=f=45,lowpass=f=700",
    "real": "",
}
SUP_QUIETER = 6.0  # LU below the same gun without one
# A 7.62 mm rifle with a suppressor on, and where its shots lie in the film.
SUP_FILM = ("DOD_111291052", [156.62, 206.43, 160.99, 150.93])
SUP_SECONDS = 0.95
SUP_BLEND = "highpass=f=1100,highpass=f=1100"  # what "blend" takes from the film

# Guns the library does not have, from films made on ranges.
# set name -> (film, where the shots lie in it, seconds to keep, drive, low, how
#              much low, further, how much ring, loudness)
FILM_SHOTS = {
    # An M4A1 fired beside a barricade, open ground and a hillside behind.
    "carbine_short": ("DOD_105856239", [149.39, 151.74, 159.66], 1.0, 1.5, "AR-15/D_24P.wav", 0.34, "", 0.0, -18.0),
    # An M110A1, heard so close that the place has to be added.
    "rifle_heavy": ("DOD_110419343", [49.20, 62.20, 42.55, 74.99], 1.4, 2.2, "Tikka/W_29P.wav", 0.40, "Tikka/W_24P.wav", 0.42, -17.5),
    # An M16A4, the same.
    "rifle_long": ("DOD_103603126", [126.83, 187.33, 118.89], 1.2, 2.2, "AR-15/D_32P.wav", 0.32, "AR-15/D_24P.wav", 0.40, -18.0),
    # An MP5 on an indoor range.
    "pdw": ("DOD_102383734", [35.09, 117.97, 115.17], 0.62, 1.5, "Carl Gustav M45/G_31P.wav", 0.26, "", 0.0, -19.0),
    # An M45A1, which is a .45 pistol. The crack is its own; the rest see FILM_BOOM.
    "pistol_heavy": ("DOD_105856239", [74.20, 81.42, 89.40, 91.80], 1.9, 1.7, "Mosin Nagant/M_26P.wav", 1.9, "Nova/O_17P.wav", 0.60, -14.0),
}
# Grenade launchers, both filmed on ranges. There is no crack to one, so nothing goes
# over or under it: the lowest part of the same recording is lifted, which is the
# thump, and the place added. The film is let go after the thump, before the camera
# has turned itself up again.
# set name -> (film, where the shots lie in it, seconds to keep, drive, what is done
#              to it, how much low, seconds the low lasts, loudness)
FILM_LAUNCHERS = {
    # The one that is a gun of its own: an M320, which is one too.
    "launcher_break": ("DOD_112220628", [215.43, 201.21, 170.12, 207.14], 0.9, 2.2, SHOT_EQ, 1.0, 0.24, -16.0),
    # The one under a rifle: an M203 under an M4.
    "launcher": ("DOD_100056492", [52.62, 91.03, 116.70, 23.94], 0.9, 1.8, "highpass=f=40,bass=g=9:f=170,equalizer=f=340:t=o:w=0.8:g=4,treble=g=-4:f=5000", 1.5, 0.24, -16.5),
}
FILM_LAUNCHER_CURVE = [(0.0, 1.0), (0.12, 1.0), (0.3, 0.3), (0.9, 0.0)]
# A pistol for rounds as big as a thumb booms where a .45 snaps. Nobody has a clean
# recording of one to give away, so a 12 gauge shotgun goes under the crack.
# set name -> (shotgun, how much of it, what is done to it, how long the thump lasts,
#              what is done to the crack in place of SHOT_EQ)
FILM_BOOM = {
    "pistol_heavy": ("Mossberg/N_26P.wav", 1.6, "highpass=f=36,bass=g=8:f=130,lowpass=f=1000", 0.36, "highpass=f=40,bass=g=8:f=160,equalizer=f=1200:t=o:w=2.4:g=-9"),
}
# How loud to play the film at each moment: (seconds, gain). These cameras turned
# themselves down for the bang and up again for what follows it, which leaves the
# two nearly as loud, and the walls of the indoor range ring on besides. The two
# rifles that get their ring from elsewhere are cut short before the next shooter
# along is heard.
FILM_CURVES = {
    "carbine_short": [(0.0, 1.0), (0.02, 1.0), (0.07, 0.52), (1.0, 0.42)],
    "rifle_heavy": [(0.0, 1.0), (0.18, 1.0), (0.36, 0.0), (1.4, 0.0)],
    "rifle_long": [(0.0, 1.0), (0.18, 1.0), (0.36, 0.0), (1.2, 0.0)],
    "pdw": [(0.0, 1.0), (0.02, 1.0), (0.06, 0.5), (0.15, 0.33), (0.35, 0.16), (0.62, 0.09)],
    "pistol_heavy": [(0.0, 1.0), (0.03, 1.0), (0.08, 0.72), (1.2, 0.6)],
}

# The .50 calibre rifle is not in the library. This is an M107 filmed on a range,
# where each shot lies in the film: a crack, a quarter of a second in which the
# camera turned itself down, and three seconds of the hills answering. The body
# the camera missed is a big rifle from the library, right next to it. Neither
# has the weight of the real thing, which is felt more than heard: that is a very
# big gun from an old film library, with its top off, and a note falling under it.
FIFTY_SHOTS = [108.27, 121.11, 129.47, 163.15]
FIFTY_BODY = ("1917/B_24P.wav", "Mosin Nagant/M_26P.wav")
FIFTY_SECONDS = 2.9
FIFTY_LOW = 0.55
# How loud the film is at each moment after the crack: (seconds, gain).
FIFTY_CURVE = [(0.0, 1.0), (0.06, 1.0), (0.25, 0.95), (0.5, 0.8), (1.2, 0.72), (FIFTY_SECONDS, 0.6)]
FIFTY_BOOM = ("GUNShotg_Gun_Shot_very_big", 0.03, "highpass=f=36,bass=g=5:f=110,lowpass=f=1500")
FIFTY_LOUDNESS = -10.5

# sound name -> (source option, file, [(start, end), ...]); pieces are played one after another
HANDLING = {
    "mag_out": ("handgun_reload", "", [(0.05, 0.34)]),
    "mag_in": ("handgun_reload", "", [(0.52, 0.95)]),
    "rack": ("handgun_reload", "", [(0.98, 1.45)]),
    "pump": ("shotgun_rack", "", [(0.54, 1.13)]),
    # A rifle's charging handle, pulled back and let go.
    "bolt": ("foley", "DailySounds_Rifle_Cocking.wav", [(0.18, 0.86)]),
    "bolt_action": ("handling_guns", "30-06_bolt.wav", [(3.93, 5.04)]),
    # A small one worked fast.
    "bolt_light": ("handling_guns", "22_mag.wav", [(2.72, 3.4)]),
    "cylinder": ("handling_guns", "30-06_load.wav", [(13.84, 14.2)]),
    "shell_1": ("handling_guns", "12ga_load_chamber.wav", [(0.58, 0.86)]),
    "shell_2": ("handling_guns", "30-06_load.wav", [(4.28, 4.56)]),
    "shell_3": ("handling_guns", "30-06_load.wav", [(8.17, 8.42)]),
    "dry_1": ("handling_guns", "30-06_bolt.wav", [(5.88, 6.12)]),
    "dry_2": ("handling_guns", "22_mag.wav", [(2.01, 2.25)]),
    "equip": ("handling_guns", "30-06_accessories.wav", [(0.05, 0.4)]),
    "ammo": ("handling_guns", "45_add_rounds.wav", [(3.42, 4.2)]),
}


# What is done to the heavy rifle by hand: big pieces of steel, which no recording of
# an ordinary rifle has the weight of. Each is an old film recording of a rifle being
# worked, cut up so that it keeps time with the animation, with a short low knock under
# every place where something stops. "_heavy" is the sound set they belong to.
# name -> (seconds, loudness, [(recording, where it starts, seconds, when, gain), ...],
#          [(knock when, gain), ...])
HEAVY_HANDLING = {
    # The catch, then the magazine coming away.
    "mag_out_heavy": (0.95, -17.0, [("GUNMech_Loading_a_clip", 1.34, 0.3, 0.0, 0.55), ("GUNMech_Cock_and", 0.28, 0.62, 0.12, 0.9)],
            [(0.012, 0.15), (0.32, 0.36)]),
    # Up against the well, and home.
    "mag_in_heavy": (1.0, -15.5, [("GUNMech_Loading_a_clip", 4.58, 0.3, 0.0, 0.5), ("GUNMech_Loading_a_clip", 5.78, 0.5, 0.17, 1.0), ("GUNMech_Cock_and", 4.04, 0.5, 0.18, 0.45)],
            [(0.01, 0.15), (0.19, 0.5)]),
    # The handle up, the bolt back against its stop, forward, and the handle down.
    "bolt_action_heavy": (1.55, -15.0, [("GUNMech_Cocking_bolt", 0.21, 0.32, 0.14, 0.8), ("GUNMech_Cocking_bolt", 0.60, 0.42, 0.42, 0.95), ("GUNMech_Cocking_bolt", 2.42, 0.55, 0.60, 0.95), ("GUNMech_Cocking_bolt", 3.27, 0.5, 0.96, 1.0)],
            [(0.15, 0.3), (0.55, 0.65), (0.87, 0.6), (0.97, 0.7)]),
}
HEAVY_EQ = "highpass=f=110,equalizer=f=320:t=o:w=1.6:g=6,equalizer=f=5000:t=o:w=2:g=-3"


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


def normal(a, drive=0.0):
    """`a` with its peak at 1, and with `drive` its quieter parts brought up to meet it."""
    top = peak(a)
    if drive <= 0.0:
        return array.array("f", (x / top for x in a))
    return array.array("f", (math.tanh(x / top * drive) / math.tanh(drive) for x in a))


def filtered(a, filters):
    """`a` put through ffmpeg `filters`."""
    pcm = ["-f", "f32le", "-ar", str(RATE), "-ac", "1"]
    cmd = ["ffmpeg", "-v", "error"] + pcm + ["-i", "-", "-af", filters] + pcm + ["-"]
    out = array.array("f")
    out.frombytes(subprocess.run(cmd, input=a.tobytes(), capture_output=True, check=True).stdout)
    return out


def film_shot(film, about, seconds, filters, lead=0.004):
    """A shot out of a film, which is found to the nearest hundredth of a second:
    this starts just before its first hard edge."""
    near = decode(film, about - 0.06, 0.2)
    edge = next(k for k, x in enumerate(near) if abs(x) > peak(near) * 0.25) / RATE
    return decode(film, about - 0.06 + edge - lead, seconds, filters)


def by_curve(a, curve):
    """`a` made quieter over time: `curve` is (seconds, gain), straight in between."""
    for j in range(len(a)):
        t = j / RATE
        for (t0, g0), (t1, g1) in zip(curve, curve[1:]):
            if t <= t1:
                a[j] *= g0 + (g1 - g0) * (t - t0) / (t1 - t0)
                break
    return a


def suppressed(shot, loudness, take, out, way, films):
    """Writes the finished `shot` as it sounds with a suppressor on the gun."""
    if way in ("real", "blend"):
        film = os.path.join(films or "", SUP_FILM[0] + ".mp4")
        if not os.path.exists(film):
            sys.exit("--suppressor %s needs %s in --range-films" % (way, os.path.basename(film)))
        real = normal(film_shot(film, SUP_FILM[1][take % len(SUP_FILM[1])], SUP_SECONDS, "highpass=f=60"), 1.5)
        fade(real, 0.002, SUP_SECONDS * 0.7)
    if way == "real":
        quiet = real
    else:
        quiet = level(filtered(shot, SUPPRESSORS[way]))
        if way == "blend":
            lay(quiet, level(filtered(real, SUP_BLEND)), 0.0, 0.5)
    fade(quiet, 0.001, len(quiet) / RATE * 0.5)
    write_to_momentary(out, quiet, loudness - SUP_QUIETER)


def build_shots(lib, out_dir, way, films):
    lead = 0.004
    for name, (close_file, low_file, far_file, seconds, low_level, ring, loudness) in SHOTS.items():
        close_path, low_path, far_path = (os.path.join(lib, f) for f in (close_file, low_file, far_file))
        if not os.path.exists(close_path):
            print("skip shot_%s: %s is missing" % (name, close_file))
            continue
        starts = clean_shots(close_path)[:MAX_TAKES]
        low_starts = clean_shots(low_path)
        far_starts = clean_shots(far_path)
        for i, start in enumerate(starts):
            shot = normal(decode(close_path, start - lead, seconds, SHOT_EQ), SHOT_DRIVE)
            low = normal(decode(low_path, low_starts[i % len(low_starts)] - lead, 0.35, LOW_BAND))
            fade(low, 0.001, 0.15)
            for j in range(min(len(shot), len(low))):
                shot[j] += low[j] * low_level
            if ring > 0.0:
                far = normal(decode(far_path, far_starts[i % len(far_starts)] - lead, seconds, "highpass=f=60"))
                duck = int(TAIL_DUCK * RATE)
                for j in range(min(len(shot), len(far))):
                    rise = min(j / duck, 1.0)
                    shot[j] += far[j] * ring * rise * rise
            fade(shot, 0.002, seconds * 0.75)
            write_to_momentary(os.path.join(out_dir, "shot_%s_%d.wav" % (name, i + 1)), shot, loudness)
            suppressed(shot, loudness, i, os.path.join(out_dir, "shot_%s_sup_%d.wav" % (name, i + 1)), way, films)


def build_film_shots(films, lib, out_dir, way):
    lead = 0.004
    for name, (film, times, seconds, drive, low_file, low_level, far_file, ring, loudness) in FILM_SHOTS.items():
        film = os.path.join(films, film + ".mp4")
        if not os.path.exists(film):
            print("skip shot_%s: %s is missing" % (name, os.path.basename(film)))
            continue
        low_path, far_path = os.path.join(lib, low_file), os.path.join(lib, far_file)
        low_starts = clean_shots(low_path)
        far_starts = clean_shots(far_path) if far_file else []
        for i, about in enumerate(times):
            boom_file, boom_level, boom_eq, thump, eq = FILM_BOOM.get(name, ("", 0.0, "", 0.15, SHOT_EQ))
            shot = normal(film_shot(film, about, seconds, eq, lead), drive)
            by_curve(shot, FILM_CURVES.get(name, []))
            if boom_file:
                boom_path = os.path.join(lib, boom_file)
                boom_starts = clean_shots(boom_path)
                boom = normal(decode(boom_path, boom_starts[i % len(boom_starts)] - lead, 0.8, boom_eq), SHOT_DRIVE)
                lay(shot, fade(boom, 0.001, 0.6), 0.0, boom_level)
            low = normal(decode(low_path, low_starts[i % len(low_starts)] - lead, 0.2 + thump, LOW_BAND))
            lay(shot, fade(low, 0.001, thump), 0.0, low_level)
            if far_file:
                far = normal(decode(far_path, far_starts[i % len(far_starts)] - lead, seconds, "highpass=f=60"))
                lay(shot, shaped(far, lambda t: min(t / TAIL_DUCK, 1.0) ** 2), 0.0, ring)
            fade(shot, 0.002, seconds * 0.75)
            write_to_momentary(os.path.join(out_dir, "shot_%s_%d.wav" % (name, i + 1)), shot, loudness)
            suppressed(shot, loudness, i, os.path.join(out_dir, "shot_%s_sup_%d.wav" % (name, i + 1)), way, films)


def build_film_launchers(films, out_dir):
    """Grenades leaving a launcher: shot_launcher_*.wav and shot_launcher_break_*.wav."""
    for name, (film, times, seconds, drive, eq, low_level, low_seconds, loudness) in FILM_LAUNCHERS.items():
        film = os.path.join(films, film + ".mp4")
        if not os.path.exists(film):
            print("skip shot_%s: %s is missing" % (name, os.path.basename(film)))
            continue
        for i, about in enumerate(times):
            shot = normal(film_shot(film, about, seconds, eq), drive)
            low = normal(film_shot(film, about, low_seconds + 0.15, LOW_BAND))
            lay(shot, fade(low, 0.001, low_seconds), 0.0, low_level)
            by_curve(shot, FILM_LAUNCHER_CURVE)
            shot = ring_out(shot, 0.55, 0.2, 1800, 0.012)
            fade(shot, 0.002, seconds * 0.6)
            write_to_momentary(os.path.join(out_dir, "shot_%s_%d.wav" % (name, i + 1)), shot, loudness)


def clean_shots(path):
    """Where the full shots in `path` start, without the clatter that follows some."""
    found = onsets(path)
    loud = [peak(decode(path, t, 0.03)) for t in found]
    return [t for t, x in zip(found, loud) if x > max(loud) * 0.6]


def build_fifty(film_path, lib, tapes, out_dir, way, films):
    lead = 0.004
    body_path, low_path = (os.path.join(lib, f) for f in FIFTY_BODY)
    body_starts, low_starts = clean_shots(body_path), clean_shots(low_path)
    for i, about in enumerate(FIFTY_SHOTS):
        # The film is found to the nearest hundredth. Start on its first hard edge.
        near = decode(film_path, about - 0.1, 0.4)
        edge = next(k for k, x in enumerate(near) if abs(x) > peak(near) * 0.25) / RATE
        roar = normal(decode(film_path, about - 0.1 + edge - lead, FIFTY_SECONDS, "highpass=f=38,bass=g=4:f=110"))
        by_curve(roar, FIFTY_CURVE)
        body = normal(decode(body_path, body_starts[i % len(body_starts)] - lead, 0.7, SHOT_EQ), SHOT_DRIVE)
        low = normal(decode(low_path, low_starts[i % len(low_starts)] - lead, 0.4, LOW_BAND))
        fade(body, 0.001, 0.5)
        fade(low, 0.001, 0.2)
        for j in range(len(body)):
            roar[j] += body[j]
        for j in range(len(low)):
            roar[j] += low[j] * FIFTY_LOW
        name, start, eq = FIFTY_BOOM
        boom = dense(cut(tapes, name, start + 0.02 * i, 2.3, eq), 1.6)
        lay(roar, shaped(boom, lambda t: min(t / 0.004, 1) * (0.75 * math.exp(-t / 0.22) + 0.35 * math.exp(-t / 0.8))), 0.004, 1.0)
        lay(roar, punch(1.2, 105, 36, 0.07, 0.2, 1.8, 0.006), 0.004, 0.7)
        crack = decode(low_path, low_starts[i % len(low_starts)] - 0.003, 0.12, "highpass=f=1400,treble=g=8:f=4000")
        lay(roar, level(fade(crack, 0.0004, 0.08)), 0.0, 1.0)
        lay(roar, burst(0.3, random.Random(700 + i), 14000, 2500, 0.05, 0.05, 0.2), 0.0, 0.9)
        fade(roar, 0.002, FIFTY_SECONDS * 0.6)
        write_to_momentary(os.path.join(out_dir, "shot_heavy_%d.wav" % (i + 1)), roar, FIFTY_LOUDNESS)
        suppressed(roar, FIFTY_LOUDNESS, i, os.path.join(out_dir, "shot_heavy_sup_%d.wav" % (i + 1)), way, films)


def build_heavy_handling(tapes, out_dir):
    for name, (seconds, loudness, pieces, knocks) in HEAVY_HANDLING.items():
        a = silence(seconds)
        for recording, start, length, when, gain in pieces:
            lay(a, cut(tapes, recording, start, length, HEAVY_EQ), when, gain)
        for when, gain in knocks:
            lay(a, punch(0.12, 210, 80, 0.016, 0.019, 1.5), when, gain)
        fade(a, 0.001, 0.25)
        write_to_momentary(os.path.join(out_dir, name + ".wav"), a, loudness)


def build_handling(sources, out_dir):
    for name, (source, file, pieces) in HANDLING.items():
        path = sources.get(source)
        if not path:
            print("skip %s: no --%s given" % (name, source.replace("_", "-")))
            continue
        if file:
            path = os.path.join(path, file)
        whole = array.array("f")
        for start, end in pieces:
            a = decode(path, start, end - start, "aresample=%d,highpass=f=100,highpass=f=100" % RATE)
            # Start just before the first thing that happens.
            top = peak(a)
            first = next((i for i, x in enumerate(a) if abs(x) > top * 0.03), 0)
            a = a[max(first - int(0.004 * RATE), 0) :]
            fade(a, 0.003, 0.06)
            whole.extend(a)
        write_wav(os.path.join(out_dir, name + ".wav"), level(whole, 0.9))
        print("%s  %.2f s from %s" % (name, len(whole) / RATE, os.path.basename(path)))


# Boots on a solid floor. Each step is two recordings of one, hitting at the same
# moment: hard soles on stone for the contact, and a heavy boot for the weight.
# Where each starts, in seconds.
STEP_STONES = [2.24, 3.63, 5.09, 4.35, 8.26, 9.66, 11.73, 27.55]
STEP_BOOTS = [0.71, 1.71, 3.36, 4.45, 22.49, 38.66]
STEP_LOUDNESS = -21.0
LANDING_LOUDNESS = -15.0
# A slide is a low rush of noise that dies away.
SLIDE_SECONDS = 1.25
SLIDE_LOUDNESS = -17.0


def stone(tapes, start, seconds, filters, holds=0.02, dies=0.05):
    a = film(tapes, "R10-50", start, seconds, "aresample=%d,%s" % (RATE, filters))
    return shaped(a, lambda t: math.exp(-max(t - holds, 0) / dies))


def boot(tapes, start, filters, dies):
    # The small room it was recorded in booms at 400 Hz.
    room = "highpass=f=45,bass=g=5:f=110,equalizer=f=420:t=o:w=1.2:g=-7"
    a = film(tapes, "R30-17", start, 0.3, "aresample=%d,%s,%s" % (RATE, room, filters))
    return shaped(a, lambda t: math.exp(-max(t - 0.03, 0) / dies))


def as_one(top, under, stronger, seconds):
    """Two impacts as one: `under` is `stronger` dB stronger, and moved by up to 3 ms
    and turned over if need be, so that they add up instead of cancelling."""

    def hits(a):
        return next(i for i, x in enumerate(a) if abs(x) > peak(a) / 3)

    def strength(a):
        return math.sqrt(sum(x * x for x in a))

    lead = int(0.004 * RATE)
    a = top[max(hits(top) - lead, 0) :]
    start = max(hits(under) - lead, 0)
    most, shift, sign = 0.0, 0, 1
    for by in range(-int(0.003 * RATE), int(0.003 * RATE), 2):
        alike = sum(a[i] * under[start + by + i] for i in range(0, int(0.05 * RATE), 4) if 0 <= start + by + i < len(under) and i < len(a))
        if abs(alike) > most:
            most, shift, sign = abs(alike), by, 1 if alike > 0 else -1
    b = under[max(start + shift, 0) :]
    out = silence(seconds)
    lay(out, a, 0.0, 1.0)
    lay(out, b, 0.0, sign * strength(a) / strength(b) * 10 ** (stronger / 20))
    return out


def build_steps(tapes, out_dir):
    """Walking (step_*), running (run_*), landing (land_*) and sliding (slide_*)."""
    n = len(STEP_STONES)
    for i in range(n):
        heavy = STEP_BOOTS[i % len(STEP_BOOTS)]
        a = as_one(stone(tapes, STEP_STONES[i], 0.26, "highpass=f=170:p=1,lowpass=f=4000"), boot(tapes, heavy, "lowpass=f=1100:p=1", 0.045), 0, 0.27)
        write_to_momentary(os.path.join(out_dir, "step_%d.wav" % (i + 1)), fade(a, 0.001, 0.05), STEP_LOUDNESS)
        # Running, both are harder.
        hard = stone(tapes, STEP_STONES[(i + 3) % n], 0.26, "highpass=f=150:p=1,bass=g=3:f=250,lowpass=f=7000")
        a = as_one(hard, boot(tapes, heavy, "lowpass=f=1500:p=1", 0.05), 1, 0.28)
        write_to_momentary(os.path.join(out_dir, "run_%d.wav" % (i + 1)), fade(a, 0.001, 0.05), STEP_LOUDNESS)
    for i in range(3):
        # Both feet, one just after the other, and the weight coming down.
        first, second = (stone(tapes, STEP_STONES[k], 0.3, "highpass=f=60,bass=g=6:f=220", 0.03, 0.07) for k in (i, i + 4))
        a = as_one(first, boot(tapes, STEP_BOOTS[i], "anull", 0.1), 2, 0.45)
        lay(a, second, 0.045, 0.5)
        lay(a, punch(0.45, 115, 56, 0.018, 0.07, 1.3, 0.0025), 0.0, 0.3)
        write_to_momentary(os.path.join(out_dir, "land_%d.wav" % (i + 1)), fade(a, 0.001, 0.12), LANDING_LOUDNESS)
    for i in range(3):
        a = burst(SLIDE_SECONDS, random.Random(20 + i), 1100, 260, 0.35, 0.42, 0.25)
        a = shaped(a, lambda t: min(t / 0.05, 1))
        write_to_momentary(os.path.join(out_dir, "slide_%d.wav" % (i + 1)), fade(a, 0.001, 0.3), SLIDE_LOUDNESS)


# Windows. Each is thick glass: a real window being smashed (an old film-library
# recording with the weight of the pane), a knock under the first instant, and
# glass breaking close by, played slower so that the pieces are big. The last two
# pieces land a little later.
# (film file, where it starts, first break, second, third, last pieces)
WINDOWS = [
    ("R28-13", 8.55, (34.64, 2.6), (3.26, 0.76), (8.94, 0.5), (17.38, 0.7)),
    ("R28-13", 12.63, (48.34, 1.7), (77.90, 1.0), (32.44, 0.48), (19.74, 0.98)),
    ("R28-11", 0.68, (0.36, 1.4), (8.94, 0.5), (11.24, 1.3), (23.14, 0.66)),
    ("R28-11", 4.50, (6.40, 0.9), (32.44, 0.48), (3.26, 0.76), (25.72, 0.6)),
    ("R28-12", 7.68, (55.14, 1.0), (11.24, 1.3), (77.90, 1.0), (28.0, 0.74)),
]
# The tape the breaks come from, one after another: (start, seconds) above.
WINDOW_BREAKS = "GLASBrk_Small_and_medium_glass_breaking"
# (playback rate, low cut in Hz, seconds in, gain) of the four breaks.
WINDOW_LAYERS = [(0.68, 80, 0.0, 0.95), (0.75, 100, 0.05, 0.7), (0.8, 150, 0.40, 0.42), (0.85, 400, 0.72, 0.28)]
WINDOW_SECONDS = 2.0
WINDOW_LOUDNESS = -11.5  # at its loudest moment, see write_to_momentary

# Grenades. Each is a recording of a real grenade or charge, left close to how it
# was made. The rest is there for what the old tape lost: a burst of noise for
# the top, a falling low note for the push of air, the crack of a rifle at the
# very front and a little of the ring of the place.
# (film file, where it starts, crack)
BLASTS = [
    ("EXPLReal_Grenade_explodes", 0.05, "Mosin Nagant/M_21P.wav"),
    ("EXPLReal_Hand_grenade", 0.78, "Nova/O_21P.wav"),
    ("EXPLReal_Explosion_good", 0.11, "Tikka/W_29P.wav"),
    ("EXPLReal_Dynamite", 0.07, "AK-47/C_28P.wav"),
]
BLAST_SECONDS = 2.9
# What is done to the old recording of each: they are all box and no floor, so the
# lowest part is lifted and the part above it let down.
BLAST_EQ = "highpass=f=34,bass=g=8:f=85,equalizer=f=320:t=o:w=1.3:g=-3,treble=g=9:f=2800"
# The 40 mm grenades out of a launcher, small charges with a hard thump. These are
# the real thing, filmed from a hillside away, where the thump arrives a moment
# after the hiss of the splinters, which fly faster than sound. Here they come
# together, the hiss for the crack, and an old recording goes under them for the roar.
# (film, where the hiss starts in it, old recording, where it starts)
SHELL_BLASTS = [
    ("DOD_100056492", 28.88, "EXPLReal_Explosion_good", 0.11),
    ("DOD_100056492", 142.77, "EXPLReal_Grenade_explodes", 0.05),
    ("DOD_107904028", 128.36, "EXPLReal_Dynamite", 0.07),
    ("DOD_107904028", 136.01, "EXPLReal_Hand_grenade", 0.78),
]
SHELL_BLAST_SECONDS = 2.4
# These recordings are stereo, and ffmpeg mixes them a little differently when it
# changes the rate in the same step.
THEN_MONO = "aformat=channel_layouts=stereo,aformat=channel_layouts=mono"
BLAST_LOUDNESS = -7.5
# From far off only the boom gets through, later and longer than the bang.
FAR_BLASTS = [("EXPLReal_Single_heavy_explosions_1", 0.03), ("EXPLReal_Heavy_explosions_2_takes", 5.23), ("EXPLReal_Incoming", 15.41)]
FAR_BLAST_SECONDS = 3.6
FAR_BLAST_LOUDNESS = -13.5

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


def cut(folder, name, start, seconds, filters, speed=1.0):
    """`seconds` of a recording, by the start of its name, from the first hard
    edge after `start`. A `speed` under 1 makes it slower and lower together."""
    names = [n for n in sorted(os.listdir(folder)) if n.startswith(name)]
    if not names:
        sys.exit("%s has no recording %s" % (folder, name))
    chain = "aresample=%d," % RATE
    if speed != 1.0:
        chain += "asetrate=%d,aresample=%d," % (int(RATE * speed), RATE)
    a = decode(os.path.join(folder, names[0]), max(start - 0.02, 0), seconds * speed + 0.06, chain + filters)
    top = peak(a[: int(0.25 * RATE)])
    first = next((k for k, x in enumerate(a) if abs(x) > top * 0.1), 0)
    a = level(a[max(first - int(0.001 * RATE), 0) :][: int(seconds * RATE)])
    return fade(a, 0.0, min(0.6, seconds * 0.4))


def silence(seconds):
    return array.array("f", [0.0]) * int(seconds * RATE)


def shaped(a, gain_at):
    """`a` with the gain that `gain_at` gives for every moment."""
    return array.array("f", (x * gain_at(i / RATE) for i, x in enumerate(a)))


def dense(a, drive):
    """Pushed up against a ceiling, which is what makes a blast feel solid."""
    k = 1 / math.tanh(drive)
    return array.array("f", (math.tanh(x * drive) * k for x in a))


def burst(seconds, rng, high, low, falls, dies, grit):
    """Noise whose top falls from `high` to `low` Hz, broken up like gravel."""
    out = silence(seconds)
    l1 = l2 = slow = 0.0
    gain = target = 1.0
    left = 0
    for i in range(len(out)):
        t = i / RATE
        cutoff = low + (high - low) * math.exp(-t / falls)
        k = 1 - math.exp(-2 * math.pi * cutoff / RATE)
        x = rng.uniform(-1, 1)
        l1 += (x - l1) * k
        l2 += (l1 - l2) * k
        slow += (l2 - slow) * 0.004
        if left <= 0:
            target = 1.0 - grit * rng.random()
            left = int(RATE * rng.uniform(0.002, 0.004 + 0.02 * min(t / 0.3, 1)))
        left -= 1
        gain += (target - gain) * 0.02
        # Noise gets quieter as it narrows, so make up for that.
        out[i] = (l2 - slow) * gain * math.sqrt(high / cutoff) * min(t / 0.0008, 1) * math.exp(-t / dies)
    return level(out)


def punch(seconds, high, low, falls, dies, warm, attack=0.002):
    """The push of air: a note dropping from `high` to `low` Hz, with enough
    overtones to be heard on small speakers."""
    out = silence(seconds)
    phase = 0.0
    for i in range(len(out)):
        t = i / RATE
        phase += 2 * math.pi * (low + (high - low) * math.exp(-t / falls)) / RATE
        out[i] = math.tanh(math.sin(phase) * warm) * min(t / attack, 1) * math.exp(-t / dies)
    return level(out)


def ring_out(a, seconds, wet, cutoff, before):
    """`a` in a place: eight echoes feeding back into themselves, duller every
    time round, then smeared. `before` is how long until the first comes back."""
    n = len(a)
    ring = array.array("f", [0.0]) * n
    lead = int(before * RATE)
    for delay in (0.0297, 0.0371, 0.0411, 0.0437, 0.0533, 0.0617, 0.0719, 0.0793):
        m = int(delay * RATE * 1.6)
        line = [0.0] * m
        j = 0
        back = 10 ** (-3 * m / RATE / seconds)
        k = 1 - math.exp(-2 * math.pi * cutoff / RATE)
        y = 0.0
        for i in range(lead, n):
            v = line[j]
            y += (v - y) * k
            line[j] = a[i - lead] + y * back
            j = j + 1 if j + 1 < m else 0
            ring[i] += v
    for delay in (0.0051, 0.0017):
        m = int(delay * RATE)
        line = [0.0] * m
        j = 0
        for i in range(n):
            v = line[j]
            x = ring[i]
            y = v - 0.6 * x
            line[j] = x + 0.6 * y
            ring[i] = y
            j = j + 1 if j + 1 < m else 0
    top = peak(ring)
    dry = peak(a)
    return array.array("f", (x + w / top * dry * wet for x, w in zip(a, ring)))


def momentary(path):
    """The loudest 0.4 s of a file, in LUFS. For something that is over so soon
    this says more than the loudness of the whole."""
    log = subprocess.run(
        ["ffmpeg", "-hide_banner", "-nostats", "-i", path, "-af", "adelay=500,apad=pad_dur=0.5,ebur128", "-f", "null", "-"],
        capture_output=True,
        check=True,
    ).stderr.decode("utf-8", "replace")
    return max(float(x) for x in re.findall(r"M:\s*(-?[0-9.]+)", log))


def write_to_momentary(path, a, target):
    """Writes `a` with its loudest moment at `target` LUFS. Rounding the peaks
    off changes the loudness again, so it is measured and corrected a few times."""
    a = level(a)
    drive = 1.0
    for _ in range(7):
        if drive > 0.92:
            out = array.array("f", (math.tanh(x * drive) * 0.92 for x in a))
        else:
            out = array.array("f", (x * drive for x in a))
        write_wav(path, out)
        found = momentary(path)
        if abs(found - target) < 0.25:
            break
        drive = min(drive * 10 ** ((target - found) / 20 * (1.0 if drive < 1.2 else 1.6)), 6.0)
    print("%s  %.2f s, %.1f LUFS at its loudest" % (os.path.basename(path), len(out) / RATE, found))


def build_windows(films, tapes, out_dir):
    """Windows breaking: glass_1.wav and up."""
    for i, (number, start, *breaks) in enumerate(WINDOWS):
        a = silence(WINDOW_SECONDS)
        body = film(films, number, start, 1.8, "aresample=%d,highpass=f=70,bass=g=5:f=180" % RATE)
        lay(a, shaped(dense(body, 2.2), lambda t: 0.6 * math.exp(-t / 0.16) + 0.45 * math.exp(-t / 0.6)), 0.0, 0.75)
        lay(a, punch(0.3, 210, 95, 0.02, 0.05, 1.4), 0.0, 0.35)
        for (at, seconds), (speed, low_cut, when, gain) in zip(breaks, WINDOW_LAYERS):
            lay(a, cut(tapes, WINDOW_BREAKS, at, seconds / speed, "highpass=f=%d" % low_cut, speed), when, gain)
        fade(a, 0.0003, 0.7)
        write_to_momentary(os.path.join(out_dir, "glass_%d.wav" % (i + 1)), a, WINDOW_LOUDNESS)


def build_blasts(tapes, lib, out_dir):
    """Grenades going off: explosion_1.wav and up, and explosion_far_1.wav and
    up from a distance."""
    for i, (name, start, crack_file) in enumerate(BLASTS):
        a = silence(BLAST_SECONDS)
        body = cut(tapes, name, start, 2.8, BLAST_EQ)
        lay(a, shaped(dense(body, 1.8), lambda t: 0.7 * math.exp(-t / 0.4) + 0.5 * math.exp(-t / 1.4)), 0.0, 1.0)
        lay(a, burst(0.25, random.Random(500 + i), 15000, 3000, 0.03, 0.03, 0.2), 0.0, 0.4)
        lay(a, punch(0.9, 150, 46, 0.05, 0.22, 1.5), 0.0, 1.0)
        path = os.path.join(lib, crack_file)
        at = onsets(path)
        crack = decode(path, at[i % len(at)] - 0.003, 0.1, "aresample=%d,%s,highpass=f=1500,treble=g=6:f=4500" % (RATE, THEN_MONO))
        lay(a, level(fade(crack, 0.0004, 0.064)), 0.0, 0.5)
        a = fade(ring_out(a, 1.2, 0.10, 1800, 0.035), 0.0003, 1.2)
        write_to_momentary(os.path.join(out_dir, "explosion_%d.wav" % (i + 1)), a, BLAST_LOUDNESS)

    for i, (name, start) in enumerate(FAR_BLASTS):
        a = silence(FAR_BLAST_SECONDS)
        body = cut(tapes, name, start, 3.5, "highpass=f=35,bass=g=6:f=90,lowpass=f=1100,lowpass=f=1700")
        lay(a, shaped(body, lambda t: min(t / 0.01, 1) * (0.6 * math.exp(-t / 0.3) + 0.45 * math.exp(-t / 1.1))), 0.0, 1.0)
        lay(a, punch(2.0, 85, 34, 0.09, 0.45, 1.5, 0.008), 0.0, 0.6)
        a = fade(ring_out(a, 2.6, 0.30, 600, 0.06), 0.001, 1.5)
        write_to_momentary(os.path.join(out_dir, "explosion_far_%d.wav" % (i + 1)), a, FAR_BLAST_LOUDNESS)


def build_shell_blasts(films, tapes, out_dir):
    """Grenades out of a launcher going off: explosion_40mm_1.wav and up."""
    for i, (name, about, body_name, start) in enumerate(SHELL_BLASTS):
        path = os.path.join(films, name + ".mp4")
        if not os.path.exists(path):
            print("skip explosion_40mm: %s is missing" % os.path.basename(path))
            return
        near = decode(path, about - 0.05, 0.25, "lowpass=f=250")
        thump = about - 0.05 + next(k for k, x in enumerate(near) if abs(x) > peak(near) * 0.3) / RATE - 0.005
        a = silence(SHELL_BLAST_SECONDS)
        real = level(decode(path, thump, 1.2, "highpass=f=36,bass=g=9:f=100,treble=g=4:f=3000"))
        lay(a, shaped(dense(real, 2.0), lambda t: 0.75 * math.exp(-t / 0.13) + 0.35 * math.exp(-t / 0.5)), 0.0, 1.0)
        body = cut(tapes, body_name, start, 2.2, BLAST_EQ)
        lay(a, shaped(dense(body, 1.8), lambda t: 0.6 * math.exp(-t / 0.22) + 0.35 * math.exp(-t / 0.9)), 0.0, 1.0)
        hiss = decode(path, about - 0.002, max(thump - about, 0.03) + 0.002, "highpass=f=1600,treble=g=5:f=5000")
        lay(a, level(fade(hiss, 0.0004, 0.03)), 0.0, 0.6)
        lay(a, burst(0.2, random.Random(700 + i), 15000, 3500, 0.02, 0.022, 0.2), 0.0, 0.3)
        lay(a, punch(0.8, 170, 50, 0.04, 0.17, 1.5), 0.0, 0.85)
        a = fade(ring_out(a, 1.1, 0.10, 1800, 0.03), 0.0003, 1.1)
        write_to_momentary(os.path.join(out_dir, "explosion_40mm_%d.wav" % (i + 1)), a, BLAST_LOUDNESS)


def build_bounces(pack, out_dir):
    """A grenade landing: bounce_1.wav and up."""
    for i, (hit, knock) in enumerate(BOUNCES):
        a = close_up(os.path.join(pack, "bfh1_metal_hit_%02d.ogg" % hit), "aresample=%d,highpass=f=180,lowpass=f=9000" % RATE)
        a = a[: int(0.32 * RATE)]
        lay(a, close_up(os.path.join(pack, "bfh1_rock_hit_01.ogg"), "aresample=%d,highpass=f=120" % RATE), 0.0, knock)
        fade(a, 0.0005, 0.2)
        write_wav(os.path.join(out_dir, "bounce_%d.wav" % (i + 1)), level(a, 0.85))
        print("bounce_%d  %.2f s" % (i + 1, len(a) / RATE))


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
    ap.add_argument("--handling-guns", help="the folder of Gary's Handling Guns")
    ap.add_argument("--foley", help="the WAV folder of DailySounds' Real Foley SFX")
    ap.add_argument("--fifty", help="the DVIDS film of an M107 on a range; needs --firearms and --film-guns")
    ap.add_argument("--range-films", help="a folder with the other DVIDS films, by the names they are downloaded with; needs --firearms")
    ap.add_argument("--suppressor", choices=SUPPRESSORS, default="blend", help="how suppressed shots are made; the game has the first")
    ap.add_argument("--film-footsteps", help="a folder with these Red Library Footsteps recordings (flac): R10-50, R30-17")
    ap.add_argument("--pieces", help="the folder of rubberduck's 75 CC0 breaking / falling / hit sfx")
    ap.add_argument("--film-crashes", help="a folder with the Red Library Crashes recordings (flac); needs --film-glass")
    ap.add_argument("--film-glass", help="a folder with the SSE Library GLASS recordings (wav); needs --film-crashes")
    ap.add_argument("--film-explosions", help="a folder with the SSE Library EXPLOSIONS recordings (wav); needs --firearms")
    ap.add_argument("--film-guns", help="a folder with the SSE Library GUNS recordings (wav)")
    ap.add_argument("--out", default=os.path.join(here, "..", "assets", "audio", "sfx"))
    args = ap.parse_args()
    os.makedirs(args.out, exist_ok=True)
    if args.firearms:
        build_shots(args.firearms, args.out, args.suppressor, args.range_films)
    if args.fifty and args.firearms and args.film_guns:
        build_fifty(args.fifty, args.firearms, args.film_guns, args.out, args.suppressor, args.range_films)
    if args.range_films and args.firearms:
        build_film_shots(args.range_films, args.firearms, args.out, args.suppressor)
    if args.range_films:
        build_film_launchers(args.range_films, args.out)
    if args.film_footsteps:
        build_steps(args.film_footsteps, args.out)
    if args.pieces:
        build_kills(args.pieces, args.out)
        build_bounces(args.pieces, args.out)
    if args.film_crashes and args.film_glass:
        build_windows(args.film_crashes, args.film_glass, args.out)
    if args.film_explosions and args.firearms:
        build_blasts(args.film_explosions, args.firearms, args.out)
    if args.film_explosions and args.range_films:
        build_shell_blasts(args.range_films, args.film_explosions, args.out)
    if args.film_guns:
        build_heavy_handling(args.film_guns, args.out)
    build_handling(
        {"handgun_reload": args.handgun_reload, "shotgun_rack": args.shotgun_rack, "handling_guns": args.handling_guns, "foley": args.foley},
        args.out,
    )


if __name__ == "__main__":
    main()
