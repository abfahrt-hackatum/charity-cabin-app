# Verification report

Recorded 2026-11-28 and 2026-11-29 against local synthetic data. Results apply to the independent repositories and versions listed below. A test was marked verified only when the listed acceptance behavior was observed.

## Source and environment

| Item | Validated value |
| --- | --- |
| Backend | `../charity_cabin`, branch `feat/rest-api`, commit `a5edf993fb4162ce865c1b5cf10e2c6dff6be326` |
| Native source revision | `146da552e5bd881ea6963196fc62e53aa8ec1e09` on `feat/oniro-native`; includes the cabin wall switch and the Shop reward badge. |
| Backend dependencies | Node/npm lockfile installation; Vite 8.4.0, Wrangler 4.169.0 |
| Native build | Oniro App Builder 0.23.0; OpenHarmony SDK 6.1.0.31 / API 23; command-line tools 5.1.0.840; Hvigor 5.18.5; Java 17.0.21.1 |
| Runtime | Oniro x86_64 v7.0.4, OpenHarmony 7.0.0.39 / API 26; QEMU 7.2.22, 3 vCPUs, 2560 MiB, 432×864; KVM confirmed with `-enable-kvm -cpu host` and open `/dev/kvm` descriptors |
| Network | The fresh rebase fixture ran at `127.0.0.1:5174`. The private bridge connected the emulator origin `10.0.2.2:5173` to that backend. Health returned HTTP 200. |
| Data and payments | All account, giving and purchase checks used local D1/R2 and synthetic accounts. The deployed Worker was checked only through its read-only health endpoint. |

## Web baseline and backend results

| Check | Result | Evidence/notes |
| --- | --- | --- |
| Pre-change backend Vitest baseline | 61 passed, 0 failed | Recorded on the starting `feat/rest-api` baseline. |
| Final `npm test` | 62 passed, 0 failed; 4 test files | Regression suite rerun after API changes. |
| Final `npm run check` | Pass; 0 Svelte/type errors, 0 warnings | Wrangler binding types matched. |
| Final `npm run build` | Pass; Cloudflare adapter completed | Run after type generation; no build errors. |
| Final `npm run test:api` | 8 passed, 0 failed | The compiled Worker runs over HTTP with temporary local D1/R2. The added room reward test checks that unlocking increments the count and purchasing clears it. Covers bearer/session isolation, malformed inputs, roles, onboarding, donor/web consistency, glimmers, shop, time, impact, record player, NGO ownership, post/media lifecycle, reward uploads/deactivation, rate limiting and concurrent wallet spend. |
| `npx eslint .` | Pass after fixing two introduced diagnostics | No ESLint diagnostics remain. |
| `npx prettier --check` on the touched API files | Pass | The five touched files pass Prettier on the rebased backend. |
| Combined `npm run lint` | Fails before ESLint on an unchanged pitch-deck example | The pre-existing `src/routes/pitch/+page.svelte` contains visible `+++` instructional placeholders, which Prettier parses as invalid TypeScript/Svelte syntax. This file was unchanged from the baseline and left intact to preserve the web deck. The starting baseline recorded the same repository-wide lint failure. |
| Existing web smoke/screenshot baseline | Captured before native work | [Sign-in](evidence/web/sign-in.png), [cabin](evidence/web/cabin.png), [shop](evidence/web/shop.png), [impact](evidence/web/impact.png), [Studio](evidence/web/studio.png). A fresh headless Chromium capture also confirmed the same donor's result after the native fireplace upgrade. [Web room after upgrade](evidence/web/cabin-after-native-upgrade.png) |

## Native checks

