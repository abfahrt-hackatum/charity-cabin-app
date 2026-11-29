# Charity Cabin for OpenHarmony and Oniro

Charity Cabin gives recurring donors a personal way to see their support grow. Choose the causes you care about, see where each monthly gift goes, and collect Glimmers to furnish a cabin. The app is for people who want to see what small, regular gifts add up to.

Our hackaTUM 2026 Huawei Challenge theme is **Unification**. The web app and native client share one account, one cabin and one giving record. The native app brings the cabin outside the app with a shareable Impact postcard, a home-screen widget, and opt-in reminders that open the cabin. [Hackathon brief](HACKATHON_BRIEF.md)

## Screenshots

These screenshots come from the running app with synthetic demo data. The full test record links to web comparisons and additional device captures. [Verification report](TEST_REPORT.md)

| Cabin by day | Cabin with the lights off |
| --- | --- |
| ![Native donor cabin in daylight](evidence/native/cabin-rebased-day.jpg) | ![Native cabin at night with the fireplace glowing](evidence/native/cabin-rebased-night.jpg) |

| Impact postcard | Cabin widget on Oniro |
| --- | --- |
| ![Postcard preview with native Share and Save actions](evidence/native/postcard-share-actions.jpg) | ![Donor cabin in an Oniro home-screen widget](evidence/native/widget-oniro.jpeg) |

[Web cabin after a native upgrade](evidence/web/cabin-after-native-upgrade.png) · [System-saved postcard](evidence/native/postcard-file.jpg) · [Local reminder on Oniro](evidence/native/notification-oniro.jpeg)

## What the challenge added

The original SvelteKit app provided recurring giving, NGO allocations, Glimmers, room furnishings, Shop, vinyls, Impact and NGO Studio. For the challenge, we built the ArkTS/ArkUI donor client, a versioned REST API that reuses the SvelteKit business logic, and the native session and system handoffs. The core demo follows the donor from Cabin through Shop and Impact. The existing native NGO Studio remains available as an optional route. Local checkout simulates monthly gifts without charging a card.

## Platform capabilities and targets

- **Impact postcard.** ArkUI captures the live postcard preview and Image Kit encodes a PNG. On the Huawei HarmonyOS 7 handset, **Share postcard** opened the OS share sheet. On Oniro, **Save postcard** wrote the PNG through OpenHarmony’s file picker and the exported file appeared in Files. Picker cancellation returned to the preview.
- **Home-screen widget.** The Cabin service widget renders the donor’s current furniture and Mochi. The image-only widget was placed on Oniro and Huawei. The Huawei handset also showed the stats version updating the balance and next-gift countdown, and tapping the widget opened the cabin.
- **Cabin reminders.** Local reminders are opt-in. Preview and demo fast-forward posted notifications. On the Huawei handset, **Open cabin** opened the native room. The elapsed-inactivity check runs when the app next comes to the foreground.

The app builds with OpenHarmony SDK `6.1.0.31`, compiles and targets API 23, and declares API 20 as its minimum. Main emulator validation used Oniro v7.0.4, OpenHarmony 7.0.0.39/API 26, and x86_64 QEMU with KVM. A registered Huawei HarmonyOS 7/API 26 handset was used for hardware checks. [Environment measurements](ENVIRONMENT_STATUS.md) · [Device and artifact evidence](TEST_REPORT.md)

## Architecture and repositories

The native repository owns ArkTS/ArkUI, Docker tooling, device tests, and submission material. The independent SvelteKit repository owns the web app, `/api/v1`, signed-in account state, and shared D1/R2 data. Native code is under `entry/src/main/ets`, Hypium tests are under `entry/src/ohosTest`, and `scripts/dev` drives the container and emulator. [Architecture and data flow](ARCHITECTURE.md)

