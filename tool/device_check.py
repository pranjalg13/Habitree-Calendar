"""Walks through the real app on a connected emulator that allows root.

    python3 tool/device_check.py app.apk pictures/

Covers what the Flutter tests cannot: the Android build, saved data after the app is
killed, booked reminders, a notification at its time, and the home screen widget.
"""
import pathlib, re, subprocess, sys, time
import xml.etree.ElementTree as ET

APP = "io.github.pranjalg13.habitree"
app_apk, out = sys.argv[1], pathlib.Path(sys.argv[2])
out.mkdir(parents=True, exist_ok=True)
failures = []


def adb(*args, binary=False):
    r = subprocess.run(["adb", *args], capture_output=True, timeout=120)
    return r.stdout if binary else r.stdout.decode(errors="replace")


def shell(command):
    return adb("shell", command)


def nodes():
    for _ in range(5):
        shell("uiautomator dump /sdcard/ui.xml")
        text = adb("exec-out", "cat", "/sdcard/ui.xml")
        try:
            return list(ET.fromstring(text[text.index("<?xml"):]).iter("node"))
        except (ValueError, ET.ParseError):
            time.sleep(1)
    return []


def find(pattern):
    for n in nodes():
        words = f"{n.get('text')} {n.get('content-desc')} {n.get('hint') or ''}"
        if re.search(pattern, words):
            return n


def wait(pattern, seconds=40):
    end = time.time() + seconds
    while time.time() < end:
        n = find(pattern)
        if n is not None:
            return n
        time.sleep(1)


def tap(pattern, seconds=40):
    n = wait(pattern, seconds)
    if n is None:
        check(f"find '{pattern}'", False)
        return
    x1, y1, x2, y2 = map(int, re.findall(r"\d+", n.get("bounds")))
    shell(f"input tap {(x1 + x2) // 2} {(y1 + y2) // 2}")
    time.sleep(1.5)


def picture(name):
    (out / f"{name}.png").write_bytes(adb("exec-out", "screencap", "-p", binary=True))


def check(what, ok, more=""):
    print(("PASS " if ok else "FAIL ") + what, more, flush=True)
    if not ok:
        failures.append(what)
        seen = [f"{n.get('text')} {n.get('content-desc')}".strip() for n in nodes()]
        print("     on screen:", [words for words in seen if words][:40], flush=True)
        picture(f"failed-{len(failures)}")


def launch():
    shell(f"am start -W -n {APP}/.MainActivity")


adb("root")
time.sleep(3)
adb("wait-for-device")
shell("settings put global auto_time 0; settings put global window_animation_scale 0")
shell("settings put system time_12_24 24")
shell("cmd date 2>/dev/null; date 122809002026.00")
print("Installed:", adb("install", "-r", app_apk).strip())
launch()

check("first screen opens", wait("Plant my seed", 90) is not None)
picture("1-welcome")
tap("Plant my seed")
tap("^ *Next")
tap("Meditate")
tap("^ *Next")
picture("2-reminders")
tap("Allow reminders")
tap("^Allow *$")  # The button, not the question above it.
check("asks for exact times", wait("Should reminders come right at") is not None)
picture("2b-exact-times")
tap("Allow exact times")
check("Android's page for exact times opens", wait("(?i)alarms (&|and) reminders") is not None)
picture("2c-android-page")
shell("input keyevent BACK")  # Left off, because a later check needs it off.
tap("Keep it on this phone")
check("Today opens", wait("0 of 1 habits") is not None)
if failures:
    # Whatever tells a broken app from a broken emulator.
    print(shell("dumpsys window | grep -E 'mCurrentFocus|mFocusedApp'"), shell(f"pidof {APP}"))
    print(shell("dumpsys activity processes | grep -iE 'notResponding|crashing' | head"))
    print(shell("logcat -d -b crash | tail -40"))
    print(shell(f"logcat -d --pid=$(pidof {APP}) | tail -80"))
    print(shell("logcat -d -s ActivityManager:W ActivityTaskManager:I | tail -30"))
    print(shell("cat /proc/loadavg /proc/meminfo | head -4"))
    sys.exit("The rest needs a finished first start.")
picture("3-today")


def app_audio():
    """The app's tracks that Android's mixer is playing. The list in "dumpsys audio" is no
    use here, because it misses players that are started by setting their speed."""
    pid = shell(f"pidof {APP}").strip()
    tracks = shell("dumpsys media.audio_flinger").splitlines()
    return [x.strip() for x in tracks if pid and re.search(rf"\byes\s+{pid}\b", x)]


time.sleep(3)
check("nothing plays by itself on Today", not app_audio(), app_audio()[:1])
first = adb("exec-out", "screencap", binary=True)
time.sleep(1)
check("the scene moves", first != adb("exec-out", "screencap", binary=True))
raw = adb("exec-out", "screencap", binary=True)
width, height = (int.from_bytes(raw[i : i + 4], "little") for i in (0, 4))
start = len(raw) - width * height * 4  # The size of the header differs between versions.


