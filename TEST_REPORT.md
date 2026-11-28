# Verification report

Recorded 2026-11-28 against local synthetic data. Results apply to the independent repositories and versions listed below. A test was marked verified only when the listed acceptance behavior was observed.

## Source and environment

| Item | Validated value |
| --- | --- |
| Backend | `../charity_cabin`, branch `feat/rest-api`, commit [`8845e6d1f554fb54cd66e2e16f0928f04977ad5e`](https://github.com/abfahrt-hackatum/charity-cabin/commit/8845e6d1f554fb54cd66e2e16f0928f04977ad5e) |
| Native source revision | `6a1318b955ffdbc7a24ef23e3654b8b6db872116` on `feat/oniro-native`; this source revision, including the NGO reward-row refresh fix, was rebuilt and tested below. |
| Backend dependencies | Node/npm lockfile installation; Vite 8.4.0, Wrangler 4.169.0 |
| Native build | Oniro App Builder 0.23.0; OpenHarmony SDK 6.1.0.31 / API 23; command-line tools 5.1.0.840; Hvigor 5.18.5; Java 17.0.21.1 |
| Runtime | Oniro x86_64 v7.0.4, OpenHarmony 7.0.0.39 / API 26; QEMU 7.2.22, 3 vCPUs, 2560 MiB, 432×864; KVM confirmed with `-enable-kvm -cpu host` and open `/dev/kvm` descriptors |
| Network | Backend bound to `127.0.0.1:5173`; emulator used its `10.0.2.2:5173` host route through the private, source-restricted bridge; `/api/v1/health` returned `200` and `{"status":"ok"}`. |
| Data and payments | `.wrangler/native-demo` local D1/R2 and seed accounts. No production service, production database, real donation or Stripe transaction was used. |

## Web baseline and backend results

| Check | Result | Evidence/notes |
| --- | --- | --- |
| Pre-change backend Vitest baseline | 61 passed, 0 failed | Recorded on the starting `feat/rest-api` baseline. |
| Final `npm test` | 61 passed, 0 failed; 4 test files | Regression suite rerun after API changes. |
| Final `npm run check` | Pass; 0 Svelte/type errors, 0 warnings | Wrangler binding types matched. |
| Final `npm run build` | Pass; Cloudflare adapter completed, 730 modules transformed | Run after type generation; no build errors. |
| Final `npm run test:api` | 7 passed, 0 failed | Runs the compiled Worker over HTTP with temporary local D1/R2. Covers bearer/session isolation, malformed inputs, roles, onboarding, donor/web consistency, glimmers, shop, time, impact, record player, NGO ownership, post/media lifecycle, reward uploads/deactivation, rate limiting and concurrent wallet spend. |
| `npx eslint .` | Pass after fixing two introduced diagnostics | No ESLint diagnostics remain. |
| `npx prettier --check` on the touched API files | Pass | Both changed TypeScript files use repository formatting. |
| Combined `npm run lint` | Fails before ESLint on an unchanged pitch-deck example | The pre-existing `src/routes/pitch/+page.svelte` contains visible `+++` instructional placeholders, which Prettier parses as invalid TypeScript/Svelte syntax. This file was unchanged from the baseline and left intact to preserve the web deck. The starting baseline recorded the same repository-wide lint failure. |
| Existing web smoke/screenshot baseline | Captured before native work | [Sign-in](evidence/web/sign-in.png), [cabin](evidence/web/cabin.png), [shop](evidence/web/shop.png), [impact](evidence/web/impact.png), [Studio](evidence/web/studio.png). The current host UI browser surface was unavailable for a fresh post-purchase web screenshot. Shared-state behavior is instead exercised by the REST integration test and shared-service architecture. |

## Native checks

| Check | Result | Evidence/notes |
| --- | --- | --- |
| Oniro ArkTS lint | Pass, 0 errors; 1 warning | SDK linter asks for `ohos.permission.INTERNET` at the request call although the module manifest declares that permission. Actual native HTTPS/HTTP API requests worked on the emulator. |
| Hypium tests | 7 passed, 0 failed, 0 errors | Covers first-launch brand visibility, empty input validation, 100% split rule, secure backend-origin validation, Studio sprite crop coordinates, invalid ratio and transparent-art rejection. |
| Exact HAP build and signature | Pass | Hvigor completed; `scripts/dev verify dist/charity-cabin.hap` reports valid signature, bundle and profile. The SDK's offline `pki_internal` signing profile expired 2023-07-16 and the SDK verifier/emulator do not enforce it. It is OpenHarmony offline development material, not an endorsement for public release without checking organizer signing expectations. |
| Exact HAP install | Pass | `scripts/dev install dist/charity-cabin.hap` installed the exported file on the persistent emulator. |
| Exact HAP launch | Pass | `scripts/dev launch --smoke`: after force-stop, process PID 24095 restored the saved donor session and cabin; screenshot was nonblank (score 0.6156) and `EntryAbility` launched. Layout showed the live cabin, 181 Glimmers and an available 30-Glimmer collection. |
| Runtime app logs | Pass | `scripts/dev logs -T testTag` returned `Ability onCreate`, `onWindowStageCreate`, `onForeground` and `Succeeded in loading the content` for exact final HAP PID 24095; no errors appeared under that tag. No full system hilog dump is committed because it contains unnecessary device/session detail. |

The first Hypium run failed on a test assertion that called `getText()` on an ArkUI component and received `null`. The test already found the brand in the component tree; the redundant getter was removed. The rerun passed all seven tests. Test compilation also emits a duplicate start-window color resource warning and two “function may throw” warnings in test-only sprite assertions; they do not fail execution.

During role-based Impact verification, the native DTO initially treated an impact estimate object as a number, which produced `[object Object]` in the donor view. The model now represents `{ count, progress }` explicitly and the UI shows a numeric estimate and progress. Lint, Hypium, rebuild, signature verification, install and the donor Impact screen were all rerun after that fix.

During the final exact-artifact pass, the local Vite process had stopped. The native screen showed its connection recovery state. Restarting Vite against the existing `.wrangler/native-demo` store and recreating the private bridge restored `/api/v1/health` to 200; pressing “Try again” loaded the donor Impact data. No database reset or production operation occurred. The exact final HAP then saved a new postcard through DocumentViewPicker and showed “Postcard saved as PNG.”

During the final NGO reward pass, the backend correctly persisted an active-state toggle, but ArkUI reused the keyed list row and kept displaying the previous label. The row key now includes the mutable reward values. On the rebuilt HAP, toggling the existing reward off showed “Hidden” immediately; toggling it on showed “In shop” immediately, and a direct API read confirmed the restored active state. Reward creation and multi-level artwork editing are still unverified.

## Native end-to-end journeys

All mutations used the isolated development database. There were no real donations, irreversible account actions or production changes.

| Journey | Observed behavior | Evidence |
| --- | --- | --- |
| Donor sign-in and recovery | Seed donor login opens the API-backed cabin. Invalid credentials show a clear error. Sign-out revokes the native session. A newly registered synthetic donor completed onboarding. | [Native cabin](evidence/native/cabin.jpg), [web sign-in baseline](evidence/web/sign-in.png) |
| Session restore | The exact final HAP was force-stopped and relaunched; it restored the donor session and live `/room` cabin with the 181 Glimmer balance. Sign-out from donor and optional NGO accounts cleared the local token and revoked the API session. | [Final donor cabin](evidence/native/cabin.jpg); final HAP smoke PID 24095; see parity rows AUTH-01–03. |
| Onboarding and simulated gift | Chose Climate/Animals causes, added/removed suggested NGOs, saw 100% allocation, selected the demo amount, confirmed no-charge setup, entered the cabin, and collected the welcome Glimmers. | `SETUP-01/02` in [feature matrix](FEATURE_PARITY.md). |
| Cabin and Shop | Read server layers and wallet, opened actual WWF offer, previewed the plant, bought it with Glimmers, and saw its room layer and updated balance. Double-tap zoom, pan on an open wall and double-tap reset were exercised. A swipe that began on the bookshelf also opened its detail panel; pinch and pan starting on furnishings remain unverified. | [Native cabin](evidence/native/cabin.jpg), [zoom/pan](evidence/native/cabin-zoom-pan.jpg), [Shop](evidence/native/shop.jpg). |
| Mochi and item details | Tapping Mochi changed its shape immediately; the native app does not run a continuous idle animation. The bookshelf panel displayed its level, upgrade cooldown and progress. The system reduced-motion preference and a ready device-side upgrade remain unverified. | [Mochi tap response](evidence/native/cabin-mochi.jpg); hierarchy and emulator inspection. |
| Cross-client state | The API integration flow confirms the same shared backend state for web and native business services. The native purchase persisted in D1. A fresh visual web reload after that specific purchase was not captured because the host browser UI was unavailable. | `npm run test:api` consistency case; limitation is explicit. |
| Record player | Bought WWF vinyl, saw it in My vinyls, placed it on the player, then removed it. The native screen refreshes from server state after the stop action. | [Vinyl](evidence/native/vinyl.jpg); regression fix retested on device. |
| Impact and postcard | Viewed live donor totals and allocation, built a preview from `/share`, saved a real component snapshot as PNG with DocumentViewPicker, and copied the aggregate text summary to Pasteboard. The exact final HAP also saved a new PNG and showed its success feedback. | [Impact](evidence/native/impact.jpg), [postcard](evidence/native/postcard.jpg), [final HAP save confirmation](evidence/native/postcard-saved.jpg), [PNG in Files](evidence/native/postcard-file.jpg), [text in Notepad](evidence/native/clipboard-paste.jpg). |
| Settings | Changed the synthetic demo monthly amount from €150 to €160, saved and observed “Monthly gift saved.”, then restored €150. The backend and reloaded screen show the original 40/30/20/10 split. Slider movement itself did not produce a reliable change during UI input, so share editing remains unverified. | [Settings](evidence/native/settings.jpg). |
| Demo clock | Advanced the synthetic donor clock by one day and checked the backend offset. The 7-day and 30-day controls were not exercised. | `SETTINGS-02` in [feature matrix](FEATURE_PARITY.md). |
| NGO Studio | WWF NGO sign-in showed backend totals, monthly supporters, donors and supporter buckets. | [NGO Studio](evidence/native/ngo-studio.jpg). |
| NGO posts/media | Native Studio validated an empty form, created and edited a synthetic post, deleted it, then used the system image picker to upload a PNG-backed post and verified its rendered image before deletion. | [Posts](evidence/native/ngo-posts.jpg), [image post](evidence/native/ngo-media.jpg). |
| NGO impact unit | Edited WWF's impact unit cost from €18 to €19 in the native NGO Studio and verified `GET /ngo` returned 1900 cents. Donor Impact then rendered ≈15 units; restoring the synthetic NGO to €18 returned ≈16 units on the donor screen. Current demo data is restored to €18. | [NGO Studio](evidence/native/ngo-studio.jpg), [Impact](evidence/native/impact.jpg), `NGO-02` in [feature matrix](FEATURE_PARITY.md). |
| NGO rewards | Edited an existing reward, toggled it off and on in the native editor, verified the list switched immediately between “Hidden” and “In shop,” and confirmed the final `active: true` state through the API. | [Active reward](evidence/native/ngo-reward-active.jpg); `NGO-04` in [feature matrix](FEATURE_PARITY.md). New reward creation and multi-level crop upload remain unverified; API authorization and file contract are covered by integration tests. |
| System file and clipboard | The earlier package's `my-charity-cabin.png` was visible in Downloads at 405.67 KB, and Notepad displayed pasted Charity Cabin text. The exact final HAP saved `my-charity-cabin-final.png` through the picker and showed success feedback. Back from the save picker returned to the postcard with both actions enabled and no crash. The exact final file was not reopened in Files. | [Final save confirmation](evidence/native/postcard-saved.jpg), [picker cancellation recovery](evidence/native/postcard-cancel-recovered.jpg), [prior file picker result](evidence/native/postcard-file.jpg), [paste result](evidence/native/clipboard-paste.jpg). |

## Native artifact record

| Field | Value |
| --- | --- |
| Artifact | `dist/charity-cabin.hap` (ignored by Git) |
| Size | 1,611,822 bytes |
| SHA-256 | `bbe4708e24cafcc3d07121443754994366d8bd7d4f0c5c7f06b0a61508189548` |
| Version | `1.0.0` (`versionCode` 1000000) |
| Bundle identifier | `org.charitycabin.app` |
| SDK/target | OpenHarmony SDK `6.1.0.31`, compile API 23, compatible minimum API 20, target API 23 |
| Validated runtime | Oniro emulator v7.0.4 / OpenHarmony 7.0.0.39 API 26, x86_64 QEMU with KVM |
| Backend commit | `8845e6d1f554fb54cd66e2e16f0928f04977ad5e` on `feat/rest-api` |
| Native source commit | `6a1318b955ffdbc7a24ef23e3654b8b6db872116` on `feat/oniro-native` |
| Install | `scripts/dev install dist/charity-cabin.hap` |
| Launch/smoke | `scripts/dev launch --smoke` |

## Remaining verification and submission actions

- Run the available host UI browser workflow on the same donor to capture a visual post-purchase web/native comparison when a browser surface is available.
- Exercise share sliders, 7/30-day demo clock controls, pinch zoom, pan starting on furnishings and the system reduced-motion preference on a touch-capable target.
- Exercise permission-denial/recovery states for the system picker; picker cancellation was verified on the final emulator HAP.
- Stripe test secrets and a compatible Stripe webhook environment were not available; live/hosted checkout was intentionally not exercised.
- A physical phone and participant-recorded video are not available in this workspace. The participant must rehearse and record the demo in [DEMO.md](DEMO.md).
- The platform offline SDK profile is locally accepted but expired; confirm the organizer's artifact-signing expectations and use an appropriate current signing identity for the submitted package if needed.
- Publish the two public-safe repositories and submit their links only after the owner approves publication. Neither repository has been pushed or merged.
