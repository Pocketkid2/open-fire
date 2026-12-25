"""Tries a finished download the way players and servers use it, on the system it is for.

    tools/package.sh build
    OPENFIRE_STAMP=99.0.0-00000001 tools/package.sh build/next game
    python3 tools/package/try.py build mac        (or windows, linux, linux-arm64)

There is a web server in here that plays GitHub, with build/next as the new version.
"""
import http.server
import json
import os
import pathlib
import re
import shutil
import socket
import subprocess
import sys
import tarfile
import tempfile
import threading
import time
import zipfile

BUILD = pathlib.Path(sys.argv[1]).resolve()
SYSTEM = sys.argv[2]
OWN = json.loads((BUILD / "update.json").read_text())
NEXT = json.loads((BUILD / "next" / "update.json").read_text())
PORT = 29700 + os.getpid() % 200

work = pathlib.Path(tempfile.mkdtemp(prefix="openfire-try-"))
home = work / "home"
home.mkdir()
asked = []
offers = {}  # what the web server has: path -> bytes


class Web(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        asked.append(self.path)
        body = offers.get(self.path)
        self.send_response(200 if body is not None else 404)
        self.send_header("Content-Length", str(len(body or b"")))
        self.end_headers()
        self.wfile.write(body or b"")

    def log_message(self, *_):
        pass


web = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Web)
threading.Thread(target=web.serve_forever, daemon=True).start()

env = dict(os.environ)
env.update(HOME=str(home), APPDATA=str(home), LOCALAPPDATA=str(home), OPENFIRE_LOOK_EVERY="2",
           OPENFIRE_UPDATES="http://127.0.0.1:%d" % web.server_port)
for name in ("XDG_DATA_HOME", "XDG_CONFIG_HOME", "XDG_CACHE_HOME"):
    env.pop(name, None)


def release(about, pack):
    """Makes `about` the newest version, with `pack` for its file."""
    text = json.dumps(about).encode()
    offers["/latest/download/update.json"] = text
    offers["/download/v%s/update.json" % about["id"]] = text
    offers["/download/v%s/game.pck" % about["id"]] = pack


def unpack():
    if SYSTEM == "mac":
        subprocess.run(["unzip", "-q", str(BUILD / "OpenFire-mac.zip"), "-d", str(work)], check=True)
        return work / "Open Fire.app" / "Contents" / "MacOS" / "Open Fire"
    if SYSTEM == "windows":
        zipfile.ZipFile(BUILD / "OpenFire-windows.zip").extractall(work)
        return work / "OpenFire.exe"
    tarfile.open(BUILD / ("OpenFire-%s.tar.gz" % SYSTEM)).extractall(work)
    return work / "OpenFire" / "OpenFire"


GAME = unpack()
HOST = {
    "mac": [str(work / "Host a server.command")],
    "windows": [str(GAME), "--headless", "--", "--server"],  # the .bat waits for a key at the end
}.get(SYSTEM, [str(work / "OpenFire" / "host-a-server.sh")])


def run(*options, wait=60, where=env):
    """Runs the game without a window to its end, and returns what it said."""
    done = subprocess.run([str(GAME), "--headless", "--", *options], env=where, stdout=subprocess.PIPE,
                          stderr=subprocess.STDOUT, timeout=wait)
    return done.stdout.decode(errors="replace")


def version(*options):
    found = re.findall(r"^BUILD (\S+)", run("--build-id", *options), re.M)
    return found[-1] if found else "none"


def logs():
    """What every copy that ran here has said, those without a console included."""
    out = []
    for p in sorted(home.rglob("logs/*.log")):
        try:
            out.append(p.read_text(encoding="utf-8", errors="replace"))
        except OSError:  # renamed by the next copy that starts
            pass
    return "\n".join(out)


def until(what, seconds=40):
    end = time.time() + seconds
    while time.time() < end:
        if what():
            return True
        time.sleep(0.25)
    return False


def port_free():
    if SYSTEM == "windows":  # where two may have the same one
        used = subprocess.run(["netstat", "-ano", "-p", "UDPv6"], stdout=subprocess.PIPE).stdout.decode(errors="replace")
        used += subprocess.run(["netstat", "-ano", "-p", "UDP"], stdout=subprocess.PIPE).stdout.decode(errors="replace")
        return ":%d " % PORT not in used
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        s.bind(("0.0.0.0", PORT))
        return True
    except OSError:
        return False
    finally:
        s.close()


