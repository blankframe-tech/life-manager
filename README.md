# Life Manager

**Your money, dues, tasks and notes in one private app that works offline.**

Life Manager is for people who want to track their spending and to-dos without handing them to a company. Your data stays on your phone, and you can carry it in one encrypted file that only your passphrase opens. No account needed. Amounts are in taka (৳), and it has a proper *Dena Paona* ledger for who owes whom.

<p>
  <img src="docs/screenshots/home.png" width="24%" alt="Home screen with a greeting and a summary card for each module">
  <img src="docs/screenshots/budget.png" width="24%" alt="Monthly budget split into needs, savings and wants">
  <img src="docs/screenshots/home-dark.png" width="24%" alt="Home screen in dark mode">
  <img src="docs/screenshots/budget-dark.png" width="24%" alt="Monthly budget in dark mode">
</p>

| Module | What it does |
|---|---|
| **Transactions** | Logs what you spend and earn, with weekly totals by category |
| **Budget** | Splits your monthly income into needs, savings and wants |
| **Dealings** | Tracks who you owe, who owes you, and where that leaves you |
| **Tasks** | To-dos with due dates, grouped by type |
| **Notes** | Quick notes you can search |
| **Buy** | A shopping list split into must-haves and a wishlist |
| **Dreams** | Long-term wishes, with no deadlines |

It's a Flutter app for iOS and Android, and it also runs in the browser. It isn't in the app stores yet, so for now you build it yourself:

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run        # no keys or accounts needed
```

## Contribute

New contributors are welcome, and most starter issues need no phone or simulator.

- **Start here:** [good first issues](https://github.com/blankframe-tech/life-manager/issues?q=is%3Aissue%20state%3Aopen%20label%3A%22good%20first%20issue%22). Each one names the file to change and how to test it.
- **Something bigger:** [help wanted](https://github.com/blankframe-tech/life-manager/issues?q=is%3Aissue%20state%3Aopen%20label%3A%22help%20wanted%22).
- **Speak Bangla?** Help us [translate the app](https://github.com/blankframe-tech/life-manager/issues/5).

Comment on an issue to claim it, then read [CONTRIBUTING.md](CONTRIBUTING.md). AI coding tools are fine, as long as you've tested the change.

## V2 (branch `main`)

- **Modules.** Every feature lives in `lib/modules/<name>/` behind one
  `LifeModule` contract, and `lib/app_modules.dart` lists the enabled modules
  in order, plus the bottom-nav slots. Remove, add or reorder features there:
  see [docs/MODULES.md](docs/MODULES.md). V2 adds a **Notes** module, and
  Buy and Dreams are separate modules again (both are config entries).
- **Local by default.** `kCloudSyncEnabled = false` in `lib/app_modules.dart`
  turns off Supabase sign-in and sync, even when keys are passed. The sync
  code below is unchanged; flip the flag to use it.
- **Encrypted vault.** Settings → Data & Vault keeps all data in one file,
  `LifeManager.lmvault`, in Files › On My iPhone › Life Manager (copy it to
  iCloud Drive or AirDrop it like any file). It is AES-256-GCM under a
  PBKDF2-SHA256 key (600,000 rounds) from your passphrase, and it auto-saves
  after every change while unlocked. "Remember on this phone" keeps the
  passphrase in the Keychain so the vault unlocks at launch. Opening a vault
  (picker, or tapping a `.lmvault` in Files / AirDrop) merges it with
  last-write-wins, like sync. A received file's passphrase only opens that
  file: if your own vault is locked you unlock it first, and if you have none
  you set one up first. Files over 64 MB are refused. Delete all data also
  deletes the vault file and forgets the remembered passphrase. A lost
  passphrase can't be recovered; "Forgot passphrase?" starts a new vault from
  the data on the phone and keeps the old file under a dated name. On Android
  the file is inside the app: "Share vault file" is how a copy leaves the
  phone. The format
  is written for a future browser version using WebCrypto only:
  [docs/VAULT_FORMAT.md](docs/VAULT_FORMAT.md), code in `lib/vault/`.
- **Web.** The same UI runs in Safari, Firefox and Chrome as static files:
  open your `.lmvault`, type the passphrase, edit, Sync. Decryption happens
  in the browser and nothing is stored on a server or in the browser. Build,
  hosting, threat model and guardrails: [docs/WEB.md](docs/WEB.md).
- **Where data lives on iOS.** The Isar DB is in Library/Application Support
  (excluded from backups, marked at launch and whenever the app goes to the
  background; moved there from Documents on first V2 launch). Documents,
  which Files shows, holds only the encrypted vault. Salary and name are in
  the Keychain (this device only), not in backed-up preferences.
- **Design.** Warm cream and forest green, light and dark palettes, bundled
  DM Sans + Newsreader fonts (SIL OFL, in `assets/fonts/`). Home has a
  greeting, quick tiles and module cards, and each module has an intro page.
- **Check:** `scripts/check.sh`.

## Architecture

```
        Flutter UI  (Riverpod — reactive, iOS-first Cupertino styling)
               │  watches Isar streams (instant)
               ▼
        Isar (isar_community)  ──►  SyncService  ──►  Supabase (Postgres + Realtime)
        on-device, source of truth   push pending      cloud mirror, one `items` table
                                      pull realtime      last-write-wins on updated_at
