# AI Workflow

## Tools used

| Model, agent, MCP server, or Agent Skill | Version or source | Role in the project |
| --- | --- | --- |
| Codex lead agent | GPT-6 model family; exact point release is not exposed in the session | Native application, integration, code review and final verification |
| Three Codex sub-agents | Inherited GPT-6 model family; exact point releases are not exposed | Separate backend/API, container/emulator, and challenge/workshop audit responsibilities |
| Eclipse Oniro app scaffold and development Agent Skills | `eclipse-oniro4openharmony/agent-skills` at `0f878dfbd0ca855e1865fb947cc58de9727dfafd` | Platform development conventions, CLI and SDK verification, emulator and UI testing |
| Codex PDF skill | Documents runtime `26.1123.11515` | Workshop extraction, OCR and slide inspection |
| Codex shell, web, image inspection and computer-use tools (including CUA) | Session runtime; exact build versions not exposed | Source discovery, official documentation, coding, screenshot review, UI hierarchy/device input and available browser-surface inspection |
| omp research lead agent | `deepseek/deepseek-v4-flash`; exact point release not exposed | Challenge/API/product research synthesis and document authoring for the native-integration study |
| Five read-only omp scout sub-agents | Inherited `deepseek/deepseek-v4-flash` | Independent source checks for Path A compliance, Form Kit widgets, notifications/links/calendar/background tasks, intelligence/sensors, and the Charity Cabin data model |

No external MCP server was used. The available shell, repository, image inspection, collaboration and web-search tools were provided by this coding session; exact product build versions were not exposed. No product inference API or AI service is present.

## Important prompts and instructions

- Port the existing Charity Cabin SvelteKit product to native ArkTS/ArkUI for hackaTUM 2026. Derive scope from the working product. Use the same backend services and data through a versioned REST API on the independent backend repository's `feat/rest-api` branch.
- Meet the published Huawei Challenge and verify real emulator user journeys, API 20 minimum, platform capability and the exact signed HAP. Use official Oniro tooling in a persistent, isolated Docker environment.
- Preserve web behavior, existing Git work and repository separation. Use synthetic data and simulated payments only. Commit validated work locally and leave publication, merge and submission to the team.
- This public-safe summary represents the full user request: build Charity Cabin as a native OpenHarmony/Oniro app with verified parity against the existing SvelteKit product, extend that existing backend through a versioned API on `feat/rest-api`, use the official challenge requirements, validate in a containerized emulator and prepare an evidence-backed submission. The original request also specified repository boundaries, security constraints, documented deliverables and no publication without authorization.
- Follow-up owner clarification prioritizes the donor-facing `/room` journey. The existing NGO Studio may remain as-is as an optional native route; further NGO operator workflows are not required for the core submission.
- [AGENTS.md](AGENTS.md) contains the reusable working agreement, including evidence boundaries.

## AI-assisted work log