def home_file(name):
    return any(home.rglob(name))


sys.stdout.reconfigure(encoding="utf-8", errors="replace")
failed = 0


def check(ok, what, more=""):
    global failed
    print(("  ok    " if ok else "  FAIL  ") + what, flush=True)
    if not ok:
        failed += 1
        print(more)


def play(*options, where=env):
    return run("--connect=127.0.0.1:%d" % PORT, "--autopilot", "--duration=10", *options, where=where)


print("%s: %s, and %s to update to" % (SYSTEM, OWN["id"], NEXT["id"]), flush=True)
new_pack = (BUILD / "next" / "game.pck").read_bytes()
servers = []
try:
    began = time.time()
    said = version()
    check(said == OWN["id"], "without an answer it runs the version it came with (%s, %.1f s)" % (said, time.time() - began))
    said = run("--quickplay", "--bots=4", "--map=yard", "--autopilot", "--duration=12")
    check("CLIENT_STATS" in said, "and plays a match against bots", said)

    # A server, with nothing new yet.
    server = subprocess.Popen([*HOST, "--port=%d" % PORT, "--bots=4", "--map=yard", "--password=swordfish"],
                              env=env, stdout=open(work / "server.txt", "wb"), stderr=subprocess.STDOUT)
    servers.append(server)
    check(until(lambda: not port_free()), "a server starts")
    said = play()
    check("CLIENT_STATS" in said, "and people on this computer can join it", said)

    release(NEXT, new_pack[:len(new_pack) // 2])
    server_updates = "/download/v%s/game.pck" % NEXT["id"]
    said = version()
    check(said == OWN["id"], "a download that breaks off is not used (%s)" % said)

    asked.clear()
    release(NEXT, new_pack)
    check(until(lambda: server_updates in asked), "a server gets a new version by itself")
    began = time.time()
    check(until(lambda: home_file("%s.used" % NEXT["id"]) and not port_free()), "and is back with it (%.1f s)" % (time.time() - began))
    check(server.poll() is None, "without the program that was started going away")

    # Somebody with the old version joins, and is started again with the new one.
    before = logs().count("CLIENT_STATS")
    said = play("--build=" + OWN["id"])
    check("Starting again with that" in said, "somebody with an older version is told so", said)
    check(until(lambda: "CLIENT_STATS" in said or logs().count("CLIENT_STATS") > before), "and joins with the one the server has", logs())

    # Somebody else, who has only just got the game.
    friend = dict(env, HOME=str(work / "friend"), APPDATA=str(work / "friend"), LOCALAPPDATA=str(work / "friend"))
    (work / "friend").mkdir()
    said = play(where=friend)
    check("needs a password" in said, "the new version still asks for the password", said)
    said = play("--password=swordfish", where=friend)
    check("CLIENT_STATS" in said, "and lets in who knows it", said)

    said = version()
    check(said == NEXT["id"], "a start after that runs the new version (%s)" % said)
    said = version("--build=" + OWN["id"])
    check(said == OWN["id"], "and the old one can still be asked for (%s)" % said)
    offers.clear()
    said = version()
    check(said == NEXT["id"], "without an answer the newest it has is used (%s)" % said)

    server.kill()
    server.wait()
    check(until(port_free, 15), "a server ends with the program that started it")
    check("ERROR" not in logs(), "and there were no errors on the way")
    said = run("--server", "--help")
    check("dedicated server" in said, "and --help still says what there is", said)
except Exception as e:  # noqa: BLE001
    check(False, "nothing goes wrong (%r)" % e)
finally:
    for each in servers:
        if each.poll() is None:
            each.kill()
            each.wait()
    if failed:
        print("---- the server\n" + (work / "server.txt").read_text(encoding="utf-8", errors="replace") if (work / "server.txt").exists() else "")
        print("---- everything\n" + logs()[-6000:])
        print("---- asked for\n" + "\n".join(asked[-30:]))
    time.sleep(1.0)
    shutil.rmtree(work, ignore_errors=True)
print("%d failed" % failed)
sys.exit(1 if failed else 0)
