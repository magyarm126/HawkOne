
from pathlib import Path
import shutil
import sys
import time

# CHANGE THIS TO YOUR WOW FOREVER ADDONS DIRECTORY
WOW_ADDONS = Path(
    r"c:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns"
)

SOURCE = Path(__file__).parent / "addon"
TARGET = WOW_ADDONS / "HawkOne"


def sync():
    if not SOURCE.exists():
        print("ERROR: Source addon folder not found.")
        return

    if not WOW_ADDONS.exists():
        print(f"ERROR: WoW AddOns folder not found: {WOW_ADDONS}")
        return

    TARGET.mkdir(parents=True, exist_ok=True)

    for file in SOURCE.rglob("*"):
        if file.is_file():
            relative = file.relative_to(SOURCE)
            destination = TARGET / relative

            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(file, destination)

    print(f"[HawkOne] Synced successfully -> {TARGET}")


if __name__ == "__main__":
    if "--watch" in sys.argv:
        print("[HawkOne] Watching for changes...")

        last_state = None

        while True:
            state = tuple(
                sorted(
                    (str(f.relative_to(SOURCE)), f.stat().st_mtime_ns)
                    for f in SOURCE.rglob("*")
                    if f.is_file()
                )
            )

            if state != last_state:
                sync()
                last_state = state

            time.sleep(0.5)
    else:
        sync()