| Date | Tool/model | Request or task | Generated or changed | Lead review and validation |
| --- | --- | --- | --- | --- |
| 2026-11-28 | Lead Codex agent | Inspect repositories, map the product, implement native client, integrate user journeys and review delegated work | Native ArkTS/ArkUI app, tests, native scripts, screenshots and submission docs | SDK-backed lint/build/tests, API-backed user journeys, system file and pasteboard checks, separate Git review; details in [TEST_REPORT.md](TEST_REPORT.md) |
| 2026-11-28 | Challenge sub-agent | Audit statement, FAQ, template, resources and workshop | Source-traced checklist, brief and demo outline | Rendered all 22 image-only PDF pages and checked OCR against the slides |
| 2026-11-28 | Backend sub-agent | Establish web baseline and implement a shared REST API on `feat/rest-api` | Shared services, token auth, handlers, tests, OpenAPI and backend docs | Baseline passed 61 unit tests and build; repository-wide lint failure reproduced as pre-existing in pitch formatting/Svelte parser. Final API and regression results are recorded in [TEST_REPORT.md](TEST_REPORT.md). |
| 2026-11-28 | Environment sub-agent | Build a reproducible, isolated native loop | Docker toolchain, persistent emulator and bridge | See measured versions, KVM evidence and outcomes in [ENVIRONMENT_STATUS.md](ENVIRONMENT_STATUS.md) |
| 2026-11-28 | Lead Codex agent | Apply the `/room` priority clarification and close final release gaps | NGO reward-list refresh fix, updated scope/evidence docs and current donor screenshots | Rebuilt source commit, zero-error SDK lint, Hypium 7/7, verified and installed final HAP, force-stop session restore, live donor cabin and system picker cancellation recovery. CUA found no active host browser surface; this limitation remains explicit. |
| 2026-11-28 | Lead Codex agent | Resolve the `/room` gesture conflict so a drag can start on a furnishing without losing item taps | Per-sprite pan gestures while zoomed, click suppression after recognized pans, Hypium pinch/pan/tap/reset journey and refreshed cabin/detail screenshots; native commit `a84a91e0f4fdb43a0d5be888c881dc87885f0619` | SDK lint: 0 errors, 1 existing permission diagnostic; full Hypium suite 8/8; manual device hierarchy showed pan from bookshelf with no detail, then tap opened its level/cooldown sheet. The exact exported HAP verified, installed, force-stopped and relaunched on PID 29292, then exercised DocumentViewPicker save/cancel and Pasteboard copy/paste. |
| 2026-11-28 | Lead Codex agent | Verify the ready donor-room upgrade and return the fixture to a reproducible demo state | Captured the level-3 fireplace result; updated room feature parity, test evidence, demo run-of-show and current emulator record | Exact exported HAP upgraded the seed donor's level-2 fireplace for 113 Glimmers (181→68), displayed success feedback and retained the furnishing in the room. The local native-demo fixture was reset through the backend's documented `scripts/demo-reset.sql`; exact HAP relaunch PID 30333 showed the restored level-2 cabin with 221 Glimmers. |
| 2026-11-28 | Lead Codex agent | Complete the donor-room Mochi tap/accessibility response and verify the final platform handoff | Added native squash/lift/settle feedback, the API 23 Accessibility Kit reduction query/state observer with API20 fallback, and Hypium tap-and-settle coverage; native commit `7fd4cc617f8c6a5e77d919465d4d913508645277` | Hypium passed 9/9 with transition animations enabled and disabled; SDK lint had zero errors and the existing INTERNET diagnostic. The final HAP `cdca72ae46d3b49ded2418e7546dcb3831a3452865d7ca39def625d205a687d0` installed/launched as PID 1043, saved a newly named PNG visible in Files, recovered from picker cancellation and pasted new clipboard text into a cleared Notepad note. Emulator preference restored. |
| 2026-11-28 | Lead Codex agent | Finish the donor Settings checks without displacing `/room` as the primary path | Added Hypium native slider drag/save/reload coverage and captured persisted 56/14.7% allocation; exercised 7/30-day clock jumps, Impact history, and the resulting 210 Glimmers. Restored the local demo fixture after these mutations; native commit `aa34179d6bd5452e777abff53a90514874f7ce04`. | Hypium passed 10/10. UI input taps did not move the slider; the official TestKit `PointerMatrix` touch path did and showed the saved allocation after server reload. The donor room is left on its seeded 221-Glimmer state. |
| 2026-11-28 | Lead Codex agent | Keep the donor room visually close to the web app and verify its primary collect action | Updated cabin navigation icons, unread badge and Collect button; captured the refreshed cabin and post-collect state. Native source commit `6f3162b571120739fa7e688a3d2fb6b8c0ea567c`. | Built and signed the exact HAP; lint had 0 errors and the existing INTERNET diagnostic. Latest Hypium run passed 9 tests with no assertion failures and timed out after 15 seconds on the lower-priority Settings slider. On device, Collect called the real API, changed 221→246, displayed “Collected 25 Glimmers.” and hid the action. Restored the local fixture, relaunched the demo room, and smoke confirmed PID 11656 alive with a nonblank screen. No additional agent was used for this focused slice. |