| Check | Result | Evidence/notes |
| --- | --- | --- |
| Oniro ArkTS lint | Pass, 0 errors; 1 warning | SDK linter asks for `ohos.permission.INTERNET` at the request call although the module manifest declares that permission. Actual native HTTPS/HTTP API requests worked on the emulator. |
| Hypium tests | 13 passed, 0 failed, 0 errors | `scripts/dev test --timeout 25000 --run-timeout 120000` passed all cases. The new wall switch case took 0.52 seconds. The Shop case asserts the seeded reward badge and navigates the offers. |
| Exact HAP build and signature | Pass | Hvigor completed; `scripts/dev verify dist/charity-cabin.hap` reports valid signature, bundle and profile. The SDK's offline `pki_internal` signing profile expired 2023-07-16 and the SDK verifier/emulator do not enforce it. It is OpenHarmony offline development material, not an endorsement for public release without checking organizer signing expectations. |
| Exact HAP install | Pass | `scripts/dev install dist/charity-cabin.hap` installed the exported file on the persistent emulator. |
| Exact HAP launch | Pass | Installed the refreshed `dist/charity-cabin.hap`, force-stopped `org.charitycabin.app`, and ran `scripts/dev launch --smoke`. Process PID 22310 remained alive and produced a nonblank screenshot (score 0.6363). The API-backed room showed 221 Glimmers and 25 ready to collect. |
| Runtime app logs | Pass | After launching the refreshed HAP, `scripts/dev logs -T testTag` returned `Ability onCreate`, `onWindowStageCreate`, `onForeground` and `Succeeded in loading the content` for PID 22310; no errors appeared under that tag. No full system hilog dump is committed because it contains unnecessary device/session detail. |

An early Hypium run failed on a test assertion that called `getText()` on an ArkUI component and received `null`. The test already found the brand in the component tree; the redundant getter was removed. During the cabin gesture test, `findComponents()` returned `null` when there were no matching detail labels; the absence assertion now handles that result. The earlier full suite passed all ten tests. A subsequent 15-second run timed out on the Settings slider. The current suite completed all 13 cases with a 25-second limit. Test compilation also emits a duplicate start-window color resource warning and two “function may throw” warnings in test-only sprite assertions; they do not fail execution.

The web Mochi walks and bounces continuously unless the user prefers reduced motion. The native room now uses OpenHarmony Accessibility Kit's animation-reduction query and state-change event: in the normal setting, a tap squashes, lifts and settles Mochi; with transition animations disabled, it uses a time-limited static pose. The same Hypium tap-and-settle test passed with the system switch enabled (427 ms) and disabled (1,051 ms, including the 900 ms still-pose interval). The emulator setting was restored to enabled afterward. The implementation guards the API 23 query for the app's API 20 minimum and uses the normal tap response if the method is unavailable. Continuous idle wandering remains a native limitation.

During role-based Impact verification, the native DTO initially treated an impact estimate object as a number, which produced `[object Object]` in the donor view. The model now represents `{ count, progress }` explicitly and the UI shows a numeric estimate and progress. Lint, Hypium, rebuild, signature verification, install and the donor Impact screen were all rerun after that fix.

During the final exact-artifact pass, the local Vite process had stopped. The native screen showed its connection recovery state. Restarting Vite against the existing `.wrangler/native-demo` store and recreating the private bridge restored `/api/v1/health` to 200; pressing “Try again” loaded the donor Impact data. No database reset or production operation occurred. The exact final HAP then saved a new postcard through DocumentViewPicker and showed “Postcard saved as PNG.”

During the final NGO reward pass, the backend correctly persisted an active-state toggle, but ArkUI reused the keyed list row and kept displaying the previous label. The row key now includes the mutable reward values. On the rebuilt HAP, toggling the existing reward off showed “Hidden” immediately; toggling it on showed “In shop” immediately, and a direct API read confirmed the restored active state. Reward creation and multi-level artwork editing are still unverified.

## Native end-to-end journeys

All mutations used the isolated development database. There were no real donations, irreversible account actions or production changes.

