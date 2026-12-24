#!/usr/bin/env bash
# Vault round trip on a real iPhone: installs the app, makes a vault with one
# test note to AirDrop to the phone, and checks the edited note comes back.
# Steps for the person: docs/DEVICE_TEST.md
# Usage: scripts/device_test.sh [device name or id]
set -euo pipefail
cd "$(dirname "$0")/.."

if [ -e assets/seed/seed.json ]; then
  echo "assets/seed/seed.json exists and would be installed on the phone." >&2
  echo "This test uses no real data: move it out of assets/seed/ first." >&2
  exit 1
fi

# Without an iPhone, `flutter run` would pick Chrome or macOS and the steps below
# would be printed as if the app were on the phone.
echo "Looking for the iPhone..."
devices=$(flutter devices --machine)
phones=$(jq -r --arg want "${1:-}" '($want | ascii_downcase) as $w | .[]
  | select(.targetPlatform == "ios" and (.emulator | not))
  | select([.id, .name] | any(ascii_downcase | startswith($w)))
  | "\(.id)\t\(.name)"' <<<"$devices")
if [ -z "$phones" ]; then
  echo "No iPhone${1:+ called \"$1\"} found. Connect it by cable, unlock it, tap Trust," >&2
  echo "turn on Developer Mode, then check that \`flutter devices\` lists it." >&2
  exit 1
fi
if [ "$(wc -l <<<"$phones")" -gt 1 ]; then
  echo "More than one iPhone found. Run this again with the id of one of them:" >&2
  echo "$phones" >&2
  exit 1
fi
phone=${phones%%$'\t'*}

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
sent="$work/DeviceTest.lmvault"
export DEVICE_TEST_TITLE="Device test $(date +%H%M)"
passphrase='sent from the mac'

mac_side() { # <make|check> <file> <passphrase>
  DEVICE_TEST_STEP=$1 DEVICE_TEST_FILE=$2 DEVICE_TEST_PASSPHRASE=$3 \
    flutter test test/vault/device_round_trip_test.dart >"$work/log" 2>&1
}

echo "Making the test vault..."
flutter pub get >/dev/null
mac_side make "$sent" "$passphrase" || { cat "$work/log" >&2; exit 1; }

# `flutter run` installs over the old copy and keeps its data. `flutter install`,
# `flutter drive` and `flutter test integration_test` uninstall the app first or
# afterwards, which deletes the data on the phone: don't use them here.
echo "Building and installing on ${phones#*$'\t'} (a few minutes the first time)..."
flutter run --release --no-resident -d "$phone" || {
  echo "Not installed. See \"If it doesn't install\" in docs/DEVICE_TEST.md." >&2
  exit 1
}

echo
echo "Test note:                      $DEVICE_TEST_TITLE"
echo "Passphrase of the sent file:    $passphrase"
awk '/^## /{p = /^## On the phone/; next} p' docs/DEVICE_TEST.md
open -R "$sent"

while :; do
  read -r -p "Press Enter when LifeManager.lmvault is in this Mac's Downloads: "
  # -newercm: arrived after the test vault was made, whatever date it carries.
  back=$(find "$HOME/Downloads" -maxdepth 1 -name 'LifeManager*.lmvault' \
    -newercm "$sent" -print0 | xargs -0 ls -t | head -n 1)
  if [ -z "$back" ]; then
    echo "No new LifeManager*.lmvault in Downloads yet."
    continue
  fi
  read -r -s -p "Passphrase of the phone's own vault (not saved): " own
  echo
  echo "Checking $(basename "$back")..."
  if mac_side check "$back" "$own"; then break; fi
  problem=$(sed -n 's/^ *Problem: //p' "$work/log" | head -n 1)
  if [ -n "$problem" ]; then echo "$problem" >&2; else cat "$work/log" >&2; fi
  echo "Fix that and try again, or press Ctrl-C to stop."
done

echo
echo "PASS $(date +%F): the note went to the phone, was edited there and came back."
echo "Last: do \"Afterwards\" in docs/DEVICE_TEST.md (reopen the app, clean up)."