| 2026-11-29 | Lead Codex agent | Put OS sharing first on the donor postcard and keep PNG export as the secondary action | Shared ArkUI PNG renderer, HarmonyOS Share Kit, OS chooser fallback and updated device/docs evidence | Built and signed in Docker. The physical Huawei phone opened the native share sheet, confirmed by owner and app log. Oniro had no share chooser; Save exported a PNG and Back returned to the preview without exporting a second file. |
| 2026-11-29 | omp research lead + five read-only scouts | Research meaningful native HarmonyOS integrations for a Path A submission and recommend one, without implementing it | `NATIVE_INTEGRATION_RESEARCH.md`; updated research disclosure in this file; no application or backend code changed | Official challenge statement, FAQ, README and 22 workshop slides re-read; installed API 23 SDK declarations inspected in Docker; read-only emulator and phone package probes; five independent scoped research results cross-checked; every claim labelled verified, assumed or unverified. |
| 2026-11-29 | omp implementation agent | Implement the approved Cabin widget and local notifications | Form Kit image-only and stats widget variants (transparent current-cabin PNG; baked stats with live image key), publisher, Notification Kit service, Settings controls, route intent and pure tests | SDK lint 0 errors; signed HAP built and installed; 2×2 and 4×4 image cards placed on the Huawei handset and Oniro; phone cards survived force-stop; fast-forward posted one notification; “Open cabin” opened the cabin; `CabinSummary` 4/4. Details in [TEST_REPORT.md](TEST_REPORT.md). |

## Workflow

On 2026-11-29, the lead agent used the project's Oniro CLI to rehearse a donor journey on the previously verified HAP. It used a private VNC stream and FFmpeg for emulator footage and headless Chromium for the same synthetic donor's web room. The agent inspected the 133-Glimmer balance and matching fireplace artwork in both captures, checked the postcard save confirmation and reviewed frames of the captioned local MP4. The participant's official video remains outstanding. [Verification report](TEST_REPORT.md)

The lead agent compared the web and native news flows, added unread counts to the native filters, and found a stale cabin badge during device input checks. A direct API read returned zero unread posts while the rendered badge still showed two. Binding the badge directly to current room state fixed the discrepancy. The agent checked the live DKMS filter, return to All and read-state persistence, and added a Hypium regression case for the badge. [Verification report](TEST_REPORT.md)

The Shop verification found that Previous stayed disabled after advancing. The lead agent bound the shared Shop and vinyl pager controls to the live index, added a Hypium regression, and checked purchase and cancellation on the seeded donor. It compared the native purchase with the same account in Chromium and used a temporary four-month local fixture to verify the locked reward and API rejection. The demo fixture was restored after verification. [Verification report](TEST_REPORT.md)

After the backend rebase, the lead agent compared the new web room features to the native room. It reused the web reward count service in the REST response and implemented the native wall switch using ArkUI Canvas and local Preferences. A test fixture initially unlocked rewards for two NGOs, so the new API test now uses a donor supporting WWF only. Clean local D1 migrations, API tests, emulator controls and screenshots verified the behavior. [Verification report](TEST_REPORT.md)

For the handset, the owner registered the device and requested the Huawei debug certificate and profile. The lead agent matched both to the local signing key and device, signed and verified the build in Docker, installed it over the existing loopback USB HDC server and confirmed launch. Device identifiers and signing files are excluded from version control. [Verification report](TEST_REPORT.md)

### Ideation and architecture

The original team built a recurring-giving experience around a warm, customizable cabin. Codex mapped existing donor and NGO routes and chose Unification as the lead theme. The same account carries the cabin and impact history between web and native. The Impact postcard adds a user-controlled, portable artifact using the operating system.

### Implementation

The backend agent owned REST implementation, the environment agent owned Docker/emulator setup, and the challenge agent audited the official materials. The lead agent owned the native application, coordinated explicit API contracts, and operated the shared emulator serially. Only one agent accessed the stateful emulator at a time. The owner later scoped the core goal to the donor `/room`; the existing NGO Studio stays optional and unchanged in scope. Each repository is reviewed and committed independently.

### Testing and debugging

Report results in [TEST_REPORT.md](TEST_REPORT.md). Feature status changes require observed acceptance checks and evidence. The final backend run passed 61 Vitest tests, type/Svelte check, production build and 7 REST API integration groups. Native SDK lint has zero errors and one permission diagnostic. The current Hypium suite passed all 12 cases using a 25-second case limit. Settings save and reload took 16.82 seconds, which exceeds the earlier 15-second limit. Mochi was tested with the system transition-animation setting on and off. The exact signed HAP verified, installed, launched, and exercised against the local API and system file/clipboard services. The initial TestKit `getText()` assertion was corrected after it returned null on API 26, then rerun successfully. The lead agent reviewed delegated changes. No separate human code review has been recorded. The project owner checked the native share action on the signed Huawei build and reported that it worked.