```

- **Local DB:** `isar_community` (maintained fork of Isar — the official
  `isar` 3.1.0 ships a 2023-era analyzer that can't parse Dart 3.12; the fork is
  a drop-in with the same API).
- **Cloud:** Supabase — a single `items` table backs every screen. Deletes
  are soft (tombstones) so they propagate. A tombstone keeps only `uuid`,
  `kind`, `updated_at` and `is_deleted`; the title, note, amount and other
  content are cleared, and earlier activity-log entries for it lose their
  title. Conflicts resolve last-write-wins on `updated_at`.
- **State:** Riverpod. Each screen is a filtered stream over the one collection.
- **Offline:** with no Supabase keys the app is a fully working local tracker;
  add keys later and it starts syncing.

- **Backup:** Settings → Data exports everything to a JSON file via the share
  sheet, and imports one back. Import merges (never deletes) using the same
  last-write-wins rule as sync. The same screen has a full reset that clears
  local + cloud and signs out (needs `supabase/allow_history_delete.sql`).

Key files: `lib/models/item.dart` (unified record + JSON mapping),
`lib/services/sync_service.dart` (the sync engine), `lib/providers/providers.dart`,
`lib/data/seed_loader.dart` (one-time first-launch import),
`lib/services/backup_service.dart` (export/import), `lib/screens/*`.

## Run it

```bash
flutter pub get
dart run build_runner build            # generates lib/models/item.g.dart
flutter run                            # local-only (no cloud) — works out of the box
```

Cloud sync is off by default, even with keys. To enable it, set
`kCloudSyncEnabled = true` in `lib/app_modules.dart`, do the Supabase setup
below, put your keys in a `.env` file (kept out of source) and use the launch
script, which reads `.env` and passes the keys to Flutter:

```bash
cp .env.example .env      # then fill in SUPABASE_URL and SUPABASE_ANON_KEY
./run.ps1                 # Windows
./run.sh                  # macOS / Linux   (pass -d <device> to target one)
```

Get the two values from the Supabase dashboard → **Project Settings → API**:
`SUPABASE_URL` = the *Project URL*, `SUPABASE_ANON_KEY` = the *anon public* key.
(The database password is **not** used by the client app.) You can also skip
`.env` and pass `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`
directly. With no keys, or with `kCloudSyncEnabled` left off, the app runs fully
offline (local-only).

### Supabase setup (once)

1. Create a project at supabase.com.
2. **SQL Editor → New query →** paste [`supabase/schema.sql`](supabase/schema.sql) → **Run.**
   This creates the `items` and `history_events` tables, indexes, realtime, and
   owner-only access policies.
3. Realtime is enabled by the schema (`alter publication ... add table items`).
   If a second device doesn't update live, check **Database → Replication** and
   confirm `items` is in the `supabase_realtime` publication.
4. Set up Google Sign-In (sync needs a signed-in user) and add
   `GOOGLE_SERVER_CLIENT_ID` to `.env`: see "Auth setup" in
   [`HANDOFF.md`](HANDOFF.md).

### Seeding your own data (optional)

On first launch the app imports `assets/seed/seed.json` if present. That file is
**git-ignored** (it holds personal data). A fake [`seed.example.json`](assets/seed/seed.example.json)
is committed to show the shape — copy it to `seed.json` and edit. The seed runs
once (guarded by a marker) and uses deterministic IDs, so it never duplicates.
Never host a web build made while `seed.json` exists: build the web app with
`scripts/build_web.sh`, which refuses to run until the file is moved out.

## Shipping to real devices

- **iOS (needs a Mac + Xcode):** `cd ios && pod install`. The [`Podfile`](ios/Podfile)
  already pins `platform :ios, '13.0'` (Isar needs iOS 13+). Open
  `ios/Runner.xcworkspace`, select **Runner → Signing & Capabilities**, tick
  **Automatically manage signing**, and pick your Apple ID team. Then run.
- **Check it on the iPhone:** `scripts/device_test.sh` installs the app and walks you
  through a vault round trip ([docs/DEVICE_TEST.md](docs/DEVICE_TEST.md)).
- **Android:** `minSdk` is set to **33 (Android 13)** in
  `android/app/build.gradle.kts`.

## Who can read the cloud copy

Only its owner. `supabase/schema.sql` turns on row-level security with policies
scoped to `user_id = auth.uid()`, so the anon key alone reads and writes
nothing. A project created with an older, permissive version of that file needs
`supabase/migrate_auth_and_history.sql` once. To limit who can create an account
at all, run `supabase/restrict_signups.sql`.

## Tests

```bash
flutter test          # requires a Dart SDK whose install path has no spaces
```

CI runs `scripts/check.sh` (identifier guard, codegen, `flutter analyze`, `flutter test`) on every pull request and push to `main` (`.github/workflows/check.yml`).

> Note: on Windows, if your user profile path contains a space (e.g.
> `C:\Users\First Last\`), `flutter test` currently fails while building the
> Apple-only `objective_c` native-asset hook (an upstream Dart bug — the SDK
> path is passed to the shell unquoted). The pure-logic tests
> (`test/format_test.dart`, `test/model_test.dart`) still pass on any machine or
> CI without a space in the path.