| Journey | Observed behavior | Evidence |
| --- | --- | --- |
| Donor sign-in and recovery | Seed donor login opens the API-backed cabin. Invalid credentials show a clear error. Sign-out revokes the native session. A newly registered synthetic donor completed onboarding. | [Native cabin](evidence/native/cabin.jpg), [web sign-in baseline](evidence/web/sign-in.png) |
| Session restore | The latest exported HAP was force-stopped and relaunched; it restored the donor session and live `/room` cabin. After the upgrade, demo-clock, and collect journeys, the documented local fixture reset was applied and the exact HAP relaunched to the seeded room with 221 Glimmers. Sign-out from donor and optional NGO accounts cleared the local token and revoked the API session. | [Restored donor cabin](evidence/native/cabin.jpg); latest exact HAP smoke PID 22310; see parity rows AUTH-01–03. |
| Onboarding and simulated gift | Registered a synthetic account, chose Climate and Animals, saw four suggestions, removed one, confirmed a €50 simulated gift and collected 51 welcome Glimmers. The split screen displayed three equal shares. Direct drag injection left those shares unchanged, so onboarding slider gestures remain unverified. | [Matches](evidence/native/onboarding-matches.jpg), [welcome claim](evidence/native/onboarding-welcome-collected.jpg) and [feature matrix](FEATURE_PARITY.md). |
| Cabin and Shop | Read server layers and wallet, opened actual WWF offer, previewed the plant, bought it with Glimmers, and saw its room layer and updated balance. Double-tap and pinch zoom work. One-finger pans from empty space and from a furnishing move the room without selecting the item; a stationary tap still opens its detail sheet. Pinch reset returns to the original size. | [Native cabin](evidence/native/cabin.jpg), [zoomed and panned cabin](evidence/native/cabin-zoom-pan.jpg), [Shop](evidence/native/shop.jpg). |
| Rebased room | The native scene renders the rebased room art and a ready bed upgrade. A wall switch dims the scene and leaves a warm fireplace glow. Force-stop and restart retain night mode. Buying the WWF plant removes the green Shop count while the separate orange Impact count stays visible. | [Day](evidence/native/cabin-rebased-day.jpg), [night](evidence/native/cabin-rebased-night.jpg), [after buying the reward](evidence/native/cabin-rebased-reward-bought.jpg). |
| Room collect action | Tapping Collect submits a real claim, changes the displayed wallet from 221 to 246, hides the action and shows “Collected 25 Glimmers.” Repeated on the current HAP. Restored the isolated fixture and relaunched the exact HAP to the 221/25 demo state. | [Room after collect](evidence/native/cabin-after-collect.jpg), [restored room](evidence/native/cabin.jpg), and `CABIN-03` in the [feature matrix](FEATURE_PARITY.md). |
| Mochi and item details | The exact source build animates a tap through squash/lift/settle. With the system transition-animation setting enabled, Hypium observed its short response and return to rest (427 ms); with it disabled, the static acknowledgment and return passed (1,051 ms). The emulator's original setting was restored. A bookshelf tap displayed its name, level, upgrade cooldown and progress; a pan from the same bookshelf left details closed. The web's continuous idle wandering remains unimplemented natively. | [System animation setting](evidence/native/system-reduced-motion.jpg), [Mochi tap response](evidence/native/cabin-mochi.jpg), [bookshelf detail](evidence/native/cabin-item-detail.jpg); Mochi assertions passed in the current 13-case suite. |
| Ready cabin upgrade | The rebased fixture offers the level 3 bed upgrade. On the exact HAP, collecting 25 Glimmers brought the wallet to 246. Spending 113 changed the bed artwork, displayed “Bed reached level 3” and left 133. Resetting the local fixture and relaunching restored 221 Glimmers and the level 2 bed. The earlier fixture tested a fireplace upgrade. | [Level 3 bed](evidence/native/cabin-rebased-bed-upgraded.jpg), [seeded room](evidence/native/cabin-rebased-day.jpg), [earlier fireplace check](evidence/native/cabin-fireplace-upgraded.jpg). |
| Cross-client state | In the 2026-11-29 rehearsal, Collect changed 221→246 Glimmers on the installed HAP. The level 3 fireplace upgrade changed 246→133. A new browser session for the same synthetic donor loaded `/room`, showed a balance of 133 and rendered the level 3 fireplace. The API integration test separately covers shared web/native state for purchases. | [Native upgrade](evidence/native/cabin-rehearsal-upgrade.jpg), [web room after upgrade](evidence/web/cabin-after-native-upgrade.png), and the `npm run test:api` consistency case. |
| Shop pager and WWF purchase | After Next, Previous now moves the carousel back and disables at the first offer. Horizontal swipe also updates the page. Preview and cancel kept the 246 spendable Glimmers. Buying the 25-Glimmer plant returned to the cabin, placed the plant and reduced the wallet from 221 to 196 with 25 still claimable. The same donor’s web room showed the furnishing and 196. | [Preview](evidence/native/shop-wwf-preview.jpg), [native room](evidence/native/cabin-shop-plant-purchased.jpg), [web room](evidence/web/cabin-after-native-purchase.png), and Hypium `shopPagerMovesForwardAndBack`. |
| Locked WWF reward | A temporary four-month local donor fixture showed “In 1 month” without a buy action. The REST API returned 409 when asked to buy, left the 71-Glimmer balance unchanged and did not place the item. Restored the standard synthetic fixture afterward. | [Locked reward](evidence/native/shop-wwf-locked.jpg) |
| Record player | Earlier tests bought WWF vinyl, saw it in My vinyls, placed it on the player and removed it. The current HAP moves the store from page 1 to 2 with Next, then back to 1 with Previous. Previous disables again on page 1. | [Vinyl](evidence/native/vinyl.jpg) and device hierarchy checks. |
| Impact and postcard | During the earlier postcard verification, viewed live donor totals and allocation, built a preview from `/share`, saved its ArkUI snapshot as PNG using DocumentViewPicker, then canceled a second picker and returned with both actions available and “Save canceled.” feedback. The final HAP saved `my-charity-cabin-final-motion.png` to Download; Files listed it at 397.87 KB. The same HAP copied the aggregate summary to Pasteboard. In Notepad, the prior body was cleared and Ctrl+V inserted the newly copied text. | [Impact](evidence/native/impact.jpg), [final HAP postcard preview](evidence/native/postcard.jpg), [picker screen](evidence/native/postcard-picker.jpg), [save confirmation](evidence/native/postcard-saved.jpg), [cancel recovery](evidence/native/postcard-cancel-recovered.jpg), [copy confirmation](evidence/native/clipboard-copy.jpg), [saved final PNG in Files](evidence/native/postcard-file.jpg), [fresh paste in Notepad](evidence/native/clipboard-paste.jpg). |
| Impact news | The first visit showed two new posts and a WWF filter count of one. DKMS showed only its posts. All restored the WWF post. Returning removed the cabin badge immediately, and revisiting Impact showed no new labels. The direct backend response had already reached zero before the native badge fix. | [Unread and All](evidence/native/impact-news-unread.jpg), [DKMS](evidence/native/impact-news-dkms.jpg), [room after visit](evidence/native/cabin-news-cleared.jpg), and Hypium `clearsCabinNewsBadgeAfterVisitingImpact`. |
| Settings giving split | An earlier Hypium run dragged the native WWF slider, observed the share change from 40%, saved the demo gift, and reloaded with WWF at 56% and the remaining shares at 14.7% each. The current suite repeated the save and reload successfully in 18.93 seconds with a 25-second limit. The test-only local demo mutation was restored with `scripts/demo-reset.sql`. | [Persisted split](evidence/native/settings-split-saved.jpg); earlier Hypium `settingsGivingSliderRespondsToNativeDrag`; `SETTINGS-01` in [feature matrix](FEATURE_PARITY.md). |
| Demo clock | Confirmed the one-, seven- and thirty-day actions. After seven plus thirty days, Impact changed from the seeded €750/5-month state to €900/6 months; the room showed 210 collectable Glimmers and collecting changed the wallet from 221 to 431. Restored the isolated native-demo fixture and relaunched at the seeded room afterward. | [Updated Impact](evidence/native/impact-after-time.jpg), [claimable room](evidence/native/cabin-after-time.jpg), [updated wallet](evidence/native/cabin-after-time-collect.jpg); `SETTINGS-02` in [feature matrix](FEATURE_PARITY.md). |
| NGO Studio | WWF NGO sign-in showed backend totals, monthly supporters, donors and supporter buckets. | [NGO Studio](evidence/native/ngo-studio.jpg). |
| NGO posts/media | Native Studio validated an empty form, created and edited a synthetic post, deleted it, then used the system image picker to upload a PNG-backed post and verified its rendered image before deletion. | [Posts](evidence/native/ngo-posts.jpg), [image post](evidence/native/ngo-media.jpg). |
| NGO impact unit | Edited WWF's impact unit cost from €18 to €19 in the native NGO Studio and verified `GET /ngo` returned 1900 cents. Donor Impact then rendered ≈15 units; restoring the synthetic NGO to €18 returned ≈16 units on the donor screen. Current demo data is restored to €18. | [NGO Studio](evidence/native/ngo-studio.jpg), [Impact](evidence/native/impact.jpg), `NGO-02` in [feature matrix](FEATURE_PARITY.md). |
| NGO rewards | Edited an existing reward, toggled it off and on in the native editor, verified the list switched immediately between “Hidden” and “In shop,” and confirmed the final `active: true` state through the API. | [Active reward](evidence/native/ngo-reward-active.jpg); `NGO-04` in [feature matrix](FEATURE_PARITY.md). New reward creation and multi-level crop upload remain unverified; API authorization and file contract are covered by integration tests. |
| System file and clipboard | On the current HAP, opened the system picker to Download, cancelled it and copied the impact summary successfully. The preceding build saved `charity-cabin-impact-verified.png`. Earlier device checks confirmed a saved PNG in Files and pasted the summary into Notepad. | [Save confirmation](evidence/native/postcard-impact-build-saved.jpg), [picker cancel and recovery](evidence/native/postcard-cancel-recovered.jpg), [prior file in Files](evidence/native/postcard-file.jpg), [paste result](evidence/native/clipboard-paste.jpg). |

