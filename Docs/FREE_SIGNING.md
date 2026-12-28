# Free Apple ID signing

This is the personal-team path for a Mac and your own iPhone. It does not use the paid Apple Developer Program. You reinstall or re-sign every 7 days.

The default Mobile Dive build embeds a packet-tunnel Network Extension. A free personal team cannot provision `com.apple.developer.networking.networkextension`, so Xcode refuses to sign that project. The free-signing variant leaves the paid project alone and builds an app with no Network Extension. Phone control still needs `10.7.0.1` to return to this iPhone, so a separate loopback VPN app supplies that route.

## What still works

- ChatGPT / Skydive, OpenRouter, and the on-device Local model
- Pairing, Developer Mode, checksum-pinned downloads, and device-only Keychain storage
- Control Center widget, if Xcode can sign the widget identifier

## What this build does not do

- It does not start Mobile Dive Local. Connect the helper VPN yourself and leave it on during setup and calls.
- It does not send MetricKit crash notes, and it hides the author’s X and Buy Me a Coffee links.
- It cannot keep a paid-team archive’s packet-tunnel port filter. The helper reflects `10.7.0.1`. Mobile Dive still talks only to that address, and it still proves the address returns to this phone before it sends a pairing.

## 1. Sign in to Xcode with a free Apple ID

1. On the Mac mini, open **Xcode 27.3**.
2. Choose **Xcode → Settings → Accounts**.
3. Click **+**, sign in with the Apple ID you use on the iPhone, and leave the team as **Personal Team**.
4. If Xcode asks you to accept the Apple Developer Agreement, accept it. A paid membership is not required.

## 2. Prepare the free-signing project

From the repository root:

```sh
rustup toolchain install 1.95.0
rustup target add --toolchain 1.95.0 aarch64-apple-ios
FLIGHT_FETCH_LOCKED=1 FLIGHT_FREE_SIGNING=1 bash Tools/prepare.sh
open build/TestFlight/src/MobileDive.xcodeproj
```

`FLIGHT_FREE_SIGNING=1` selects `iOS/Config/FreeSigning.xcconfig`. Leave the flag off to keep the original paid Network Extension build.

In Xcode, select the **MobileDive** target, open **Signing & Capabilities**, and set:

- **Team**: your Personal Team
- **Bundle Identifier**: a unique reverse-DNS name you control, for example `com.yourname.mobiledive`

Change the widget identifier to match, `com.yourname.mobiledive.Controls`. A free team can hold only a few App IDs at once, and each one expires after 7 days. Do not reuse `io.github.pallavag.skydive.live` unless that identifier is free on your team.

If Xcode says the personal team does not support **Background Inference** (`com.apple.developer.background-tasks.continued-processing.inference`), turn that capability off for this free build. Skydive and OpenRouter still run. The on-device model may pause when Mobile Dive is in the background.

## 3. Connect and trust the iPhone

1. Connect the iPhone 17 Pro to the Mac with a cable.
2. Unlock the phone. Tap **Trust** if it asks, and enter the passcode.
3. In Xcode, open **Window → Devices and Simulators** and wait until the phone appears.
4. If this is the first time, let Xcode finish copying device symbols.

## 4. Turn on Developer Mode

1. On the iPhone, open **Settings → Privacy & Security → Developer Mode**.
2. Turn it on, restart, unlock, tap **Turn On**, and enter the passcode.
3. If Developer Mode is missing, pair the phone with Xcode once, then look again. Waiting in Mobile Dive on **Pair this iPhone** can also make the switch appear.

## 5. Install a loopback VPN

Mobile Dive’s free build never adds its own VPN. iOS also runs only one VPN at a time.

**LocalDevVPN** was the usual App Store helper. Apple removed it from the App Store on 10 December 2026. If it is still on the phone, or you can redownload it from **App Store → your name → Purchases**, use that. Open it, connect, and allow the VPN configuration.

If LocalDevVPN is gone, use another App Store app that can return `10.7.0.1` to this iPhone:

