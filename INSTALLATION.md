# Installation

FZmac consists of two apps:

| App | Bundle ID | Purpose |
|-----|-----------|---------|
| **FZ Zone Editor** | `local.fzmac.zoneeditor` | Create profiles and zones, and assign monitors |
| **FZ Window Manager** | `local.fzmac.windowmanager` | Menu-bar app that shows the zone overlay while you drag a window and snaps it on release |

Both apps use `~/.config/fzmac/config.json`. Requirements: Apple Silicon Mac, macOS 26 or newer.

## 1. Install

From a source checkout (after `scripts/build.sh`, see BUILDING.md):

```bash
scripts/install.sh
```

From a release zip (`FZmac-<version>-<build>.zip`):

1. Check that the zip is one you built yourself: `shasum -a 256 -c FZmac-….zip.sha256`.
2. Unzip it, open Terminal in the extracted folder and run `./install.sh`.

The apps are copied to **`~/Applications/`**. Keep them there. macOS ties privacy permissions to
the app's location, bundle ID and signature.

## 2. First launch and Gatekeeper

The apps are not notarized (there is no paid Apple Developer membership, by design).

- **Built on this Mac:** the apps are not quarantined and usually start normally.
- **Copied from the other Mac (zip via AirDrop, USB or download):** macOS may block the first launch.
  1. Double-click the app and close the warning dialog.
  2. Open **System Settings → Privacy & Security** and scroll to *Security*.
  3. Next to "FZ … was blocked", click **Open Anyway** and confirm with your password.
  4. Do this once for each app.

Only do this for builds you made and verified yourself. Never disable Gatekeeper or System
Integrity Protection globally.

## 3. Grant the Accessibility permission (Window Manager only)

1. Start **FZ Window Manager**. An icon appears in the menu bar (no Dock icon) and a dialog explains the permission.
2. Click **Open System Settings**. Go to **Privacy & Security → Accessibility** and turn on **FZ Window Manager**.
   If it is not listed, add it with **+** from `~/Applications`.
3. Snapping starts automatically within about 2 seconds. No restart is needed.
   The menu shows "Snapping active".

Input Monitoring is **not** required: only mouse events are observed, and modifier keys are read from them.
The Zone Editor needs no permission.

Grant the permission separately on each Mac.

## 4. Stable signing identity (recommended)

Without it, builds are *ad-hoc* signed. macOS then treats every rebuild as a new app, and the
Accessibility switch has to be turned off and on again (or the app removed and re-added) after each
update.

To keep permissions across updates, create a local self-signed code-signing certificate **once per Mac**:

```bash
scripts/create-signing-identity.sh
```

The script asks for your login password to trust the certificate for code signing. After that,
`scripts/build.sh` signs with "FZmac Local Signing" automatically.

- **Same identity on both Macs (optional):** export the identity from Keychain Access
  (*My Certificates → FZmac Local Signing → Export*, as a password-protected `.p12`), copy it to the
  other Mac securely and import it there. Then a zip built on one Mac keeps its permissions when you
  update the other Mac. Treat the `.p12` like a password.
- **Separate identities:** each Mac signs its own builds. Apps built on Mac A need a one-time
  re-grant on Mac B.

### Troubleshooting: "switch is on, but the app says the permission is missing"

This happens after rebuilding an **ad-hoc signed** app. The list still shows the entry of the old build,
but it does not apply to the new one. Fix it in any of these ways (each removes only the stale entry):

- In the Window Manager menu, choose **Reset Accessibility Entry…** (also offered in the start-up alert),
  then enable the switch again;
- or run `tccutil reset Accessibility local.fzmac.windowmanager`, restart the app and enable the switch;
- or remove the entry with **−** in System Settings and add the app again with **+**.

`scripts/install.sh` does the reset automatically when it installs an ad-hoc signed build. The Window
Manager menu shows the current signature ("Signature: ad-hoc" or the certificate name).

After installing an update, open the Window Manager menu. If it shows "⚠︎ Accessibility permission
missing", re-enable the switch in System Settings (remove the old entry with **−** if the switch is
already on but has no effect).

## 5. Work MacBook (managed devices)

Run `scripts/preflight.sh` first. It is read-only and reports MDM enrollment, Gatekeeper, the toolchain
and the signing identity.

If the device is MDM-managed, company policy may block self-built apps, "Open Anyway" or the
Accessibility permission. **Do not work around such policies.** If something is blocked, the IT
department has to approve:
- running the locally built apps `local.fzmac.windowmanager` / `local.fzmac.zoneeditor`, and
- the Accessibility permission for `local.fzmac.windowmanager` (via a PPPC profile).

## 6. Launch at login

In the Window Manager menu, enable **Launch at Login**. If macOS refuses, add the app manually under
System Settings → General → Login Items.

## 7. Move the configuration between Macs

In the Zone Editor, use **Export…** on Mac A and **Import…** on Mac B, then **Save**. Monitors that are
not connected on Mac B appear under "Known Monitors (not connected)". You can re-assign them to a
profile or remove them. Connected monitors keep their profiles if their identity matches.

Afterwards, choose **Reload Configuration** in the Window Manager menu. Changes are applied only on
reload, never automatically.

## Uninstall

Quit the Window Manager. Delete both apps from `~/Applications`, delete `~/.config/fzmac/`, and remove
the Accessibility entry in System Settings. If you created the certificate, delete "FZmac Local
Signing" in Keychain Access.
