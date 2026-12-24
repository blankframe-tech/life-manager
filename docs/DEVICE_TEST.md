# Vault round trip on an iPhone

Checks what tests on a Mac can't: signing, opening a `.lmvault` from AirDrop,
the vault in the Files app, and the Keychain. About 5 minutes of your time,
plus the build (a few minutes the first time). It uses one made-up note.

**Before you start**

- [ ] iPhone connected by cable, unlocked, and Developer Mode on
      (Settings › Privacy & Security).
- [ ] AirDrop on, on both the iPhone and the Mac.
- [ ] `jq` on the Mac (`jq --version`). Recent macOS has it; otherwise
      `brew install jq`.
- [ ] Best on a phone without your own Life Manager data. If the app is already
      there, its data stays, the test note is added to it, and the vault you send
      back holds everything in the app (encrypted; the Mac script opens it in
      memory and prints only the result).
- [ ] On a fresh install the app also shows made-up sample items ("Lunch at
      office", "Meet Jane 31 July"). That is expected; leave them.

**Run** `scripts/device_test.sh`. With more than one phone, add the name:
`scripts/device_test.sh "My iPhone"`. When the app is installed, the script
prints the steps below and shows the test file in Finder.

## On the phone

1. AirDrop DeviceTest.lmvault from Finder to the iPhone. Open it with Life
   Manager.
2. First sheet: this is the phone's own vault. Set it up with a new passphrase
   of at least 10 characters (or unlock it, if it exists), and turn on
   "Remember on this iPhone".
3. Second sheet, "Open vault": type the passphrase of the sent file, shown
   above. You should see "Imported: 1 added".
4. Notes: open the test note, add " ok" to the end of its title, and tap
   "Save changes".
5. Settings › Data & Vault: it says "Vault unlocked · auto-saves", and
   "Last saved" shows the current time.
6. Files app › On My iPhone › Life Manager: hold LifeManager.lmvault, then
   Share › AirDrop to this Mac.

## Afterwards

- [ ] Swipe Life Manager away and open it again. Settings › Data & Vault still
      says "Vault unlocked" without asking (the Keychain works).
- [ ] Delete the test note. If this was a throwaway setup, use Settings ›
      Delete all data instead.
- [ ] Delete `LifeManager.lmvault` from the Mac's Downloads.

## If it doesn't install

- **Signing or team error:** open `ios/Runner.xcworkspace`, Runner › Signing &
  Capabilities, and pick your Apple ID team. Don't commit that change.
- **"Untrusted Developer" on the phone:** Settings › General › VPN & Device
  Management, and trust your Apple ID.
- **The app stopped opening after a week:** free Apple ID signing lasts 7 days.
  Run the script again; the data stays.
- Don't delete the app to fix an install: that deletes its data.

Not covered: editing the vault in the browser ([WEB.md](WEB.md)).