| Generated work | Review and validation | Record |
| --- | --- | --- |
| Native ArkTS/ArkUI screens, services and tests | Lead agent reviewed the code against the existing UI and REST DTOs, built with SDK 6.1/API 23, ran SDK lint/Hypium, installed the signed artifact, exercised donor/NGO flows, inspected screenshots and checked runtime lifecycle logs. | [TEST_REPORT.md](TEST_REPORT.md), [FEATURE_PARITY.md](FEATURE_PARITY.md), `evidence/native/` |
| Backend shared services and REST API | Lead agent reviewed authentication, roles, ownership, validation and local environment configuration; Vitest, type/Svelte check, production build and compiled Worker API tests ran after implementation. Direct ESLint and changed-file Prettier pass. | Backend `feat/rest-api` commit in [ARCHITECTURE.md](ARCHITECTURE.md); details in [TEST_REPORT.md](TEST_REPORT.md). Combined `npm run lint` fails on unchanged pitch teaching markup. |
| Docker development environment and scripts | Lead agent inspected Compose mounts/networking, live QEMU arguments and `/dev/kvm`, ran `doctor`, host/guest health probes and scripts for build, tests, logs, screenshots, hierarchy and input. | [ENVIRONMENT_STATUS.md](ENVIRONMENT_STATUS.md), [DEV_SETUP.md](DEV_SETUP.md) |
| Challenge checklist, brief and workshop summary | Lead agent reviewed the source-traceable requirements, workshop recommendations and screenshots prepared by the challenge agent. | [SUBMISSION_CHECKLIST.md](SUBMISSION_CHECKLIST.md), [HACKATHON_BRIEF.md](HACKATHON_BRIEF.md) |

## Native integration research (2026-11-29)

This was a research and recommendation task. No application or backend code, manifest, signing configuration or submission record was changed.

### Tools and models

- Lead research agent: omp coding agent, `deepseek/deepseek-v4-flash`. Tools: `read` (local files and URLs), `bash` (Docker/HDC probes and SDK inspection), `web_search`, `write`/`edit` for the two research documents.
- Five read-only `scout` sub-agents, all on the inherited `deepseek/deepseek-v4-flash` model, with `read`/web search only. They had no shell and could not edit files.
- SDK ground truth came from the project's Docker container `charity-cabin-native-oniro-1`, not from model memory: `/oniro/sdk/linux/23/ets` (OpenHarmony 6.1 / API 23), including Form Kit, Notification Kit, Calendar Kit, BackgroundTasks Kit, sensor declarations, and `toolchains/lib/PermissionDefinitions.json`.
- Device ground truth came from read-only HDC probes of the Oniro API 26 emulator and the physical Huawei API 26 phone (package lists and launcher/form packages). No device state was changed for this research.

### Sub-agent scopes and prompts

| Agent | Scoped request | Main output |
| --- | --- | --- |
| `ChallengeAudit` | Confirm Path A vs Path C wording on slides 10–13; list mandatory vs recommended requirements and judging leverage; identify gimmicks. | Path A has no unique deliverables beyond the global list; Path B/C clauses must not be applied; demo recording and public repo are the real blockers. |
| `WidgetResearch` | Verify Form Kit lifecycle/config, card restrictions, permissions, signing, emulator/phone support, refresh limits, samples and demo blockers. | Widget feasible; APIs since API 9; no permission/account; 10 s provider; 50 updates/day; card UI cannot use network or `setTimeout`; runtime addition unverified. |
| `SystemSurfaceResearch` | Verify local notifications, actionable notifications, deep links, HTTPS App Linking, Calendar Kit, Live View, Reminder Agent, WorkScheduler. | Notification/deep link low risk; Calendar medium with region limit; Live View and phone Reminder Agent blocked by AGC approvals; HTTPS App Linking high setup cost. |
| `IntelligenceResearch` | Verify Core Speech/Vision/Scan, Intents Kit, MindSpore Lite, biometrics, location/geofencing. | Speech/Vision/Scan are HMS-only and absent from the OpenHarmony SDK; TTS is China-mainland and needs a voice download; MindSpore is possible but multi-day; biometrics not emulated. |
| `ProductResearch` | Map the donor journey, REST fields, native hook points, backend gaps and uncommitted state. | `/room` already supplies widget data; `/impact` has a write side effect; no widget/notification/deep-link plumbing exists; exact hook files identified. |