The local `dist/charity-cabin-rehearsal.mp4` is a captioned edit of live emulator capture from the preceding release HAP and two comparison stills. It was decoded and visually checked at representative frames. It runs for 43.47 seconds at 1280×960, with H.264 video and no audio. SHA-256 `ca646d0d9a4520ace170d754b875f7a34b5a3916844454de134791ba3a525309`.

## Native artifact record

| Field | Value |
| --- | --- |
| Artifact | `dist/charity-cabin.hap` (ignored by Git) |
| Size | 1,663,208 bytes |
| SHA-256 | `73501fba8107e05e75fb2fc0dabe481e6aa2f4c115be98a941bed0b50075da56` |
| Version | `1.0.0` (`versionCode` 1000000) |
| Bundle identifier | `org.charitycabin.app` |
| SDK/target | OpenHarmony SDK `6.1.0.31`, compile API 23, compatible minimum API 20, target API 23 |
| Validated runtime | Oniro emulator v7.0.4 / OpenHarmony 7.0.0.39 API 26, x86_64 QEMU with KVM |
| Backend commit | `a5edf993fb4162ce865c1b5cf10e2c6dff6be326` on `feat/rest-api` |
| Native source commit | `146da552e5bd881ea6963196fc62e53aa8ec1e09` on `feat/oniro-native` |
| Install | `scripts/dev install dist/charity-cabin.hap` |
| Launch/smoke | `scripts/dev launch --smoke` |