| App | Setting |
|---|---|
| sing-box | Add `"loopback_address": ["10.7.0.1"]` to the `tun` inbound, then connect |
| Clash Mi or another mihomo app | Add `loopback-address: [10.7.0.1]` under `tun:` |
| Surge | In Enhanced Mode, add `10.7.0.1/32` to `tun-included-routes` and `10.7.0.1 = reflect` under `[IP Rewrite]` |
| Shadowrocket 2.2.91 to 2.2.93 | **Settings → Misc → Include Route 10.7.0.1/32**, then reconnect |

Use a helper that only reflects that one address. A commercial VPN that sends traffic off the phone will fail Mobile Dive’s loopback check, and it is the wrong tool for this.

Connect the helper **before** Check connection, and leave it connected during a call. SideStore-style WireGuard configs that only serve a local proxy on `127.0.0.1` do not replace this route.

## 6. Run from Xcode

1. In Xcode, choose the **MobileDive** scheme and your iPhone, not a simulator.
2. Press **Run**.
3. The first install can fail until the phone trusts the developer.

## 7. Trust the developer profile

On the iPhone, open **Settings → General → VPN & Device Management**. Under **Developer App**, tap your Apple ID, then **Trust**.

Open Mobile Dive from the Home Screen.

## 8. Pair, check, and sign in

1. Join trusted Wi-Fi and keep the iPhone unlocked.
2. Confirm the helper VPN is connected. The VPN icon should be in the status bar.
3. In Mobile Dive, tap **Pair this iPhone**. Allow Local Network. Approve Mobile Dive under **Settings → Privacy & Security → Developer Mode**.
4. Tap **Check connection**. There is no Mobile Dive VPN prompt in this build. If you see **Turn on the loopback VPN**, the helper is off or `10.7.0.1` is not returning here.
5. If iOS needs Apple’s control files, Mobile Dive downloads 20.5 MB, sends Apple device details to approve them, and installs them. Those downloads stay checksum-pinned.
6. Tap **Test one tap**.
7. Tap **Sign in with ChatGPT** and use an account with Skydive access. The sign-in may appear as Codex. Continue only if you recognize the request.
8. For OpenRouter or Local, use **More options** during setup, or **Settings → Your AI** later.

Tokens and the pairing record stay in the device-only Keychain (`WhenUnlockedThisDeviceOnly`, not synchronizable).

## 9. Re-sign every 7 days

A free personal team’s provisioning profile lasts 7 days. After that the app will not open until you install it again.

1. Connect the iPhone, unlock it, and open the same Xcode project.
2. Press **Run** again. Xcode renews the profile.
3. If iOS asks, trust the developer again.
4. Pairing and ChatGPT sign-in usually survive a reinstall of the same bundle identifier. If Mobile Dive asks you to pair again, do that. Keep the helper VPN connected.

## One-command build and install

```sh
DEVELOPMENT_TEAM=YOURTEAMID \
DEVICE_UDID="$(xcrun devicectl list devices | awk '/iPhone/{print $NF; exit}')" \
BUNDLE_ID=com.yourname.mobiledive \
bash Tools/free-install.sh
```

Use the identifier from `xcrun devicectl list devices`, not the device name. The script prepares the free-signing project, builds with your team, and installs with `devicectl`. You still trust the developer profile, enable Developer Mode, connect the helper VPN, pair, and sign in on the phone.

## If signing still fails

- **Personal development teams do not support the Network Extensions capability.** The project was generated without `FLIGHT_FREE_SIGNING=1`. Rerun preparation with the flag and reopen the generated project.
- **Failed Registering Bundle Identifier.** Pick a new unique bundle identifier. Free App IDs linger until they expire.
- **Background Inference / Increased Memory Limit.** Increased Memory Limit usually works from Xcode on a personal team. Background Inference may not. Drop only the capability Xcode names.
- The paid path is unchanged: prepare without the flag, and sign with a team that supports Network Extensions.