### Validation method

1. Read the official challenge statement, README, FAQ and all 22 workshop slides; the PDF has no text layer, so pages were rendered with Poppler and OCR-checked.
2. Treated the installed SDK declarations as the source of truth for API presence and `@since` levels, and cross-checked them against official OpenHarmony/Huawei documentation.
3. Cross-checked permissions against `PermissionDefinitions.json` (grant mode and availability level), not only prose.
4. Used live, read-only package probes to confirm that both the emulator and the phone have form-render, launcher and (on the phone) widget-manager packages.
5. Required each sub-agent to separate verified facts, assumptions and unverified claims, and re-checked the load-bearing claims (Form Kit APIs, permission modes, device packages, backend fields) in the lead session.
6. Scored candidates with the owner's weights (speed 30%, reliability 25%, innovation 20%, user value 15%, native strength 10%) and ran a sensitivity check for the main failure modes.

### Limitations

- No widget was built or added, so runtime rendering/update behavior on either device remains unverified. This is stated explicitly in the research document.
- Some Huawei documentation pages are JavaScript-only; their content was obtained from official OpenHarmony mirrors or search excerpts and is labelled accordingly.
- The physical phone's launcher package list was inspected, but a third-party debug-signed widget was not added.
- The research did not re-run the native test suite or the backend suite; this task changed no code.

### Outcome

`NATIVE_INTEGRATION_RESEARCH.md` recommends a **Cabin home-screen widget (Form Kit)** as the primary integration, an **actionable Glimmer notification + deep link** as the fallback, and a **Calendar giving anniversary** (or sensor parallax) as an optional stretch. Implementation is pending owner approval.

## Unsuccessful approaches

- The workshop PDF's text layer was empty, so the audit used rendered pages and OCR.
- The initial Hypium launch test failed because the API 26 TestKit component wrapper returned `null` from `getText()` for an ArkUI Text node. The test now asserts brand visibility through the successful `waitForComponent` result instead of the redundant getter; the rerun passed 7/7.
- The first native API proxy attempt was routed to an obsolete Cloudflare preview and was rejected for using HTTP. The process was stopped and the official script was pointed to the native-demo Vite server on port 5173; an API health check and actual emulator HTTP session then passed. The local demo explicitly allows HTTP only on this restricted route.
- During NGO Impact verification, the existing API serialized each impact estimate as `{ count, progress }` while the initial native DTO expected a number. Device inspection exposed the mismatch as `[object Object]`; the DTO and rendering were corrected, then the native test/build/sign/install flow and live donor screen were rechecked.
- The first parent `priorityGesture` attempt prevented an item sheet opening on a drag, but also stopped panning when a gesture began on a child furnishing. Returning the room to parallel parent gestures and adding a pan gesture to each furnishing only while zoomed made the pan recognizer available at that hit target. A pan sets a one-sequence click guard; the next Down event clears it so later stationary taps remain selectable. Device input and the final Hypium journey verified both paths.
- During the new negative UI assertion, TestKit `findComponents()` returned `null` when there were no detail labels. The test now treats `null` and an empty list as “no details open.” The full suite then passed 8/8.
- During the final exact-artifact pass, the local Vite development process had stopped. The lead agent restarted it against the existing local demo store, recreated the restricted bridge, confirmed health and exercised the native retry state. No reset or production operation was needed.
- During NGO reward editing, the backend active-state mutation succeeded while an ArkUI keyed row continued to show its prior status. The row key now reflects mutable display fields. The final HAP showed the immediate hidden/active labels on toggle, the API confirmed the final active state, and the full Hypium suite and signed artifact smoke were rerun.
- UI input clicks and scripted drags did not change the giving `Slider` on the emulator, despite the visible component being enabled. A Hypium `PointerMatrix` drag starting at the slider thumb exercised the actual native touch path, changed the split, saved it, and confirmed the API-backed values after reload.

## Known limitations

- Verification is tracked per feature. The official recording and publication require maintainer action.

## Lessons learned

- Keep SDK compatibility, compile version and emulator version separate in the evidence. Verify the minimum API in the built metadata.

## AI feature disclosure

Not applicable. AI was used during development.
