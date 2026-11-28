# Charity Cabin for OpenHarmony and Oniro

Charity Cabin turns recurring gifts into a small, growing cabin. Donors can see how their monthly support is split between causes, collect Glimmers and add NGO-linked furnishings. The native app prioritizes the donor's cabin and its connected Shop and Impact journeys; the existing NGO Studio remains available as an optional route.

The native app brings the existing SvelteKit product to an OpenHarmony phone. The lead hackaTUM 2026 Huawei Challenge theme is **Unification**: the same account and cabin work across web and native, and an Impact postcard can leave the app through the operating system's Files and pasteboard surfaces.

## Screenshots

These are captures from the running web app and Oniro emulator, using synthetic demo accounts.

| Native cabin | Shop preview | Impact postcard |
| --- | --- | --- |
| ![Native Charity Cabin room](evidence/native/cabin.jpg) | ![Native Shop](evidence/native/shop.jpg) | ![Native postcard preview](evidence/native/postcard.jpg) |

![Native room after collecting 25 Glimmers from the live backend](evidence/native/cabin-after-collect.jpg)

| Zoomed and panned cabin | Cabin item details |
| --- | --- |
| ![Native cabin zoom and pan](evidence/native/cabin-zoom-pan.jpg) | ![Native bookshelf details](evidence/native/cabin-item-detail.jpg) |

| Ready cabin upgrade | Cabin restored to the demo baseline |
| --- | --- |
| ![Fireplace upgraded to level three](evidence/native/cabin-fireplace-upgraded.jpg) | ![Seeded donor cabin after restoring its baseline](evidence/native/cabin.jpg) |

| System reduced-motion setting | Final HAP cancellation recovery |
| --- | --- |
| ![OpenHarmony Transition animations setting disabled for the reduced-motion check](evidence/native/system-reduced-motion.jpg) | ![Final HAP returned to the postcard after canceling the file picker](evidence/native/postcard-cancel-recovered.jpg) |

| Unread updates | DKMS news filter |
| --- | --- |
| ![Impact news with two unread posts](evidence/native/impact-news-unread.jpg) | ![Impact filtered to DKMS](evidence/native/impact-news-dkms.jpg) |

| NGO studio | System-saved postcard in Files | Pasteboard summary in Notepad |
| --- | --- | --- |
| ![NGO Studio dashboard](evidence/native/ngo-studio.jpg) | ![Postcard in Downloads](evidence/native/postcard-file.jpg) | ![Summary pasted into Notepad](evidence/native/clipboard-paste.jpg) |

| Final HAP save confirmation | Clipboard copy confirmation | Picker cancellation recovery |
| --- | --- | --- |
| ![Postcard saved successfully](evidence/native/postcard-saved.jpg) | ![Impact summary copied](evidence/native/clipboard-copy.jpg) | ![Picker cancellation returned to the preview](evidence/native/postcard-cancel-recovered.jpg) |

The original product already had the giving model, web cabin, shop, vinyls, impact history and NGO studio. The hackathon work adds the ArkTS/ArkUI client, secure native sessions, a versioned REST API shared with the web business logic, and the system postcard export and pasteboard flow.

## Platform capability and validation target

The postcard is assembled from live `/share` data, captured from ArkUI, encoded as PNG with Image Kit and saved only after the donor chooses a destination through OpenHarmony's `DocumentViewPicker`. A privacy-conscious text summary is sent to the system pasteboard. Both handoffs were exercised in the Oniro emulator: the saved PNG appeared in Files, and Notepad received the copied text. See [DEMO.md](DEMO.md) and [TEST_REPORT.md](TEST_REPORT.md).

The app uses native ArkTS and ArkUI, compiles and targets OpenHarmony SDK 6.1/API 23, declares a minimum API 20, and was tested on Oniro v7.0.4 running OpenHarmony 7.0/API 26 on an x86_64 QEMU phone with KVM. See [ENVIRONMENT_STATUS.md](ENVIRONMENT_STATUS.md) for measured versions and acceleration evidence.

## Screenshots from the existing web app

| Sign in | Cabin | NGO Studio |
| --- | --- | --- |
| ![Web sign-in](evidence/web/sign-in.png) | ![Web cabin](evidence/web/cabin.png) | ![Web Studio](evidence/web/studio.png) |