- **Huawei handset artifact** `dist/charity-cabin-huawei.hap`, 1,664,645 bytes, SHA-256 `85dcb37de1e649b21b0546ab7280697222621af5c4c0669401f7526e9847669b`. It uses the same native source, bundle ID and API target.
- **Handset verification** Huawei CLI `verify-app` confirmed the code signature. Containerized HDC installed the exact artifact over USB on HarmonyOS 7/API 26. `aa start -b org.charitycabin.app -a EntryAbility -m entry` succeeded, the process was running, and the app's Server connection screen was visible.
- **Handset profile** The device-bound Huawei debug profile expires December 12, 2026 at 23:33 UTC. This local HAP embeds the debug profile and is for the registered handset. The Oniro HAP remains the emulator artifact.

## Remaining verification and submission actions

- The Huawei handset install and launch passed. Donor sign-in and room interactions on the physical handset remain unverified by this run.
- The deployed HTTPS Worker initially returned HTTP 503. After the deployment fix, its health endpoint returned HTTP 200. On the current HAP, **Server connection** accepted the HTTPS origin after its own health request and showed sign-in. The emulator returned to the private local demo origin afterward. The deployed base is `ecbfd51`. The subsequent room badge API commit was verified locally.

- Exercise permission-denial/recovery states for the system picker; picker cancellation was verified on the final emulator HAP.
- Stripe test secrets and a compatible Stripe webhook environment were not available; live/hosted checkout was intentionally not exercised.
- The participant must record and attach the official demo. [Recording instructions](DEMO.md)
- The platform offline SDK profile is locally accepted but expired; confirm the organizer's artifact-signing expectations and use an appropriate current signing identity for the submitted package if needed.
- The deployed base exists on the remote branch. The tested reward count commit is local. Public access to both repositories, the native branch and submission of the links still require the owner.
