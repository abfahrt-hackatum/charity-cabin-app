# Verification report

Recorded 2026-11-28 against local synthetic data. Results apply to the independent repositories and versions listed below. A test was marked verified only when the listed acceptance behavior was observed.

## Source and environment

| Item | Validated value |
| --- | --- |
| Backend | `../charity_cabin`, branch `feat/rest-api`, commit [`8845e6d1f554fb54cd66e2e16f0928f04977ad5e`](https://github.com/abfahrt-hackatum/charity-cabin/commit/8845e6d1f554fb54cd66e2e16f0928f04977ad5e) |
| Native source revision | `a84a91e0f4fdb43a0d5be888c881dc87885f0619` on `feat/oniro-native`; includes the donor-room pan-from-furnishing fix and device test. |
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
| Hypium tests | 10 passed, 0 failed, 0 errors | Covers first-launch brand visibility, empty input validation, 100% split rule, secure backend-origin validation, native cabin pinch zoom, pan starting on a furnishing without opening its detail panel, tap-to-open item details, pinch reset, Mochi tap acknowledgment and return to rest, touch-driven giving-slider adjustment with save/reload, Studio sprite crop coordinates, invalid ratio and transparent-art rejection. Ran the tap test with system transition animations enabled and disabled; it passed in both modes. |
| Exact HAP build and signature | Pass | Hvigor completed; `scripts/dev verify dist/charity-cabin.hap` reports valid signature, bundle and profile. The SDK's offline `pki_internal` signing profile expired 2023-07-16 and the SDK verifier/emulator do not enforce it. It is OpenHarmony offline development material, not an endorsement for public release without checking organizer signing expectations. |
| Exact HAP install | Pass | `scripts/dev install dist/charity-cabin.hap` installed the exported file on the persistent emulator. |
| Exact HAP launch | Pass | Installed `dist/charity-cabin.hap`, force-stopped `org.charitycabin.app`, then ran `scripts/dev launch --smoke`. New process PID 6040 remained alive and produced a nonblank screenshot (score 0.9169). The local backend and private bridge had stopped before this launch; restarting them and choosing “Retry connection” restored the live room with 221 Glimmers and 25 ready to collect. |
| Runtime app logs | Pass | `scripts/dev logs -T testTag` returned `Ability onCreate`, `onWindowStageCreate`, `onForeground` and `Succeeded in loading the content` for exact HAP PID 6040; no errors appeared under that tag. No full system hilog dump is committed because it contains unnecessary device/session detail. |

An early Hypium run failed on a test assertion that called `getText()` on an ArkUI component and received `null`. The test already found the brand in the component tree; the redundant getter was removed. During the cabin gesture test, `findComponents()` returned `null` when there were no matching detail labels; the absence assertion now handles that result. The suite now passes all ten tests. Test compilation also emits a duplicate start-window color resource warning and two “function may throw” warnings in test-only sprite assertions; they do not fail execution.

The web Mochi walks and bounces continuously unless the user prefers reduced motion. The native room now uses OpenHarmony Accessibility Kit's animation-reduction query and state-change event: in the normal setting, a tap squashes, lifts and settles Mochi; with transition animations disabled, it uses a time-limited static pose. The same Hypium tap-and-settle test passed with the system switch enabled (427 ms) and disabled (1,051 ms, including the 900 ms still-pose interval). The emulator setting was restored to enabled afterward. The implementation guards the API 23 query for the app's API 20 minimum and uses the normal tap response if the method is unavailable. Continuous idle wandering remains a native limitation.

During role-based Impact verification, the native DTO initially treated an impact estimate object as a number, which produced `[object Object]` in the donor view. The model now represents `{ count, progress }` explicitly and the UI shows a numeric estimate and progress. Lint, Hypium, rebuild, signature verification, install and the donor Impact screen were all rerun after that fix.

During the final exact-artifact pass, the local Vite process had stopped. The native screen showed its connection recovery state. Restarting Vite against the existing `.wrangler/native-demo` store and recreating the private bridge restored `/api/v1/health` to 200; pressing “Try again” loaded the donor Impact data. No database reset or production operation occurred. The exact final HAP then saved a new postcard through DocumentViewPicker and showed “Postcard saved as PNG.”

During the final NGO reward pass, the backend correctly persisted an active-state toggle, but ArkUI reused the keyed list row and kept displaying the previous label. The row key now includes the mutable reward values. On the rebuilt HAP, toggling the existing reward off showed “Hidden” immediately; toggling it on showed “In shop” immediately, and a direct API read confirmed the restored active state. Reward creation and multi-level artwork editing are still unverified.

## Native end-to-end journeys

All mutations used the isolated development database. There were no real donations, irreversible account actions or production changes.

| Journey | Observed behavior | Evidence |
| --- | --- | --- |
| Donor sign-in and recovery | Seed donor login opens the API-backed cabin. Invalid credentials show a clear error. Sign-out revokes the native session. A newly registered synthetic donor completed onboarding. | [Native cabin](evidence/native/cabin.jpg), [web sign-in baseline](evidence/web/sign-in.png) |
| Session restore | The latest exported HAP was force-stopped and relaunched; it restored the donor session and live `/room` cabin. After the upgrade and demo-clock journeys, the documented local fixture reset was applied and the exact HAP relaunched to the seeded level-2 room with 221 Glimmers. Sign-out from donor and optional NGO accounts cleared the local token and revoked the API session. | [Restored donor cabin](evidence/native/cabin.jpg); exact HAP smoke PID 6040; see parity rows AUTH-01–03. |
| Onboarding and simulated gift | Chose Climate/Animals causes, added/removed suggested NGOs, saw 100% allocation, selected the demo amount, confirmed no-charge setup, entered the cabin, and collected the welcome Glimmers. | `SETUP-01/02` in [feature matrix](FEATURE_PARITY.md). |
| Cabin and Shop | Read server layers and wallet, opened actual WWF offer, previewed the plant, bought it with Glimmers, and saw its room layer and updated balance. Double-tap and pinch zoom work. One-finger pans from empty space and from a furnishing move the room without selecting the item; a stationary tap still opens its detail sheet. Pinch reset returns to the original size. | [Native cabin](evidence/native/cabin.jpg), [zoomed and panned cabin](evidence/native/cabin-zoom-pan.jpg), [Shop](evidence/native/shop.jpg). |
| Mochi and item details | The exact source build animates a tap through squash/lift/settle. With the system transition-animation setting enabled, Hypium observed its short response and return to rest (427 ms); with it disabled, the static acknowledgment and return passed (1,051 ms). The emulator's original setting was restored. A bookshelf tap displayed its name, level, upgrade cooldown and progress; a pan from the same bookshelf left details closed. The web's continuous idle wandering remains unimplemented natively. | [System animation setting](evidence/native/system-reduced-motion.jpg), [Mochi tap response](evidence/native/cabin-mochi.jpg), [bookshelf detail](evidence/native/cabin-item-detail.jpg); full native suite 10/10. |
| Ready cabin upgrade | On the exact exported HAP, opened the seeded level-2 fireplace. Its level-3 upgrade was ready and affordable; tapping “Upgrade for 113 Glimmers” showed the success feedback, reduced the wallet 181→68 and changed the fireplace to level-3 artwork while it remained in the cabin. Restored the isolated local demo donor with the backend's documented `scripts/demo-reset.sql`, then force-stopped and relaunched the exact HAP; it returned to the seeded level-2 cabin with 221 Glimmers. | [Level-3 fireplace](evidence/native/cabin-fireplace-upgraded.jpg), [restored donor cabin](evidence/native/cabin.jpg); backend fixture reset used `.wrangler/native-demo`, no production DB. |
| Cross-client state | The API integration flow confirms the same shared backend state for web and native business services. The native purchase persisted in D1. A fresh visual web reload after that specific purchase was not captured because the host browser UI was unavailable. | `npm run test:api` consistency case; limitation is explicit. |
| Record player | Bought WWF vinyl, saw it in My vinyls, placed it on the player, then removed it. The native screen refreshes from server state after the stop action. | [Vinyl](evidence/native/vinyl.jpg); regression fix retested on device. |
| Impact and postcard | On the final exact HAP, viewed live donor totals and allocation, built a preview from `/share`, saved its ArkUI snapshot as PNG using DocumentViewPicker, then canceled a second picker and returned with both actions available and “Save canceled.” feedback. The final HAP saved `my-charity-cabin-final-motion.png` to Download; Files listed it at 397.87 KB. The same HAP copied the aggregate summary to Pasteboard. In Notepad, the prior body was cleared and Ctrl+V inserted the newly copied text. | [Impact](evidence/native/impact.jpg), [final HAP postcard preview](evidence/native/postcard.jpg), [picker screen](evidence/native/postcard-picker.jpg), [save confirmation](evidence/native/postcard-saved.jpg), [cancel recovery](evidence/native/postcard-cancel-recovered.jpg), [copy confirmation](evidence/native/clipboard-copy.jpg), [saved final PNG in Files](evidence/native/postcard-file.jpg), [fresh paste in Notepad](evidence/native/clipboard-paste.jpg). |
| Settings giving split | Hypium dragged the native WWF slider, observed the share change from 40%, saved the demo gift, and waited for the API-backed screen to reload with WWF at 56% and the remaining shares at 14.7% each. The settings screenshot shows the persisted split. The test-only local demo mutation was restored with `scripts/demo-reset.sql`. | [Persisted split](evidence/native/settings-split-saved.jpg); Hypium `settingsGivingSliderRespondsToNativeDrag`; `SETTINGS-01` in [feature matrix](FEATURE_PARITY.md). |
| Demo clock | Confirmed the one-, seven- and thirty-day actions. After seven plus thirty days, Impact changed from the seeded €750/5-month state to €900/6 months; the room showed 210 collectable Glimmers and collecting changed the wallet from 221 to 431. Restored the isolated native-demo fixture and relaunched at the seeded room afterward. | [Updated Impact](evidence/native/impact-after-time.jpg), [claimable room](evidence/native/cabin-after-time.jpg), [updated wallet](evidence/native/cabin-after-time-collect.jpg); `SETTINGS-02` in [feature matrix](FEATURE_PARITY.md). |
| NGO Studio | WWF NGO sign-in showed backend totals, monthly supporters, donors and supporter buckets. | [NGO Studio](evidence/native/ngo-studio.jpg). |
| NGO posts/media | Native Studio validated an empty form, created and edited a synthetic post, deleted it, then used the system image picker to upload a PNG-backed post and verified its rendered image before deletion. | [Posts](evidence/native/ngo-posts.jpg), [image post](evidence/native/ngo-media.jpg). |
| NGO impact unit | Edited WWF's impact unit cost from €18 to €19 in the native NGO Studio and verified `GET /ngo` returned 1900 cents. Donor Impact then rendered ≈15 units; restoring the synthetic NGO to €18 returned ≈16 units on the donor screen. Current demo data is restored to €18. | [NGO Studio](evidence/native/ngo-studio.jpg), [Impact](evidence/native/impact.jpg), `NGO-02` in [feature matrix](FEATURE_PARITY.md). |
| NGO rewards | Edited an existing reward, toggled it off and on in the native editor, verified the list switched immediately between “Hidden” and “In shop,” and confirmed the final `active: true` state through the API. | [Active reward](evidence/native/ngo-reward-active.jpg); `NGO-04` in [feature matrix](FEATURE_PARITY.md). New reward creation and multi-level crop upload remain unverified; API authorization and file contract are covered by integration tests. |
| System file and clipboard | The exact exported HAP saved `my-charity-cabin-gesture-verified.png` to the selected Download location and displayed “Postcard saved as PNG.” Back from its picker returned to the preview with both actions enabled and no success notice. The same HAP copied the impact summary and Notepad displayed the pasted text. The newly saved file was not separately reopened in Files. | [Final save confirmation](evidence/native/postcard-saved.jpg), [copy confirmation](evidence/native/clipboard-copy.jpg), [picker cancel and recovery](evidence/native/postcard-cancel-recovered.jpg), [prior file in Files](evidence/native/postcard-file.jpg), [paste result](evidence/native/clipboard-paste.jpg). |

## Native artifact record

| Field | Value |
| --- | --- |
| Artifact | `dist/charity-cabin.hap` (ignored by Git) |
| Size | 1,621,793 bytes |
| SHA-256 | `cdca72ae46d3b49ded2418e7546dcb3831a3452865d7ca39def625d205a687d0` |
| Version | `1.0.0` (`versionCode` 1000000) |
| Bundle identifier | `org.charitycabin.app` |
| SDK/target | OpenHarmony SDK `6.1.0.31`, compile API 23, compatible minimum API 20, target API 23 |
| Validated runtime | Oniro emulator v7.0.4 / OpenHarmony 7.0.0.39 API 26, x86_64 QEMU with KVM |
| Backend commit | `8845e6d1f554fb54cd66e2e16f0928f04977ad5e` on `feat/rest-api` |
| Native source commit | `aa34179d6bd5452e777abff53a90514874f7ce04` on `feat/oniro-native` |
| Install | `scripts/dev install dist/charity-cabin.hap` |
| Launch/smoke | `scripts/dev launch --smoke` |

## Remaining verification and submission actions

- Run the available host UI browser workflow on the same donor to capture a visual post-purchase web/native comparison when a browser surface is available.
- Exercise permission-denial/recovery states for the system picker; picker cancellation was verified on the final emulator HAP.
- Stripe test secrets and a compatible Stripe webhook environment were not available; live/hosted checkout was intentionally not exercised.
- A physical phone and participant-recorded video are not available in this workspace. The participant must rehearse and record the demo in [DEMO.md](DEMO.md).
- The platform offline SDK profile is locally accepted but expired; confirm the organizer's artifact-signing expectations and use an appropriate current signing identity for the submitted package if needed.
- Publish the two public-safe repositories and submit their links only after the owner approves publication. Neither repository has been pushed or merged.
