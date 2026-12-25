# VoidPatcher

Players get one file, `VoidPatcher.exe`. They drop it into the folder of their own EverQuest (Rain of Fear 2)
client and run it. It downloads Voidforged's own files that are missing or out of date, then offers Play.

- **It does not supply EverQuest.** With a slimmed list (below), the player's own client files are only checked:
  anything missing or different is named in the window and listed in `VoidPatcher_check.txt`. In a folder without
  `eqgame.exe` it stops before writing anything.
- Only files that differ are downloaded. Each file is checked against its md5 before it replaces anything.
- Player settings (`eqclient.ini` and similar) are installed only when missing. Character UI files, logs,
  screenshots and `NMSLoot/` are never touched.
- Zone and model files from other clients that ours doesn't have (`stray` rules, such as a newer
  `nektulos.eqg`, which the game loads instead of our `nektulos.s3d`) are moved to `VoidPatcher_backup/`.
  Only the top folder is checked.
- It patches while EverQuest is running. A running `eqgame.exe` or DLL is renamed aside and replaced; a file
  the game holds open is downloaded and checked but left as `<file>.<md5>.voidtmp`, and the next patch with
  EverQuest closed puts it in place without downloading it again.
- The patcher updates itself first when a newer one is published.
- It runs on .NET Framework 4.8, which ships with Windows 10 and 11, so there is nothing else to install.
- Everything it does is written to `VoidPatcher.log` next to the exe. Ask players for that file when
  something goes wrong.

## Layout

| Path | What |
|---|---|
| `VoidPatcher/` | The patcher (C#, WinForms) |
| `build_manifest.py` | Builds `manifest.txt` and the object store from a tested client folder |
| `slim_manifest.py` | Turns a full list into one that ships only Voidforged's own files |
| `patch_rules.txt` | What gets shipped, excluded, installed only when missing, or moved aside as a stray |
| `publish_box.sh` | Uploads a publish folder to the patch host over ssh |

## How hosting works

The host needs plain static files and nothing else:

```
manifest.txt                 the file list (version, md5, size, path)
objects/<ab>/<abcdef...>     every file, stored under its md5
```

Files are stored by content, so a changed file always gets a new URL and no CDN can serve a stale
copy. Unchanged files are never uploaded twice. The patcher fetches `manifest.txt` with a cache-busting
query string.

The Docker setup serves them with the `patch` service in `docker/docker-compose.yml` (nginx, reading
`PATCH_DIR`, on `PATCH_PORT`, default 8088).

The patch server URL is built into the exe from `VoidPatcher/patch_url.txt`, one line such as
`http://<host>:8088/`. That file is kept out of git; an exe built without it asks for a `VoidPatcher.ini`.
A `VoidPatcher.ini` next to the exe overrides the URL, which is handy for testing:

```
url=http://127.0.0.1:8088/
```

## Releasing a patch

1. Update and test the reference client, the one client folder every release is built from.
2. Build the publish folder. Re-runs only hash and copy the files that changed:

   ```
   python build_manifest.py --client <reference client> --out <publish folder> ^
       --version 2026.10.28.1 --eqhost <login server host>:5999 ^
       --patcher VoidPatcher\bin\Release\net48\VoidPatcher.exe ^
       --message "Welcome to the Voidforged test."
   ```

   - `--eqhost` writes `eqhost.txt` for players, so it does not matter what the reference client has.
   - `--patcher` publishes a self-update. Leave it out to keep the current patcher.
   - `--message` lines show at the top of the patcher window. You can pass it more than once.
   - Every publish carries a short, generic summary of what changed, one `--message` per line:

     ```
     --message "Welcome to Voidforged." ^
     --message "Patch 2026.11.15.1:" ^
     --message " - Updated spell data" ^
     --message " - New item and ability text"
     ```

     Say what kind of thing changed, never how it works: no numbers, formulas, hidden mechanics or
     unannounced content.

3. Upload `objects/` first and `manifest.txt` last, so players never get a list naming files the host
   does not have yet. `publish_box.sh` does that over ssh (from Git Bash on Windows) and only sends new
   objects:

   ```
   SSH_KEY=<key file> ./publish_box.sh <publish folder> <user>@<host> <PATCH_DIR>
   ```

To retire a file the client used to ship, add `delete <path>` to `patch_rules.txt` and rebuild.

The stray check trusts the reference client: a zone file missing from it gets moved aside on every
player's PC. Keep the reference complete.

## Shipping only our own files

`slim_manifest.py slim <manifest.txt> <base.tsv> <out>` rewrites a full list (VoidPatcher 1.6.0 or later):

- `F` lines that are still the untouched client file become `V` lines: checked, never downloaded. A client file we
  changed has a different md5, so it stays an `F` line and ships.
- `S` lines become `T` lines. Older patchers skip `V` and `T` alike, so none can mistake a player's zone files for
  strays and move them aside. Never publish a shortened list that still has `S` lines.

`base.tsv` is the list of untouched client files (`make-base`); it stays out of git. After publishing a slim list, take
the objects it no longer needs off the host (`slim_manifest.py orphans`), or they can still be fetched directly.
Publish the new patcher in the same patch: it updates itself before it does anything else.

## Building the patcher

```
dotnet build VoidPatcher -c Release
```

The exe lands in `VoidPatcher\bin\Release\net48\VoidPatcher.exe`. It is a single file with no DLLs.

For a scripted run, or for testing, `VoidPatcher.exe --nogui` patches without a window and exits 0 on
success. Add `--verify` to ignore the hash cache and recheck every file.