## Architecture and repositories

This repository owns the native app, Docker toolchain, device tests, evidence and submission materials. The existing SvelteKit application remains the source of truth for users, donor/NGO roles, domain rules, database state, media and web behavior.

- Native repository: `charity-cabin-app`, branch `feat/oniro-native`.
- Tested native source revision: `af366f9b5465e5c6e22271988e7bf731278802cb` on `feat/oniro-native`.
- Backend repository: [abfahrt-hackatum/charity-cabin](https://github.com/abfahrt-hackatum/charity-cabin), branch `feat/rest-api`.
- Tested backend commit: [`8845e6d1f554fb54cd66e2e16f0928f04977ad5e`](https://github.com/abfahrt-hackatum/charity-cabin/commit/8845e6d1f554fb54cd66e2e16f0928f04977ad5e) on `feat/rest-api`.
- Architecture: [ARCHITECTURE.md](ARCHITECTURE.md).
- Native-to-web feature matrix: [FEATURE_PARITY.md](FEATURE_PARITY.md).
- API contract and examples live in the backend's [`docs/openapi.yaml`](https://github.com/abfahrt-hackatum/charity-cabin/blob/8845e6d1f554fb54cd66e2e16f0928f04977ad5e/docs/openapi.yaml) and [`API.md`](https://github.com/abfahrt-hackatum/charity-cabin/blob/8845e6d1f554fb54cd66e2e16f0928f04977ad5e/API.md).

The app asks for a server origin on its connection screen. The emulator default is `http://10.0.2.2:5173`, which reaches the private local bridge; released devices should use a public HTTPS origin. The origin is validated and saved on-device. No machine-specific host address is baked into the UI flow.

The tested backend revision is available on the remote `feat/rest-api` branch to collaborators with access. The native branch is local. Both repositories returned 404 to an unauthenticated GitHub API request. Public access remains an owner action. [Developer setup](DEV_SETUP.md)

## Development setup

Native SDK installation, building, signing, tests and emulator tooling run in the project Docker container. Host prerequisites are Linux x86_64, Docker/Compose, Git and Node/npm for the existing backend. KVM is recommended. Setup details, pinned versions, backend startup, networking and cleanup are in [DEV_SETUP.md](DEV_SETUP.md).

```bash
# Backend checkout (the repositories remain independent)
git clone --branch feat/rest-api https://github.com/abfahrt-hackatum/charity-cabin.git ../charity_cabin
cd ../charity_cabin
npm ci
npm run db:migrate:local -- --persist-to .wrangler/native-demo
CHARITY_CABIN_NATIVE_DEV=1 npm run dev -- --host 127.0.0.1 --port 5173 --strictPort

# In another terminal, from charity-cabin-app
scripts/dev up
scripts/dev bootstrap       # first setup only
scripts/dev emulator start  # starts the persistent API 26 emulator
scripts/dev backend-proxy 5173
scripts/dev doctor
scripts/dev lint
scripts/dev build
scripts/dev artifact
scripts/dev verify dist/charity-cabin.hap
scripts/dev install dist/charity-cabin.hap
scripts/dev launch --smoke
scripts/dev test --timeout 25000
```

The backend's native-demo mode uses isolated local D1/R2 data and no-charge payment behavior. It binds to host loopback; the bridge accepts only the Oniro container's private network address. Do not point the demo app at production data. Test accounts and reset instructions are in the backend README/API docs. Never add signing material, tokens, personal information or private service URLs to either repository.

VS Code tasks mirror the native build, lint, test, install and launch commands. Run `scripts/dev` for device inspection and UI input, screenshots, layout hierarchy, logs and emulator management.

## Build artifact and demo

The signed package is exported to `dist/charity-cabin.hap` (ignored by Git). Its final SHA-256, application version, bundle identifier, SDK, tested commits, install and launch result are recorded in [TEST_REPORT.md](TEST_REPORT.md) after the final artifact has been installed and launched. The exact reproducible operator steps are in [DEMO.md](DEMO.md).

## What is original and what is new

- **Existing Charity Cabin functionality:** recurring gift setup, NGO allocation, donor account state, Glimmers, virtual room, furnishings, shop, NGO vinyls, giving history, community news and NGO management.
- **Challenge contribution:** native OpenHarmony donor screens and services, API-backed sessions, a backend REST surface that reuses existing server logic, and a donor-controlled native postcard handoff. The optional NGO Studio is retained in its current state; operator flows are outside the core submission scope.
- **Simulation:** development checkout is deliberately no-charge; seed accounts, impact history and virtual clock are test data. Real Stripe checkout was not configured or tested, and the HAP has only the Oniro offline development signature.

## HarmonyOS/OpenHarmony/Oniro Platform Feedback

Observed during development on the Oniro x86_64 emulator and SDK 6.1:

- The official App Builder SDK and template built and signed the ArkTS/ArkUI app in an isolated Docker environment. QEMU used KVM with `-enable-kvm -cpu host`; the guest exposed the system Files picker and accepted HDC input and screenshots.
- ArkUI component capture plus Image Kit produced a PNG that the OpenHarmony `DocumentViewPicker` saved to Downloads. The file was visible in Files, and the pasteboard summary was readable in Notepad. These APIs gave the native app a concrete system handoff without broad storage permission.
- The Oniro API 26 TestKit driver found the visible brand text, but its ArkUI `Component.getText()` returned `null`. Removing the redundant text getter and asserting visibility through `waitForComponent` made the launch test reliable. This workaround is specific to the observed emulator/TestKit behavior.
- The API 23 SDK's bundled offline signing profile reported a validity end date in 2023; `oniro-app app verify` still reported the HAP signature valid and the emulator installed the package. This development profile is suitable only for the local verification performed here. The release process needs a current submission-appropriate signing identity.
- A Huawei phone running HarmonyOS 7/API 26 connected over HDC USB. It rejected the emulator HAP with `9568393` during code signature verification. Huawei documents signing an unsigned HAP with a developer certificate and a debug profile that includes the phone. [Huawei CLI signing guide](https://developer.huawei.com/consumer/en/doc/HarmonyOS-Guides/ide-command-line-building-app/)
- A single-stream emulator archive download ran at roughly 0.2–0.4 MB/s. A Docker-local range download with the release SHA-256 verified the same official archive, after which the official emulator installer accepted it. The download workaround and checksum are in [ENVIRONMENT_STATUS.md](ENVIRONMENT_STATUS.md).
- Hvigor reports a duplicate `start_window_background` test resource and two possible-throw warnings in test-only artwork checks; the native test suite passes. The ArkTS linter also emits one INTERNET permission diagnostic although the module manifest declares `ohos.permission.INTERNET`.

The measured setup and phone installation attempt are documented in [ENVIRONMENT_STATUS.md](ENVIRONMENT_STATUS.md) and [TEST_REPORT.md](TEST_REPORT.md). Runtime validation was performed on the Oniro emulator.

## AI and submission transparency

AI was used to help implement and review the project. See [AI_WORKFLOW.md](AI_WORKFLOW.md) for the public-safe prompt summary, agent roles, tool and skill provenance, verification evidence, failed approaches and limitations. Product AI is not present. Source and judge traceability are in [SUBMISSION_CHECKLIST.md](SUBMISSION_CHECKLIST.md). The challenge participant still needs to record and attach the official demo video, publish both repositories and provide the final signing credentials/artifact appropriate to the submission.

## Known limitations

- Several secondary interactions remain implemented but not device-verified; the exact gaps are listed in [FEATURE_PARITY.md](FEATURE_PARITY.md).
- Live Stripe checkout, production deployment and real payments were intentionally not attempted.
- The share sliders save and reload through the API. The current suite passed all 12 tests using a 25-second case limit. The new room badge check confirms that visiting Impact clears the unread badge on return. The 1/7/30-day local demo clock controls have been exercised. Mochi tap feedback follows the system animation-reduction setting; continuous idle wandering is not implemented natively. Cabin pinch, pan, item tap, upgrade, zoom reset and the live collect flow are verified. NGO Studio is optional; its new-reward and multi-level sprite workflow is not required for the donor-focused demo.
- Runtime testing used the Oniro emulator. Physical Huawei installation reached the handset and is blocked on code signing.
- The local HAP uses an offline development signing profile; participant publication/signing and official demo recording remain outstanding.
