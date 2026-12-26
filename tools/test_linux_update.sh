#!/usr/bin/env bash
# Builds two versions for Linux and lets the older one replace itself with the newer one, start to finish.
# Usage: tools/test_linux_update.sh GODOT     (in a checkout of its own, it changes project.godot)
set -euo pipefail
godot=$1
work=$(mktemp -d)
saves="$work/data/godot/app_userdata/Scrapforge"
game="$work/game/Scrapforge.x86_64"
mkdir -p "$work/game" "$work/new" "$work/files" "$saves"
printf '[progress]\n\nscrap=1234\n' > "$saves/progress.cfg"

build() { # version, target
  sed -i "s/^config\/version=.*/config\/version=\"$1\"/" project.godot
  "$godot" --headless --path . --export-release 'Linux/X11' "$2"
}
build 9.9.9 "$work/new/Scrapforge.x86_64"
sed -i 's/^name="Linux\/X11"/&\ncustom_features="update_test"/' export_presets.cfg
build 9.9.8 "$game"
chmod +x "$game"
(cd "$work/new" && zip -q1 "$work/files/Scrapforge-linux-x86_64.zip" ./*)
if cmp -s "$game" "$work/new/Scrapforge.x86_64" && cmp -s "$work/game/Scrapforge.pck" "$work/new/Scrapforge.pck"; then
  echo 'The two versions are the same, that proves nothing'; exit 1
fi

python3 tools/update_server.py "$work/files" v9.9.9 > "$work/server.log" 2>&1 &
server=$!
trap 'kill "$server" 2> /dev/null || true; pkill -f "$work" || true' EXIT
for _ in $(seq 60); do grep -q ready "$work/server.log" && break; sleep 0.5; done
# A data folder of its own, for the game and for everything it starts.
XDG_DATA_HOME="$work/data" "$game" -- --update-server=http://127.0.0.1:8123 > "$work/game.log" 2>&1 &
old=$!

running() { # is the program at its old place running, but as another process than before?
  for exe in /proc/[0-9]*/exe; do
    pid=${exe#/proc/}; pid=${pid%/exe}
    [ "$pid" != "$old" ] && [ "$(readlink "$exe" 2> /dev/null)" = "$game" ] && return 0
  done
  return 1
}
for _ in $(seq 240); do
  if running && [ ! -e "$saves/update" ] && [ ! -e "$game.alt" ]; then done=1; break; fi
  sleep 1
done
ls -la "$work/game" "$saves"
tail -n 5 "$work/server.log"
fail() { echo "::error::$1"; tail -n 40 "$work/game.log"; tail -n 40 "$saves"/logs/*.log || true; exit 1; }
[ -n "${done:-}" ] || fail 'The new version did not start or did not clean up'
cmp "$work/new/Scrapforge.pck" "$work/game/Scrapforge.pck" || fail 'The game is not the new version'
[ -x "$game" ] || fail 'The program may not be run'
[ "$(find "$work/game" -type f | wc -l)" = 2 ] || fail 'Files were left behind'
grep -q 'scrap=1234' "$saves/progress.cfg" || fail 'The save game is gone'
echo 'The update went through.'