| Checkout | Branch | Reproduction reference |
| --- | --- | --- |
| `charity-cabin-app` | `feat/oniro-native` | Exact native HAP revisions and results are recorded per build. [Verification report](TEST_REPORT.md) |
| [charity-cabin backend](https://github.com/abfahrt-hackatum/charity-cabin) | `feat/rest-api` | Local API and cross-client verification used `a5edf993fb4162ce865c1b5cf10e2c6dff6be326`. [OpenAPI contract](https://github.com/abfahrt-hackatum/charity-cabin/blob/feat/rest-api/docs/openapi.yaml) · [API guide](https://github.com/abfahrt-hackatum/charity-cabin/blob/feat/rest-api/API.md) |

## Build and run locally

Use Linux x86_64 with Docker and Compose, Git, and Node/npm for the backend. The SDK, compilation, signing and device tooling run inside Docker. Use `/dev/kvm` when available. See the setup guide for prerequisites, VS Code tasks, signing, cleanup and troubleshooting. [Developer setup](DEV_SETUP.md)

From a shell next to the native checkout, clone the backend or use an existing checkout with access to the tested revision. The migrations and demo seed scripts use an isolated local D1/R2 store.

```bash
git clone --branch feat/rest-api https://github.com/abfahrt-hackatum/charity-cabin.git charity_cabin
cd charity_cabin
git switch --detach a5edf993fb4162ce865c1b5cf10e2c6dff6be326
npm ci
npm run db:migrate:local -- --persist-to .wrangler/native-demo
npx wrangler d1 execute DB --local --persist-to .wrangler/native-demo --file scripts/demo-reset.sql
npx wrangler d1 execute DB --local --persist-to .wrangler/native-demo --file scripts/maxed-reset.sql
CHARITY_CABIN_NATIVE_DEV=1 npm run dev -- --host 127.0.0.1 --port 5174 --strictPort
```

Keep Vite running. In the native checkout, start the workspace and install the exact exported HAP.

```bash
scripts/dev up
scripts/dev bootstrap
scripts/dev emulator start
scripts/dev backend-proxy 5174
scripts/dev lint
scripts/dev build
scripts/dev artifact
scripts/dev verify dist/charity-cabin.hap
sha256sum dist/charity-cabin.hap
scripts/dev install dist/charity-cabin.hap
scripts/dev launch --smoke
```

The handset uses the configured HTTPS preview by default. For the local emulator, tap the sign-in hero five times quickly, open **Server connection**, and enter `http://10.0.2.2:5173`. The same gesture reveals **Demo donor**, **Maxed cabin**, and **New donor**. The last option registers a fresh synthetic donor for onboarding. The local bridge forwards only from the Oniro container to Vite on host loopback. [Connection setup and demo data](DEV_SETUP.md)

The emulator HAP is `dist/charity-cabin.hap`, version `1.0.0`, bundle `org.charitycabin.app`. The export has an OpenHarmony development signature. The registered Huawei handset uses a separately signed package. Sign in to the seeded local donor and run `scripts/dev test --timeout 25000` to exercise the native suite. The suite writes to the local demo fixture, so follow the reset procedure before retesting. [Artifact checksums and exact device results](TEST_REPORT.md) · [Huawei handset signing](DEV_SETUP.md#huawei-handset-signing)

## Demo and submission

Open the seeded donor’s cabin, toggle the lights, collect Glimmers and upgrade a furnishing. Refresh the same account’s web room to show the shared change. Then open Impact and share the postcard on Huawei or save it to Files on Oniro. The run of show includes recording instructions and a fallback. [Demo](DEMO.md)

The local rehearsal is supporting evidence. The participant still needs to record and attach the official demo, make both repositories accessible to judges and confirm the signing expectations for the submitted package. [Submission checklist](SUBMISSION_CHECKLIST.md)

## HarmonyOS/OpenHarmony/Oniro Platform Feedback

- **Container and emulator.** Oniro App Builder scaffolded, built, signed and installed the app from Docker. HDC supported screenshots, UI hierarchy inspection and touch input against the persistent QEMU guest. A single-stream v7.0.4 image download ran at roughly 0.2–0.4 MB/s. Downloading ranges inside Docker and verifying the release SHA-256 let the official installer use the same archive. [Environment record](ENVIRONMENT_STATUS.md)
- **Share compatibility.** The public OpenHarmony SDK lacks Huawei Share Kit declarations. The app loads the Huawei module when the system advertises it. Oniro’s generic share chooser returned `16000001`, so the app kept the working system **Save postcard** action available. The PNG appeared in Files. [Device results](TEST_REPORT.md)
- **Widget rendering.** Both launchers drew a card backplate around the transparent cabin PNG. The app uses a matching cream background. A changing image binding key refreshed stats on the Huawei launcher. [Widget checks](TEST_REPORT.md#widget-and-notification-2026-11-29)
- **TestKit.** The API 26 driver found the visible brand node but returned `null` from `Component.getText()`. Asserting visibility through `waitForComponent` made the launch test reliable. The SDK analyzer also reported an INTERNET declaration diagnostic while the manifest declared the permission and device requests succeeded. [Native checks](TEST_REPORT.md#native-checks)
- **Signing.** `oniro-app app verify` accepted the SDK development signature and the emulator installed it, although the bundled profile reports a 2023 validity end date. The physical handset rejected that HAP with `9568393`. Re-signing the unsigned output in Docker with the owner’s matching Huawei debug certificate and profile allowed USB installation and launch. [Signing workflow](DEV_SETUP.md#huawei-handset-signing)

Tooling improvements suggested by these runs include resumable emulator downloads, explicit signer compatibility in install errors, and consistent semantic text reads in TestKit. Exposing the active launcher’s widget transparency capability would also let apps choose a matching treatment up front.

## Known limitations and AI disclosure

The full regression and individual device checks apply to the recorded builds. Hosted Stripe checkout and real donations were outside verification. The widget shows a cabin snapshot, and background delivery while the app is terminated has not been implemented. Huawei Themes source export was exercised, with launcher activation still outstanding. Additional feature-level gaps are recorded in [FEATURE_PARITY.md](FEATURE_PARITY.md), [TEST_REPORT.md](TEST_REPORT.md), and [LIVE_WALLPAPER.md](LIVE_WALLPAPER.md).

AI assisted research, implementation and verification. Charity Cabin has no product inference service. [AI workflow and disclosure](AI_WORKFLOW.md)