def pixel(x, y):
    return raw[start + (y * width + x) * 4 :][:3].hex()


bars = [pixel(width // 2, 4), pixel(width // 2, 160), pixel(20, height - 4), pixel(20, height - 90)]
# The sky at the top. Lower down a cloud may be drifting by.
check("the app fills the space behind Android's bars", bars[0] == "d9eae4" and bars[2] == bars[3], bars)
shell("input keyevent HOME")

time.sleep(3)
launch()
check("and the app comes back", wait("0 of 1 habits") is not None)
time.sleep(4)
alarms = shell("dumpsys alarm").count(f"{APP}/com.dexterous")
check("reminders are booked with Android", alarms > 0, f"{alarms} mentions")


def heard(pattern):
    """Taps something and says whether one of the app's tracks starts to sound right after.
    Its own tap, because the usual one waits longer than a note lasts."""
    x1, y1, x2, y2 = map(int, re.findall(r"\d+", wait(pattern).get("bounds")))
    before = {x.split()[0] for x in app_audio()}
    shell(f"input tap {(x1 + x2) // 2} {(y1 + y2) // 2}")
    new = set()
    for _ in range(8):
        new |= {x.split()[0] for x in app_audio()} - before
    print(f"     tracks before {before}, new {new}")
    return bool(new)


check("tapping the tree is heard", heard("^ *Your tree"))
time.sleep(3)
check("a tick is heard", heard("Meditate"))
time.sleep(3)
shell("cmd notification set_dnd priority")
time.sleep(3)
check("Do Not Disturb is on", shell("settings get global zen_mode").strip() == "1")
check("tapping the tree is heard during Do Not Disturb", heard("^ *Your tree"))
shell("cmd notification set_dnd none")
time.sleep(3)
check("a Do Not Disturb that blocks everything also quiets the tree", not heard("^ *Your tree"))
tap("^ *Your tree")
check("and the app says why", wait("Do Not Disturb is blocking") is not None)
shell("cmd notification set_dnd off")
time.sleep(4)
check("ticking works", wait("1 of 1 habits") is not None)
picture("4-ticked")
shell(f"am force-stop {APP}")
launch()
check("the tick is kept after the app is killed", wait("1 of 1 habits") is not None)

tap("Settings")
time.sleep(1)
shell("input swipe 500 1500 500 500 400")
tap("Show habit names on the widget")
picture("5-settings")
time.sleep(3)

tap("Add the widget to the home screen")
picture("6-add-widget")
tap("(?i)^add( to home screen| automatically)? *$")
time.sleep(4)
shell("input keyevent HOME")
time.sleep(3)
# A small widget writes "1/1", a larger one "1 of 1 done".
if wait("1(/| of )1", 10) is None:
    shell("input swipe 900 1200 150 1200 200")  # Launchers may put it on the next page.
check("the widget shows today", wait("1(/| of )1", 15) is not None)
picture("7-widget")

if wait("Meditate", 5) is not None:
    tap("Meditate")
    check("unticking on the widget works", wait("0(/| of )1", 60) is not None)
    picture("8-widget-unticked")
    launch()
    tap("Today")  # It was left on Settings.
    check("the app sees the change from the widget", wait("0 of 1 habits") is not None)
else:
    print("SKIP ticking on the widget: this launcher made it too small for habit rows")
    launch()
    tap("Today")
    tap("Meditate")

shell("input keyevent HOME")
time.sleep(4)
# Without the exact time permission Android may deliver up to an hour late.
shell("date 122908012026.00")
shell("am broadcast -a android.intent.action.TIME_SET")
time.sleep(20)
check("the widget moves to the new day", wait("0(/| of )1", 30) is not None)
picture("9-widget-next-day")
notes = shell("dumpsys notification --noredact")
check("the 07:00 reminder arrives within the hour", APP in notes and "Time for a habit" in notes)
check("and does not name the habit", "Meditate" not in notes)
shell("cmd statusbar expand-notifications")
time.sleep(2)
picture("10-notification")
shell("cmd statusbar collapse")

shell(f"appops set {APP} SCHEDULE_EXACT_ALARM allow")
launch()
time.sleep(6)
picture("11-next-day")
shell("input keyevent HOME")
shell("date 123006592026.30")
time.sleep(15)  # Yesterday evening's reminder is overdue now, so let it pass first.
shell("logcat -b events -c")
time.sleep(45)
events = [e for e in shell("logcat -d -b events -s notification_enqueue").splitlines() if APP in e]
check("with permission, it arrives on the minute", bool(events), shell("date").strip())

crashes = shell("logcat -d -b crash")
check("nothing crashed", APP not in crashes, crashes[-1500:] if APP in crashes else "")
print(shell("logcat -d -s flutter:*")[-3000:])
print(f"\n{len(failures)} failed" if failures else "\nAll passed")
sys.exit(1 if failures else 0)
