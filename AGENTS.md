# Charity Cabin agent guide

This project is a native OpenHarmony/Oniro entry for the [hackaTUM 2026 Huawei Challenge](https://github.com/onirodeveloper/hackatum2026-challenge/blob/fe23fc77e361bc5568986e536382432b09f6595a/huawei-challenge.md). Read [HACKATHON_BRIEF.md](HACKATHON_BRIEF.md), [AI_WORKFLOW.md](AI_WORKFLOW.md), and [SUBMISSION_CHECKLIST.md](SUBMISSION_CHECKLIST.md) when starting a session. The published challenge statement governs submission. Its [official agent template](https://github.com/onirodeveloper/hackatum2026-challenge/blob/fe23fc77e361bc5568986e536382432b09f6595a/default_template/AGENTS.md) describes the baseline workflow.

## Repository ownership

- This repository owns ArkTS, ArkUI, tests, container tooling, evidence and submission documents. Start work on a branch and leave publication and merging to the maintainers.
- The independent SvelteKit backend is [abfahrt-hackatum/charity-cabin](https://github.com/abfahrt-hackatum/charity-cabin), typically checked out at `../charity_cabin`. All backend edits and commits belong on `feat/rest-api`. Verify Git state and use explicit repository paths for each Git operation. Preserve existing changes and worktrees.
- Reuse the backend D1/R2 data and services. Changing a shared rule requires API integration tests and existing web regression tests.

## Native development and verification

- Build, sign, test and run the emulator exclusively inside Docker. Use the Eclipse Oniro `ohos-app-scaffold` and `ohos-app-dev` skills and the `oniro-app` CLI documented in [DEV_SETUP.md](DEV_SETUP.md). Keep the emulator running between builds.
- Target API 20 or later and declare API 20 as the minimum. Run on a compatible device or emulator, produce a signed HAP, and show a real platform capability. Label demo payments, test data and any simulations.
- Preserve host isolation. Keep signing keys and tokens outside Git. Pass only the required repository mounts and devices. Use scoped local services and local Wrangler D1/R2. Use synthetic accounts and keep production, real payments and real donation processing out of testing.
- The user has delegated implementation, architecture, UI, tests, and local commits for this project. Deterministic multi-step emulator automation is explicitly authorized. Coordinate a single device operator and delegate code by file ownership.

## Definition of done

Check the smallest relevant cases, run the native compiler, install the signed result, and exercise normal user paths through the real test backend. For platform changes, exercise the visible system behavior and any error or cancellation path that the target supports. Update [FEATURE_PARITY.md](FEATURE_PARITY.md) from observable results and record evidence in [TEST_REPORT.md](TEST_REPORT.md). A build or successful launch does not verify an interaction. Keep the architecture, setup, checklist and AI disclosure current. Review diffs and artifacts for secrets and personal data before committing. Report unverified requirements and leave any public upload, official recording submission, push or merge to the maintainers.

## Current handoff · 29 November 2026

The active work is fast iteration on the donor experience. The owner prioritizes a working demo and verifies visual changes on their attached Huawei phone. For a requested UI fix, read the corresponding Svelte component, make the native change, build, sign, install in place, and report what actually ran. Keep broader regression and submission checks for the submission pass. The owner accepts a close first-look match. Prioritize the fullscreen room, then the requested donor journey. Shop and Impact were accepted for the demo. Settings is lowest priority and NGO operator parity is out of scope. Preserve the existing NGO implementation.

### Checkout and backend

- Native branch is `feat/oniro-native`. The onboarding icon fix shipped in `3ca762f`. The widget and reminder implementation followed in `73a74df`. Backend branch is `feat/rest-api`. Its local HEAD at handoff was `a5edf993fb4162ce865c1b5cf10e2c6dff6be326`. Recheck both Git roots and statuses before editing. A checkout SHA alone cannot establish the version deployed to Workers.
- The app defaults to the published preview API at `https://feat-rest-api-charity-cabin.cloudflare-016.workers.dev`; the handset keeps its saved **Server connection**. For the isolated local backend, follow [DEV_SETUP.md](DEV_SETUP.md). On that setup Vite listens at host loopback port 5174 and the emulator reaches the bridge at `10.0.2.2:5173`. Health is `/api/v1/health`. Keep fixture resets confined to local development.
- The sign-in screen hides one-tap shortcuts and the **Server connection** control until the hero image is tapped five times quickly: `demo@charitycabin.app` (four months in) and `maxed@charitycabin.app` (everything maxed), password `cabin-demo`, plus **New donor**, which registers a random synthetic account and opens onboarding. The NGO backoffice is not demoed, so there is no NGO shortcut.
- Check the worktree before editing and stage intended paths explicitly. Personal phone captures, exported rooms, handset HAPs, signing material and device identifiers belong outside version control.

### Build and flash

Run these commands from the native repository root. This workstation has a temporary private helper that re-signs the current unsigned build for the registered Huawei phone, installs with replacement, writes the exact installed artifact, and launches the app:

```sh
scripts/dev build && bash /tmp/charity-install-fullscreen-phone.sh
sha256sum dist/charity-cabin-huawei-room.hap
```

The helper depends on local private signing files and can disappear after reboot. The reproducible signing procedure and required inputs are in [DEV_SETUP.md, Huawei handset signing](DEV_SETUP.md#huawei-handset-signing). Keep the existing loopback USB HDC server on port 8710 running. Device commands run in Docker. The bundle is `org.charitycabin.app`, module `entry`, ability `EntryAbility`. The release target is API 23 with minimum API 20. The registered handset runs HarmonyOS 7/API 26. Use an in-place install to retain the owner's session.

For the emulator, use `scripts/dev help` for available operations, `scripts/dev build` and `scripts/dev artifact` for the Oniro-signed HAP, then `scripts/dev install dist/charity-cabin.hap` and `scripts/dev launch`. The persistent emulator uses a different development signature. Reuse its KVM guest, caches and private bridge. The last handset onboarding-icon build installed and launched. Its SHA-256 was `6ce4aec531cf9fb9611c5586cac9f7f2f892f23882f7a062caecb3b61c681d25`. Recalculate after every new artifact.

### Feature context and evidence

| Area | Where to work and what was observed |
| --- | --- |
| Cabin | `screens/Cabin.ets` owns room actions and panels. `ui/CabinScene.ets` owns art, zoom, pan, depth and camera focus. Preserve fullscreen room art, floating controls and contextual overlays. The viewport-height fix was `2fdb349`. The owner accepted purchase and upgrade camera effects from `9083cba`. |
| Mochi | Native files are `models/MochiGeometry.ets`, `viewmodels/MochiMotion.ets` and `ui/Mochi.ets` under `entry/src/main/ets/`. Web references are `src/lib/cabin/{mochi,canvas,art}.ts` and `src/lib/components/{Mochi,Room}.svelte`. Keep the 138 × 133 sprite anchored at its foot in the 1798 × 1876 room. Furniture collision uses current alpha outlines. The final hop and seven-bounce dance share the display clock. The owner confirmed jumping looked good after `8966f73`. Preserve it while changing other room features. |
| Postcard | The primary action opens native Share and the secondary action saves the image. The owner confirmed sharing on the handset. The emulator previously lacked a generic share handler and offered Save. |
| Onboarding | Compare `../charity_cabin/src/routes/onboarding/+page.svelte`, `SplitSliders.svelte` and `DemoCheckout.svelte` with native `screens/Onboarding.ets`, `ui/OnboardingChoices.ets`, `ui/GivingControls.ets`, `viewmodels/GivingSplit.ets` and `ui/OnboardingAmount.ets`. Four steps cover causes, NGO matches, allocation, and monthly amount starting at €10. Demo checkout uses a test-card sheet. Build `2eb44d0` installed. A handset screenshot showed the cause icons as dots. Build `3ca762f` switched them to centered 34 vp SVGs in `resources/rawfile/onboarding/`. Post-fix appearance and the full demo journey still await owner feedback. Use a fresh donor for that journey. |
| Wallpaper | Static centered wallpaper and Gallery export use `platform/CabinWallpaper.ets`. The owner reported trouble with direct setting. `platform/LiveCabinTheme.ets` exports the user's room, moving Mochi and fireplace frames as Huawei Themes authoring sources. A ZIP was successfully saved on the phone and copied locally. Its locally rendered MP4 was verified as 1080 × 2340, 30 fps, 12.6 seconds. Both files are private under ignored `dist/phone-theme/`. Launcher activation remains unverified. No supported local theme-file handler was found on the handset. The owner moved on from wallpaper. See [LIVE_WALLPAPER.md](LIVE_WALLPAPER.md). |

The launcher widget and reminder work shipped after onboarding. Widget placement, refresh, and notification actions have separate device evidence in the verification report.

Historical test counts, screenshots and HAP checksums in [TEST_REPORT.md](TEST_REPORT.md) and [ENVIRONMENT_STATUS.md](ENVIRONMENT_STATUS.md) apply to their recorded builds. Later phone flashes establish install and launch; user feedback establishes only the interactions they reported. For final submission, reconcile those records with the exact candidate and complete [SUBMISSION_CHECKLIST.md](SUBMISSION_CHECKLIST.md). Public release, uploads and publication require explicit owner authorization.
