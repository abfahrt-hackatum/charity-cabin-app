# Native integration research — Charity Cabin

Research date: 2026-11-29. Implementation status: **approved and implemented on 2026-11-29.** This document records the pre-implementation research and recommendation; observed results are in [TEST_REPORT.md](TEST_REPORT.md). The research itself changed no application or backend code.

Post-implementation revision: the shipped widget is image-only and shows the complete cabin at 2×2/4×4. The text/balance widget described below is historical.

This document answers one question: **which meaningful native HarmonyOS/OpenHarmony integration should Charity Cabin add for the hackaTUM 2026 Huawei Challenge, given that the submission is a Path A native application and there is very little time left?**

The recommendation is a **Cabin home-screen widget built with Form Kit**, with an **actionable notification + deep-link fallback**, and a **Calendar giving-anniversary stretch**. The full reasoning, source citations and implementation plan follow.

---

## 1. Executive summary

| Item | Result |
| --- | --- |
| Submission path | **Path A — native ArkTS/ArkUI app**, shipped as a `.hap`. Path C (system feature/component) is explicitly out of scope. |
| Lead theme | **Unification** — one donor account and one persisted cabin across web, native app and the home screen. The postcard already covers user-controlled handoff. |
| Recommended integration | **Cabin Widget**: a 2×2/2×4 Form Kit service widget showing the donor's cabin art, Glimmer balance, claimable Glimmers, monthly gift and next-gift hint. Tapping opens the cabin; the widget updates after collect/purchase/upgrade. |
| Why it wins | It is supported by the installed OpenHarmony SDK, needs no new permission, no Huawei account, no AGC approval and no backend change. It creates a persistent OS surface that the web app cannot provide, and it reinforces the existing Unification story. |
| Effort | **4–8 hours** end-to-end including build, sign, install and device verification. Agent-assisted estimate: **4–6 hours**. |
| Fallback | **Actionable Glimmer notification + custom-scheme deep link** via Notification Kit and WantAgent. **2–3 hours**, low risk, works on emulator and phone. |
| Stretch | **Calendar giving anniversary** via Calendar Kit, or **cabin tilt parallax** via Sensor Service Kit. Calendar is the better user-value story; parallax is the lower-risk visual differentiator. Both are optional. |
| Hard blockers to avoid | Live View Kit (HMS-only, AGC entitlement, approved-scenario gate), Reminder Agent on the Huawei phone (AGC open-capability approval, ~8 working days), Core Speech/Vision/Scan Kits (HMS-only, region-limited, not in the OpenHarmony SDK), distributed multi-device continuity (no second test device; emulator distributed testing disabled), biometrics/NFC/camera (not emulated; no product fit). |
| Decision checkpoint | If the widget is not visible and updating on the emulator within **3 hours**, stop and implement the notification fallback. Do not spend the remaining demo/submission time debugging Form Kit. |

**Non-technical submission blockers observed during this audit (unchanged by this research):** the repositories are not yet public, and the participant-recorded demo video is outstanding. Those are 25%-bucket items and should be treated as higher priority than any new integration once the core demo works.

---

## 2. Option A requirements

### 2.1 What Path A is

The workshop deck distinguishes three development paths:

- **Path A — Native app** (slide 10): "ArkTS + ArkUI, or C/C++ platform APIs"; "a mobile application, shipped as a .hap package"; "direct access to device and system capabilities."
- **Path B — Cross-platform app** (slide 10, 12): React Native for OpenHarmony; must still ship the OpenHarmony/HarmonyOS target.
- **Path C — System feature** (slide 10, 13): a ready-to-install application or component that adds or improves a **system capability** without modifying the system itself; may pair ArkTS UI with C/C++ via NDK and Node-API.

Slide 11 adds the Path A expectations: target HarmonyOS or OpenHarmony/Oniro, use a compatible SDK, include reproducible setup/build/launch instructions.

**Consequence for this submission:** Charity Cabin is Path A. It must **not** be judged against Path C's system-component requirements. It does not need to add a system capability, modify or extend the OS, provide a system-component install path, or use the NDK/Node-API. It **does** still need to demonstrate at least one real platform/device/system capability, because that requirement is global, not Path C-specific.

### 2.2 Mandatory requirements (global, therefore mandatory for Path A)

| ID | Requirement | Source |
| --- | --- | --- |
| A1 | Build an innovative system feature or mobile application for an OpenHarmony-based mobile device. | Challenge statement § Challenge; workshop slide 10 |
| A2 | Target HarmonyOS, OpenHarmony or Oniro. | Statement § Technical Requirements; slide 11 |
| A3 | Target API 20 or later; declare API 20 as the minimum where applicable. | Statement § Technical Requirements; slide 9; README "Create a project" |
| A4 | Use an SDK and development environment compatible with the selected platform version. | Statement § Technical Requirements; slide 11 |
| A5 | Run successfully on an OpenHarmony/HarmonyOS/Oniro emulator or compatible physical device. | Statement § Technical Requirements; slide 16 |
| A6 | Include reproducible setup, build, installation and launch instructions. | Statement § Technical Requirements and § Required Deliverables #2; slide 16 |
| A7 | Demonstrate the use or improvement of at least one platform, device or system capability. | Statement § Technical Requirements; slides 8, 11, 14, 18, 20 |
| A8 | Provide public source code. | Statement § Required Deliverables #1; slide 16 |
| A9 | Provide a working `.hap` package. | Statement § Required Deliverables #3; slide 16 |
| A10 | Provide a brief recorded demonstration. | Statement § Required Deliverables #4; slide 16 |
| A11 | Provide a concise architecture and implementation description. | Statement § Required Deliverables #5; slide 16 |
| A12 | Provide `AI_WORKFLOW.md` (used AI during development). | Statement § Use of AI and § Required Deliverables #6; slides 16–17 |
| A13 | Provide extra AI integration documentation **only if** the shipped product includes an AI feature. | Statement § Required Deliverables #7; slide 16 |
| A14 | Add a short README section listing platform issues and what worked well. | Statement § Required Deliverables #8; slide 16 |
| A15 | Keep credentials, signing material, personal data and confidential prompts out of public material. | Statement § Use of AI; slide 17; default AGENTS.md |
| A16 | Lead with Intelligence, Spatialization or Unification; make the connection visible in what the solution does. | Statement § Evaluation Criteria; slide 8, 18 |
| A17 | Score against four equally weighted criteria: innovation/ambition/usefulness, quality of demonstration, technical execution/use of platform, reproducibility/transparency. | Statement § Evaluation Criteria; slide 18 |

**Not applicable from Path C:** system-component delivery, "does not modify the system" proof, system install/verification instructions, privileged/system-app identity, NDK/Node-API requirement. A Path A app may still use system APIs, but it does not need to be a system feature.

### 2.3 Judging leverage

| Criterion | Weight | What the jury asks | Best evidence for Charity Cabin |
| --- | ---: | --- | --- |
| Innovation, ambition and usefulness | 25% | New idea or fresh take; who uses it and why; visible theme; accessibility/inclusion/digital wellbeing; working narrow solution over slides. | A donor cabin that lives on the home screen and grows with recurring giving; one account across web/native/widget; postcard handoff. |
| Quality of demonstration | 25% | Real software, clear what was built during the hackathon, realistic core interaction, labelled simulations, short recording. | Timed demo: web cabin → native cabin → collect/upgrade → widget updates → postcard share. Label the demo clock and simulated payment. |
| Technical execution and use of platform | 25% | Works as described; sensible architecture; failure handling; tests; no secrets/unnecessary permissions; real platform use. | Form Kit widget, Share Kit/file picker, Accessibility Kit, REST/D1 consistency, signed HAP, tests. |
| Reproducibility and transparency | 25% | Build/run from README; emulator and phone; dependencies/versions; commit history and AI workflow; platform feedback. | Docker-only build, exact SDK/API, signed HAP, `AI_WORKFLOW.md`, platform-issues section. |

Slide 20's scoping advice is directly relevant: **pick one capability and make it work end to end; breadth reads as unfinished; build the install path early; record the demo before time runs out; say what is simulated.** That is why this research rejects several impressive-sounding but approval-gated capabilities.

### 2.4 Current compliance snapshot

The existing submission already satisfies the difficult platform parts:

- `compileSdkVersion 23`, `compatibleSdkVersion 20`, `targetSdkVersion 23`, `runtimeOS: "OpenHarmony"` in `build-profile.json5`.
- Signed HAP installed and launched on the Oniro API 26 emulator and on the physical Huawei HarmonyOS 7/API 26 phone.
- Existing platform integrations: Asset Store Kit, Preferences, Network Kit, ArkUI snapshot, Accessibility Kit, Image Kit, Core File Kit picker, HarmonyOS Share Kit with a standard Want chooser fallback, and wallpaper/theme export.
- Shared REST API on the backend `feat/rest-api` branch; web and native read the same D1 state.

The remaining gaps are **publication**, the **official recording**, and the fact that the current platform story is mostly file/share/accessibility rather than a new persistent OS surface. The widget addresses the last gap without disturbing the rest.

---

## 3. Charity Cabin analysis

### 3.1 Product and audience

Charity Cabin turns recurring charitable giving into a cabin the donor builds over time. The donor chooses causes and NGOs, sets a monthly amount (from €10), collects daily Glimmers, buys or upgrades furnishings, reads NGO updates and sees an impact summary. The cabin is the emotional core; the postcard is the portable artifact.

Target audience: people starting or maintaining recurring gifts who want to see what their commitment adds up to. The product is deliberately warm and low-pressure, not a finance dashboard.

### 3.2 User journey

```mermaid
flowchart LR
  signin[Sign in] --> onboarding[Onboarding: causes, NGOs, split, amount]
  onboarding --> cabin[Cabin]
  cabin --> collect[Collect Glimmers]
  cabin --> shop[Shop]
  shop --> buy[Buy / place furnishing]
  buy --> cabin
  cabin --> impact[Impact]
  impact --> postcard[Postcard]
  postcard --> share[System share / save PNG]
  cabin --> settings[Settings]
  settings --> giving[Giving split / demo clock]
```

### 3.3 Architecture

```mermaid
flowchart LR
  web[SvelteKit web app] -->|cookies| services[Shared server services]
  native[ArkTS/ArkUI app] -->|Bearer token /api/v1| services
  services --> d1[(D1)]
  services --> r2[(R2 media)]
  native --> postcard[Postcard PNG]
  postcard --> share[Share Kit / file picker]
```

Native layers (all under `entry/src/main/ets`):

| Layer | Responsibility |
| --- | --- |
| `pages/Index.ets` | Session state, navigation stack, role-based route selection. |
| `screens/` | Sign-in, onboarding, cabin, shop, vinyl, impact, postcard, settings, NGO studio. |
| `viewmodels/` | Session, action state, giving split, Mochi motion. |
| `services/ApiClient.ets` | Origin validation, bearer auth, timeouts, JSON/multipart, typed errors. |
| `models/` | Account, donor, studio DTOs. |
| `platform/` | Session storage, external links, postcard export, wallpaper/theme export, media. |
| `ui/` | Theme, controls, cabin scene, Mochi, charts. |

### 3.4 Data available for a home-screen surface

`GET /api/v1/room` already returns everything a compact widget needs:

| Field | Meaning | Widget use |
| --- | --- | --- |
| `wallet.claimable` | Earned minus collected | "25 ready" badge |
| `wallet.balance` | Collected minus spent | Glimmer balance |
| `wallet.spendable` | Earned minus spent | Optional shop hint |
| `unreadNews` | Unread NGO posts | Optional badge |
| `unlockedRewards` | Newly unlocked rewards | Optional badge |
| `user.name` | Donor name | Greeting / personalisation |
| `user.monthlyAmount` | Monthly gift | "€10 / month" |
| `clock.dayInMonth` | Demo/real clock | "Gift in N days" (`30 - dayInMonth`) |
| `layers[]` | Placed furnishings and upgrades | Room level / artwork choice |

Important backend facts:

- `GET /impact` has a **write side effect**: it sets `newsSeenAt`, so it must not be polled by a widget.
- `GET /room` is heavier than a dedicated summary because it includes the full layer catalog. For this demo that is acceptable because the **main app** fetches it once and caches a small snapshot; the widget never calls the API.
- There is no scheduler, push infrastructure, notification table or device table. Any reminder feature must be local.

### 3.5 Existing platform integrations and what they prove

| Integration | File | Status |
| --- | --- | --- |
| Asset Store Kit bearer storage | `platform/SessionStore.ets` | Working |
| Preferences API origin | `platform/SessionStore.ets` / settings | Working |
| Network Kit REST client | `services/ApiClient.ets` | Working |
| ArkUI snapshot + PNG encode | `platform/PostcardExport.ets` | Working |
| HarmonyOS Share Kit + Want chooser fallback | `platform/PostcardExport.ets` | Working on phone; fallback on emulator |
| DocumentViewPicker save | `platform/PostcardExport.ets` | Working |
| Accessibility Kit reduce-motion query/listener | `screens/Cabin.ets` | Working |
| Wallpaper/theme export | `platform/CabinWallpaper.ets`, `platform/LiveCabinTheme.ets` | Implemented; owner moved on |
| App link opener | `platform/ExternalLink.ets` | Working for outbound links |

The app already proves it can use platform services. The missing dimension is a **persistent, glanceable OS surface** that makes the cabin part of the phone's home screen rather than an app the donor must remember to open.

---

## 4. Platform capability research

### 4.1 Verification method and source hierarchy

Sources were checked in this order:

1. **Installed SDK declarations** inside the project's Docker container: `/oniro/sdk/linux/23/ets` (OpenHarmony 6.1 / API 23), including `@kit.FormKit.d.ts`, `@ohos.app.form.FormExtensionAbility.d.ts`, `@ohos.app.form.formProvider.d.ts`, `@ohos.app.form.formInfo.d.ts`, `@kit.NotificationKit.d.ts`, `@kit.CalendarKit.d.ts`, `@kit.BackgroundTasksKit.d.ts`, `@ohos.sensor.d.ts`, and `toolchains/lib/PermissionDefinitions.json`.
2. **Official OpenHarmony documentation** (`openharmony/docs`, `interface_sdk-js`) for API behavior and constraints.
3. **Official Huawei HarmonyOS documentation** for HarmonyOS-specific gates, AGC approvals and device support.
4. **The actual repositories** for product/API/native integration points.
5. **Live device probes** (read-only): Oniro emulator API 26 and physical Huawei phone API 26 package lists and launcher/form packages.

Claims below are labelled **Verified**, **Assumption** or **Unverified**. A claim is "Verified" only when a source or a read-only device probe directly supports it.

### 4.2 Capability matrix

| Capability | Exact API / Kit | Min API | Permission | OpenHarmony SDK | Emulator | Phone | Account/approval | Verdict |
| --- | --- | ---: | --- | --- | --- | --- | --- | --- |
| Home-screen widget | `@kit.FormKit`: `FormExtensionAbility`, `formProvider`, `formBindingData`, `formInfo`, `postCardAction` | 9 | None for provider | Present | Widgets supported per README; form render service present | Form manager + launcher modules present | None | **Primary** |
| Local notification | `@kit.NotificationKit`: `notificationManager.publish`, `requestEnableNotification` | 9 / 10 | User consent; no publish permission | Present | Supported | Supported | None (no Push Kit) | **Fallback** |
| Actionable notification | `wantAgent.getWantAgent` + `NotificationRequest.wantAgent` / `actionButtons` | 9 | None beyond notification consent | Present | Supported | Supported | None | **Fallback** |
| Custom-scheme deep link | `module.json5` `skills.uris`, `onCreate`/`onNewWant` | 9 | None | Present | Supported | Supported | None | **Fallback component** |
| HTTPS App Linking | `skills.uris` + `domainVerify`, `openLink` | 12 | None | Base mechanism present; `@kit.AppLinkingKit` absent | Unverified | AGC domain registration + manual signing | High | Reject for now |
| Calendar event | `@kit.CalendarKit`: `calendarManager` | 10 | `READ_CALENDAR` / `WRITE_CALENDAR` (user_grant) | Present | Supported per docs; provider presence unverified | Supported | Runtime prompt; China-mainland service limit | **Stretch** |
| Reminder Agent | `@kit.BackgroundTasksKit`: `reminderAgentManager` | 9 | `PUBLISH_AGENT_REMINDER` (system_grant) | Present | Supported from API 20 | **AGC open-capability approval + manual signing** | High | Reject |
| Live View | `@kit.LiveViewKit` (`liveViewManager`) | 11/12 | None documented | **Absent** | No | Yes | AGC entitlement, approved scenario, ~3 working days | Reject |
| On-device speech/vision/scan | `@kit.CoreSpeechKit`, `@kit.CoreVisionKit`, `@kit.ScanKit` | 11+ | Microphone/camera as applicable | **Absent** | No | Yes | HMS-only; region-limited | Reject |
| Sensors (tilt/parallax) | `@kit.SensorServiceKit`: `sensor.on` | 9 | `ACCELEROMETER` (system_grant) | Present | Simulated | Yes | None | Optional stretch |
| Biometric auth | `@kit.UserAuthenticationKit` | 9 | None for auth prompt | Present | **No hardware** | Yes | User enrolment | Reject for demo |
| NFC | `@kit.ConnectivityKit` | 9 | NFC permissions | Present | **No hardware** | Yes | None | Reject |
| Camera | `@kit.CameraKit` | 9 | Camera permission | Present | **No hardware** | Yes | None | Reject |
| Distributed data / multi-device | `@kit.DistributedServiceKit`, distributed KV/data object | 9+ | Distributed permissions | Present | **Distributed testing not supported** | Only one device | Device pairing | Reject |
| WorkScheduler | `@kit.BackgroundTasksKit`: `workScheduler` | 9 | None | Present | Unverified | Yes | Min interval 2 h | Reject for demo |
| File/share/media | Core File Kit, Image Kit, Share Kit | 9+ | User-selected file | Present | Partial | Yes | None | Already used |

### 4.3 Form Kit / service widgets — verified detail

**What it is.** A widget provider is a `FormExtensionAbility` in the app's HAP. The system form manager starts it when the widget is added or refreshed; the launcher (a system app) hosts the rendered card. The main app does not need to be running. The card UI runs as `widget.abc` in the system Form Render Service, isolated per provider.

**Wiring.**

`module.json5`:
```json5
"extensionAbilities": [{
  "name": "CabinFormAbility",
  "srcEntry": "./ets/entryformability/CabinFormAbility.ets",
  "label": "$string:CabinFormAbility_label",
  "description": "$string:CabinFormAbility_desc",
  "type": "form",
  "metadata": [{ "name": "ohos.extension.form", "resource": "$profile:form_config" }]
}]
```

`entry/src/main/resources/base/profile/form_config.json`:
```json5
{
  "forms": [{
    "name": "cabin",
    "displayName": "$string:widget_display_name",
    "description": "$string:widget_desc",
    "src": "./ets/widget/pages/CabinCard.ets",
    "uiSyntax": "arkts",
    "isDefault": true,
    "isDynamic": true,
    "updateEnabled": true,
    "updateDuration": 1,
    "defaultDimension": "2*4",
    "supportDimensions": ["2*2", "2*4"],
    "formConfigAbility": "ability://EntryAbility"
  }]
}
```

**Lifecycle.** `onAddForm(want)` returns initial `formBindingData`; `onUpdateForm(formId)` is called for timed/host refresh and must call `formProvider.updateForm`; `onFormEvent(formId, message)` receives `postCardAction({action:'message'})`; `onRemoveForm(formId)` cleans up. The provider process is cleared after **10 seconds of inactivity**, so callbacks must be fast and idempotent.

**Card UI restrictions (verified):** only ArkUI components/APIs marked for widget capability; no `setTimeout`; no native `.so`; HAR allowed, HSP not; no left/right swipe controls; no `getContext`; data arrives through `@LocalStorageProp` and is serialized to strings; network calls are **not** allowed in the card UI. Network and Preferences access belong in the `FormExtensionAbility`.

**Update policy (verified):** timed refresh is capped at **50 triggers per card per day**, granularity **30 minutes** (`updateDuration: 1`), only while the card is visible, with up to 30 minutes drift. `setFormNextRefreshTime` requires at least **5 minutes**. Active `formProvider.updateForm` has no documented quota. For the demo, app-driven updates are the reliable path; timed refresh is only a safety net.

**Permissions/signing:** no permission for a normal widget provider. No Huawei account, AGC entitlement or system-app identity. The widget is part of the same HAP and uses the same signing material. Only the widget **host** (launcher) needs system privileges.

**Sizes:** phone-safe dimensions are `1*2`, `2*2`, `2*4`, `4*4`; `2*4` is the best demo default. `1*1` is lock-screen only; `2*3`/`3*3` are wearable-oriented. A module can define at most 16 forms.

**Five-tuple warning (verified):** `bundleName + moduleName + abilityName + formName + formDimension` is the widget identity. Changing any of them after a user adds the widget deletes the widget. Freeze names and dimensions before the demo.

**Emulator/phone support (verified at package level):**
- Oniro emulator: API 26; `com.ohos.formrenderservice` and `com.ohos.sceneboard` present; the official README capability table marks **Widgets support ✅**.
- Physical Huawei phone: API 26; `com.ohos.formrenderservice`, `com.ohos.sceneboard`, `com.huawei.hmos.systemmanagerform` present; launcher modules include `formparticle`, `formzoom` and `liveform`.
- **Unverified:** actually adding and rendering our widget on either device. That is the single largest runtime risk and the reason for the 3-hour checkpoint.

**Official samples:**
- OpenHarmony `applications_app_samples` → `code/SuperFeature/Widget/ArkTSCard` (full provider + card + `form_config.json`).
- Huawei `CardInfoRefresh` (formId persistence, message/call refresh, timed refresh).
- OpenHarmony docs: `en/application-dev/form/arkts-ui-widget-configuration.md`, `arkts-ui-widget-creation.md`, `arkts-ui-widget-event-formextensionability.md`, `arkts-form-overview.md`, `arkts-ui-widget-page-overview.md`, `reference/apis-arkui/js-apis-postCardAction.md`.

### 4.4 Notification Kit — verified detail

- `notificationManager.publish(request)` since API 9, **no manifest permission**; notifications are disabled by default and require user consent via `isNotificationEnabled()` then `requestEnableNotification(context)` (API 10). Refusal returns `1600004`; a second call cannot re-show the dialog.
- Action buttons: `wantAgent.getWantAgent` with `START_ABILITY`; put the agent in `NotificationRequest.wantAgent` and/or `NotificationActionButton.wantAgent`. Maximum **2 action buttons** per notification (3 on wearable from API 16).
- Local notifications only work while the app process is alive; delivery after termination needs Push Kit (AGC), which this submission does not need.
- Emulator support: verified in the Notification Kit overview. No AGC/Push requirement for local notifications.
- Constraints: ≤24 retained per app, ≤200 KB per notification, publish/update rate limits. Fine for this product.

### 4.5 App Linking and deep links — verified detail

Two mechanisms share the `skills.uris` manifest element:

| | Deep link (custom scheme) | HTTPS App Linking |
| --- | --- | --- |
| Scheme | any custom, e.g. `charitycabin://` | must be `https` |
| Verification | none | `domainVerify: true` + `/.well-known/applinking.json` |
| Browser-openable | no | yes |
| Account/AGC | none | AGC app, exact domain registration, manual signing |
| Region | global | China mainland only per HarmonyOS docs |
| Risk | low | high |

The base mechanism is in the OpenHarmony SDK (`skills`, `uris`, `openLink` API 12). `@kit.AppLinkingKit` itself is **absent** from the OpenHarmony SDK, so the HarmonyOS-only App Linking Kit features (market redirect, deferred link, aggregate link) cannot be used. `ExternalLink.ets` already calls `context.openLink(url, { appLinkingOnly: false })`, proving `openLink` compiles in this project.

**Recommendation:** if a link is needed, use a **custom scheme** (`charitycabin://cabin`, `charitycabin://impact`) and handle it in `EntryAbility.onCreate`/`onNewWant`. Do not spend demo time on HTTPS App Linking domain verification.

### 4.6 Calendar Kit — verified detail

- `@kit.CalendarKit` → `calendarManager.getCalendarManager(context)`, `createCalendar`, `addEvent`, `editEvent`, `getEvents`.
- Module initial API 10; phone/tablet supported; emulator supported per docs.
- `READ_CALENDAR` and `WRITE_CALENDAR` are **user_grant** permissions; request at runtime with `abilityAccessCtrl.createAtManager().requestPermissionsFromUser`.
- A local app-owned calendar account can be created; events can have `reminderTime` so the system calendar delivers the reminder.
- Documented service region: **China mainland only** (Hong Kong, Macao, Taiwan excluded). This is a real concern for a Munich demo; runtime behavior in Germany is unverified.
- The Oniro emulator may not ship a Calendar provider/UI; the bundle list did not show `com.ohos.calendar`. Treat emulator verification as uncertain.

### 4.7 Reminder Agent — verified detail and why it is rejected

- `reminderAgentManager.publishReminder` since API 9; `PUBLISH_AGENT_REMINDER` is `system_grant`/`normal` in the installed SDK, so no runtime dialog.
- But on **HarmonyOS phones/tablets/2-in-1**, agent reminders are **managed/controlled**: apps cannot use them directly without an AGC "开放能力" application; the documented approval is about **8 working days** and requires manual signing. The doc recommends Calendar Kit instead.
- On the OpenHarmony emulator, the capability is documented from API 20 and may work, but the phone is the demo target. This makes Reminder Agent a poor fallback.
- `WorkScheduler` has no permission but a minimum repeat interval of 2 hours (longer for less-used apps), so it cannot produce a demo-able reminder.

### 4.8 Live View / Live Activity — rejected

- `@kit.LiveViewKit` is **absent** from the OpenHarmony SDK; it is HarmonyOS/HMS-only.
- Third-party use requires an AGC **Live View service entitlement**, an approved scenario, and a regenerated signing profile; the documented review is ~3 working days.
- The approved scenario list is travel/delivery/flight/train/queue/pickup/score/rent/timer/workout/navigation/check-in/express/progress/trade/schedule. A charity/donation flow has no matching scenario, and marketing is prohibited.
- China-mainland only. A local live view is only creatable while the app is in the foreground and is recommended to be updated via Push Kit.
- Verdict: **technically impressive, practically unavailable for this hackathon.**

### 4.9 On-device AI, speech, vision and scan — rejected

- `@kit.CoreSpeechKit`, `@kit.CoreVisionKit` and `@kit.ScanKit` are **not in the OpenHarmony SDK**; they are HMS-only. Importing them cannot compile in the current `runtimeOS: "OpenHarmony"` build.
- Core Speech Kit is China-mainland only; English TTS voice requires a download; offline TTS is the only supported mode. Scan Kit would require a second HarmonyOS-SDK build. The current Docker pipeline cannot resolve these kits.
- MindSpore Lite Kit is present, but a real on-device model would need a bundled model, preprocessing, labels and runtime verification on x86_64 QEMU. That is a multi-day project, not a last-day integration.
- The app already has a meaningful accessibility integration (reduce-motion). Adding a half-working TTS/vision feature would weaken, not strengthen, the accessibility story.

### 4.10 Sensors, biometrics, NFC, camera, distributed — findings

- **Sensors:** `sensor.on(SensorId.ACCELEROMETER/GYROSCOPE)` since API 9; `ACCELEROMETER` is `system_grant`. The Oniro emulator can simulate accelerometer/gyroscope; the phone has real sensors. A subtle cabin parallax is feasible, but it is delight, not a user problem, and must respect reduce-motion.
- **Biometrics:** `UserAuthenticationKit` is present, but the emulator has no biometric hardware. A purchase-confirmation demo could fail on the emulator and requires enrolled biometrics on the phone. Reject for a time-boxed demo.
- **NFC/camera:** emulator has no real hardware (camera test pattern only); no product data model for tags or scanning. Reject.
- **Distributed data/multi-device:** SDK modules exist, but both official emulators mark **distributed feature testing ❌**, and we have only one phone. Cross-device continuity cannot be demonstrated reliably. Reject.
- **WorkScheduler:** no permission, but 2-hour minimum interval; not demo-able.
- **Media/file/share:** already implemented and verified; use as baseline evidence, not as the new integration.

### 4.11 Technical compatibility findings

| Item | Verified value | Implication |
| --- | --- | --- |
| Build SDK | OpenHarmony 6.1.0.31 / API 23 | Form Kit, Notification Kit, Calendar Kit, BackgroundTasksKit present. |
| Compatible SDK | API 20 | `getPublishedRunningFormInfos` (API 20) is usable without a guard. |
| Target SDK | 23 | Fine for all recommended APIs. |
| Runtime | Oniro API 26; Huawei phone API 26 | Forward-compatible. |
| Runtime OS | `OpenHarmony` | HMS-only kits cannot be imported; dynamic `loadNativeModule` is the only escape hatch (used for Share Kit). |
| Widget signing | Same HAP / same profile | No new certificate, no AGC. |
| Phone install | Existing debug-signed HAP installs and launches | Widget extension should travel in the same HAP; verify after adding. |
| Emulator widget support | Official table ✅; `com.ohos.formrenderservice` + `com.ohos.sceneboard` present | Strong but not a runtime proof. |
| Phone widget support | `com.ohos.formrenderservice`, `com.ohos.sceneboard`, `com.huawei.hmos.systemmanagerform` present | Strong; addition of our widget still unverified. |

**Phone build caveat:** the project builds with the OpenHarmony SDK and re-signs the unsigned HAP with the Huawei debug certificate/profile. That is how the current app installs on the phone. The widget is part of the same HAP, so it should inherit this path. Do **not** convert the product to `runtimeOS: "HarmonyOS"` just for the widget; that would add an AGC/product split and risk the working build. If the phone's form host rejects the OpenHarmony-built extension, the fallback is to demo the widget on the emulator and keep the phone demo on the existing app surface.

---

## 5. Integration concepts

### C1 — Cabin home-screen widget (Form Kit)

**What it does.** A 2×4 (and 2×2) home-screen card shows the cabin artwork, Mochi, the donor's Glimmer balance, a "25 ready" claimable badge, the monthly gift and "Gift in N days". Tapping anywhere opens the cabin. The widget refreshes after collect, purchase, upgrade, onboarding, sign-in/out and app foreground.

**User problem.** Recurring giving is easy to forget. The cabin is hidden behind an app icon; a donor may not open it daily, so Glimmers accumulate and the emotional connection weakens. A widget makes the commitment ambient and gives a one-tap return path.

**Journey fit.** It sits between the web cabin and the native cabin as a third surface of the same account. It does not replace any screen; it is a glanceable summary and entry point.

**Platform capabilities.** Form Kit (`FormExtensionAbility`, `formProvider`, `formBindingData`, `postCardAction`), Preferences for the snapshot, ArkUI for the card, Ability Kit for the router action.

**Why native beats web.** A web page cannot be a home-screen widget. This is an OS-level surface with launcher integration, offline rendering and tap-to-app routing. It is exactly the kind of "real use of the platform" the judging criteria reward.

**Option A fit.** It is a native app extension inside the same HAP; it does not modify the system, does not need system-app identity and does not turn the submission into Path C.

**Theme.** Unification — the same donor state appears on web, in the app and on the home screen. Usefulness — the donor sees their commitment without opening the app.

**Judging impact.** Strong on technical execution/use of platform (Form Kit), demonstration (visible persistent artifact), innovation (ambient cabin) and reproducibility (no new backend/account). It does not replace the demo recording or publication work.

**Demo on the phone.** Add the widget to the home screen; show the balance and claimable count; open the cabin, collect; return home; show the updated widget. Optionally force-stop the app first to prove the widget is independent.

**Backend changes.** None for the MVP. The app caches the existing `GET /room` response. A future `GET /api/v1/summary` would be cleaner but is not needed for the demo.

**Native changes.**
- `entry/src/main/module.json5` — add the form extension ability; consider adding `"phone"` to `deviceTypes` alongside `"default"` if the widget does not appear.
- `entry/src/main/resources/base/profile/form_config.json` — new.
- `entry/src/main/resources/base/element/string.json` — widget labels/descriptions.
- `entry/src/main/resources/base/media/` — a widget-sized cabin image (copy/convert `room.webp`).
- `entry/src/main/ets/entryformability/CabinFormAbility.ets` — new provider.
- `entry/src/main/ets/widget/pages/CabinCard.ets` — new card UI.
- `entry/src/main/ets/platform/WidgetSnapshot.ets` — snapshot type, Preferences read/write, publisher.
- `entry/src/main/ets/screens/Cabin.ets` — publish on `setRoom`/load.
- `entry/src/main/ets/pages/Index.ets` — clear/publish on sign-out and foreground.
- `entry/src/main/ets/entryability/EntryAbility.ets` — optional `onNewWant` routing; not required for tap-to-open.
- `entry/src/test/WidgetSnapshot.test.ets` — pure encode/decode test.

**Effort.** 4–8 hours; agent-assisted 4–6 hours.

**Prerequisites.** API 23 SDK (present), existing signing (present), emulator/phone (present). No account, no permission, no backend.

**Risks and fallback.** Widget runtime on the Oniro image is not yet proven; the card is hard to debug; the provider has a 10-second lifetime; the five-tuple is fragile; the phone's launcher may not list the widget for a debug-signed OpenHarmony build. Checkpoint: 3 hours. If not visible/updating, switch to C2.

### C2 — Actionable Glimmer notification + deep link (Notification Kit + WantAgent)

**What it does.** When the donor has claimable Glimmers, the app posts a local notification: "25 Glimmers are ready in your cabin." A button/tap opens the cabin through a custom-scheme deep link. It can be triggered when the app goes to background, after a collect (next-day reminder copy), or from a Settings "Test reminder" action for the demo.

**User problem.** The donor needs a timely nudge and a one-tap path back to the daily habit. This is a real re-engagement surface, not a decorative notification.

**Journey fit.** It complements the widget: the widget is ambient; the notification is timely. It also proves notification permission handling and system-shade integration.

**Platform capabilities.** Notification Kit (`publish`, `isNotificationEnabled`, `requestEnableNotification`), Ability Kit (`wantAgent`, `Want`), custom-scheme `skills.uris`, `onCreate`/`onNewWant`.

**Why native.** The notification shade, action buttons and deep link are OS surfaces unavailable to the web app.

**Option A fit.** Native app capability; no system feature.

**Theme.** Unification (continuity from notification to cabin) and Intelligence (contextual, state-aware nudge).

**Judging impact.** Good reliability/platform evidence; lower innovation than the widget. It is the safest way to show another OS surface.

**Demo.** Tap "Notify me" in Settings (or background the app with claimable Glimmers); show the notification in the shade; tap it; the cabin opens. Label it as a local notification, not push.

**Backend changes.** None.

**Native changes.** `module.json5` (custom scheme skill), `EntryAbility.ets` (`onCreate`/`onNewWant`), `pages/Index.ets` (route intent), a small `platform/GlimmerNotice.ets`, and a Settings action.

**Effort.** 2–3 hours.

**Prerequisites.** Notification consent; no AGC. Works on emulator and phone.

**Risks.** User denial; local-only (no delivery after termination); notification permission dialog can interrupt the demo; immediate trigger is less compelling than a scheduled reminder. This is still the best fallback because it is visible, low-risk and fast.

### C3 — Calendar giving anniversary (Calendar Kit)

**What it does.** A Settings/Impact action writes a recurring monthly event to an app-owned calendar account: "Charity Cabin giving day — €10 to WWF" with a reminder. The donor sees the commitment in their system calendar.

**User problem.** Donors forget the giving date and how much is committed; a calendar event supports financial planning and reduces surprise.

**Journey fit.** It extends Settings/Impact into the donor's existing planning surface.

**Platform capabilities.** Calendar Kit (`getCalendarManager`, `createCalendar`, `addEvent`), runtime permissions.

**Why native.** The system calendar and its reminders are OS data, not web data.

**Option A fit.** Native app writing user-authorized system data; no system modification.

**Theme.** Unification (the giving commitment appears in the donor's calendar) and usefulness.

**Judging impact.** Moderate; a real system-data integration, but less visually distinctive than the widget.

**Demo.** Tap "Add giving day to Calendar"; open the Calendar app; show the event and reminder.

**Backend changes.** None; derive the next date from `/room.clock` or `/impact.nextGiftInDays`.

**Native changes.** `module.json5` permissions, a `platform/GivingCalendar.ets`, a Settings action, and permission handling.

**Effort.** 3–5 hours.

**Risks.** Runtime permission prompt; documented China-mainland service limit; Calendar provider may be absent on the emulator; not core to the cabin. Keep as a stretch only if the widget and fallback are done.

### C4 — Cabin tilt parallax (Sensor Service Kit)

**What it does.** A subtle multi-layer parallax in the cabin scene responds to device tilt, making the room feel like a physical space. It respects the existing reduce-motion setting.

**User problem.** Delight and spatial presence; it strengthens the emotional connection to the cabin. It is not a functional problem-solver, so it risks reading as a gimmick.

**Journey fit.** The cabin is already the core spatial surface; this deepens it.

**Platform capabilities.** `@kit.SensorServiceKit` (`sensor.on` accelerometer/gyroscope), ArkUI animation.

**Why native.** Real device motion is a native sensor capability; the web cannot match it reliably.

**Option A fit.** Native app; no system feature.

**Theme.** Spatialization. Combining themes is allowed when it serves a purpose, but the submission currently leads with Unification; adding Spatialization could dilute the narrative.

**Judging impact.** Visual "wow" on the phone; low user value; battery/motion-sensitivity concerns.

**Demo.** Tilt the phone; the cabin layers shift; turn on reduce-motion to show the accessible fallback.

**Backend changes.** None.

**Native changes.** `ui/CabinScene.ets` / `screens/Cabin.ets` and a small sensor service.

**Effort.** 3–5 hours.

**Risks.** Subtle on video; motion sickness; battery; perceived gimmick. It is a better second stretch than a third system-data feature only if the demo needs visual differentiation.

### C5 — HTTPS App Linking from web/postcard to native cabin

**What it does.** A link such as `https://<backend>/open/cabin` opens the native cabin or a specific furnishing, with a browser fallback.

**User problem.** Continuity from a web session or a shared link into the app.

**Journey fit.** It supports Unification, but the product deliberately has **no public share URL** today, so there is no existing link to upgrade.

**Platform capabilities.** `skills.uris`, `domainVerify`, `openLink`, `.well-known/applinking.json`, AGC domain registration.

**Why native.** Cross-app link routing is an OS capability.

**Option A fit.** Native app.

**Theme.** Unification.

**Judging impact.** Theoretically strong for Unification, but the setup cost is high and the product lacks a public link surface.

**Demo.** Open a link from the browser; the app opens the cabin.

**Backend changes.** `.well-known/applinking.json`, a web route, AGC domain registration.

**Native changes.** Manifest skills, `domainVerify`, `onCreate`/`onNewWant`, route mapping.

**Effort.** 4–8 hours, plus external setup.

**Risks.** AGC app ID, exact domain, manual signing, China-mainland limitation, 24-hour revalidation, no public share URL. Reject for this hackathon; a custom-scheme deep link inside C2 captures most of the demo value at a fraction of the risk.

### C6 — Live View / live activity (rejected)

**What it would do.** A lock-screen/status-bar live activity showing "Glimmers ready" or a giving countdown.

**Why it is rejected.** HMS-only SDK; AGC Live View entitlement (~3 working days); approved-scenario gate that excludes charity/donation flows; China-mainland only; no OpenHarmony compile. This is exactly the kind of impressive-but-unavailable feature slide 20 warns against.

### C7 — On-device AI narration / scan (rejected)

**What it would do.** TTS narration of the impact summary or a Scan Kit QR flow.

**Why it is rejected.** Core Speech/Vision/Scan Kits are HMS-only and absent from the OpenHarmony SDK; Core Speech is China-mainland only and needs an English voice download; Scan Kit needs a second HarmonyOS-SDK build. MindSpore Lite is present but requires a model pipeline. High effort, high demo risk, and the app's existing accessibility integration is already meaningful.

### C8 — Reminder Agent daily nudge (rejected)

**What it would do.** A system reminder at a chosen time to collect Glimmers.

**Why it is rejected.** On the Huawei phone, agent reminders are controlled by AGC open-capability approval (~8 working days) and manual signing. It may work on the emulator but cannot be relied on for the phone demo. Use a local notification instead.

### C9 — Cross-device continuity / distributed data (rejected)

**What it would do.** Continue the cabin from phone to tablet/PC or share live state across devices.

**Why it is rejected.** Both official emulators mark distributed feature testing ❌; we have one phone; pairing and account setup are unverified. It is the purest Unification story but not demonstrable in the remaining time.

### C10 — Biometric purchase confirmation / NFC / camera (rejected)

**What it would do.** Require fingerprint/face for a purchase, tap an NFC tag, or scan a QR.

**Why it is rejected.** No biometric hardware or NFC/camera in the emulator; no product data model for tags/scanning; purchase confirmation adds friction to the demo. Not worth the risk.

---

## 6. Weighted decision matrix

Weights: implementation speed/feasibility 30%, reliability on the actual phone 25%, innovation/judging impact 20%, genuine user value 15%, strength of native platform integration 10%. Scores are 1–10. These are internal decision scores, not predicted jury scores.

| Candidate | Speed 30% | Reliability 25% | Innovation 20% | User value 15% | Native strength 10% | Weighted total | Verdict |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| **C1 Cabin widget (Form Kit)** | 7 | 8 | 8 | 8 | 9 | **7.80** | **Primary** |
| **C2 Notification + deep link** | 9 | 9 | 4 | 6 | 7 | **7.35** | **Fallback** |
| C4 Tilt parallax (sensors) | 6 | 8 | 6 | 4 | 7 | 6.30 | Stretch alternate |
| C3 Calendar giving anniversary | 6 | 5 | 6 | 7 | 7 | 6.00 | Stretch |
| C8 Reminder Agent | 7 | 4 | 4 | 6 | 7 | 5.50 | Reject (AGC gate) |
| C10 Biometric confirmation | 6 | 3 | 4 | 5 | 7 | 4.80 | Reject (no emulator hardware) |
| C7 On-device AI narration | 3 | 3 | 7 | 6 | 7 | 4.65 | Reject (HMS/region) |
| C5 HTTPS App Linking | 4 | 4 | 5 | 5 | 6 | 4.55 | Reject (AGC/domain) |
| C6 Live View | 2 | 2 | 7 | 4 | 9 | 4.00 | Reject (entitlement/scenario) |
| C9 Distributed continuity | 1 | 1 | 8 | 6 | 9 | 3.95 | Reject (no second device) |

### 6.1 Why the scores are what they are

- **C1 speed 7, not 9:** Form Kit is well documented, but a first widget involves manifest/config/page/provider work and is not debuggable. The 3-hour checkpoint is part of the score.
- **C1 reliability 8, not 10:** the framework and device packages are present; actual rendering/addition is unverified. That is the main residual risk.
- **C2 speed/reliability 9:** Notification Kit and WantAgent are simple, present in the SDK, supported on both targets, and need only user consent. Its innovation/user-value scores are lower because it is a standard pattern and only fires locally.
- **C3 reliability 5:** runtime permissions, China-mainland service limitation, and uncertain emulator provider.
- **C4 reliability 8, user value 4:** sensors work, but the feature is delight rather than a solved problem.
- **C5/C6/C7/C8/C9/C10** are penalized for approval gates, missing SDKs, missing hardware or missing devices, consistent with the brief's instruction to reject unavailable SDKs, privileged permissions, lengthy approvals, extra hardware and unreliable demos.

### 6.2 Sensitivity

- If the widget cannot be added on the emulator by the 3-hour checkpoint, **C2 becomes the primary** and the widget moves to "attempt only if time remains."
- If the phone launcher does not list the widget but the emulator does, demo the widget on the emulator and keep the phone demo on C2. Do not convert the build to HarmonyOS just for the widget.
- If Calendar Kit fails its runtime permission or region check, use **C4 parallax** as the visual stretch instead.

---

## 7. Primary recommendation — Cabin Widget

### 7.1 Recommendation

Implement **C1, the Cabin home-screen widget**, as the single new native integration. It is the best combination of genuine user value, visible platform use and feasible implementation on the current SDK. It also strengthens the existing Unification story without requiring a second device, a Huawei account, an AGC approval, a new backend service or a risky permission.

This recommendation was approved and implemented. The executable plan for C1 plus the notification fallback is in [NATIVE_INTEGRATION_IMPLEMENTATION_PLAN.md](NATIVE_INTEGRATION_IMPLEMENTATION_PLAN.md); observed results are in [TEST_REPORT.md](TEST_REPORT.md).

### 7.2 Proposed user experience

1. The donor installs/opens Charity Cabin and signs in; the cabin loads.
2. On the home screen, the donor long-presses the app icon (or uses the in-app "Add cabin widget" action) and adds the **Cabin** widget at 2×4.
3. The widget shows:
   - the cabin room artwork with Mochi;
   - the donor's Glimmer balance;
   - a "25 ready" pill when `claimable > 0`;
   - "€10 / month" and "Gift in 12 days";
   - a small "Charity Cabin" label.
4. Tapping the widget opens the app; the donor lands on the cabin (or the last screen if the app was already open; the MVP does not force navigation).
5. The donor collects Glimmers, buys/upgrades a furnishing, or changes settings; the widget updates within a second or two while the app is in the foreground, and on the next app foreground/periodic refresh otherwise.
6. If the donor signs out, the widget switches to a signed-out state: "Open Charity Cabin to sign in."
7. If the app is force-stopped, the widget still renders the last snapshot; it does not need the app process.

### 7.3 Architecture and data flow

```mermaid
flowchart LR
  room[GET /api/v1/room] --> cabin[Cabin.ets]
  cabin -->|setRoom| snap[WidgetSnapshot\nPreferences]
  snap -->|read| provider[CabinFormAbility]
  provider -->|formBindingData| card[CabinCard.ets]
  cabin -->|publish| updater[WidgetPublisher\nformProvider]
  updater -->|updateForm| card
  card -->|router| app[EntryAbility]
  app --> cabin
```

Data flow:

1. `Cabin.load()` fetches `/room` and calls `setRoom(room)`.
2. `setRoom` writes a compact `WidgetSnapshot` to Preferences (no token, no email, no full DTO).
3. `WidgetPublisher` enumerates the app's running forms with `formProvider.getPublishedRunningFormInfos()` and calls `updateForm(formId, formBindingData.createFormBindingData(snapshot))`.
4. If the app is not running, `CabinFormAbility.onAddForm`/`onUpdateForm` reads the same Preferences snapshot and returns it.
5. The card renders strings from `@LocalStorageProp`; it never calls the network or reads Preferences.
6. A tap uses `postCardAction({ action: 'router', bundleName, abilityName: 'EntryAbility' })`.

### 7.4 Exact files likely to change

| File | Change |
| --- | --- |
| `entry/src/main/module.json5` | Add `CabinFormAbility` under `extensionAbilities` with `type: "form"` and `ohos.extension.form` metadata. Consider `deviceTypes: ["default", "phone"]`. |
| `entry/src/main/resources/base/profile/form_config.json` | New: form name `cabin`, `src` `./ets/widget/pages/CabinCard.ets`, `uiSyntax: "arkts"`, `isDefault: true`, `isDynamic: true`, `updateEnabled: true`, `updateDuration: 1`, `defaultDimension: "2*4"`, `supportDimensions: ["2*2","2*4"]`. |
| `entry/src/main/resources/base/element/string.json` | Add `widget_display_name`, `widget_desc`, `CabinFormAbility_label`, `CabinFormAbility_desc`, signed-out copy. |
| `entry/src/main/resources/base/media/cabin_widget.webp` | New widget-sized cabin image (copy/convert `rawfile/room.webp`; keep under the card image limits). |
| `entry/src/main/ets/entryformability/CabinFormAbility.ets` | New provider: `onAddForm`, `onUpdateForm`, `onFormEvent`, `onRemoveForm`, `onAcquireFormState`. |
| `entry/src/main/ets/widget/pages/CabinCard.ets` | New card UI; self-contained; `@Entry(storage)`, `@Component`, `@LocalStorageProp` strings, `postCardAction`. |
| `entry/src/main/ets/platform/WidgetSnapshot.ets` | New: snapshot interface, defaults, Preferences read/write, `publishRoom`, `clear`, `read`. |
| `entry/src/main/ets/screens/Cabin.ets` | Call `WidgetSnapshot.publish(context, room)` in `setRoom` or after `load`; keep it non-blocking and failure-tolerant. |
| `entry/src/main/ets/pages/Index.ets` | Clear/publish the snapshot on sign-out; optionally handle a pending widget route. |
| `entry/src/main/ets/entryability/EntryAbility.ets` | Optional: log/handle `onNewWant`; not required for tap-to-open. |
| `entry/src/test/WidgetSnapshot.test.ets` | Pure unit test for snapshot encoding/decoding and defaults. |
| `entry/src/ohosTest/ets/test/Index.test.ets` | Optional: no widget UI coverage possible; keep existing tests untouched. |

### 7.5 Implementation steps and effort

| Step | Work | Estimate |
| --- | ---: | ---: |
| 1 | Add `module.json5` extension, `form_config.json`, strings; pick/freeze the five-tuple. | 45 min |
| 2 | Add `WidgetSnapshot` with a compact, privacy-safe shape; write/read Preferences; unit test. | 60 min |
| 3 | Add `WidgetPublisher` using `getPublishedRunningFormInfos` + `updateForm`; swallow/skip errors when no forms exist. | 45 min |
| 4 | Build `CabinCard.ets`: 2×2 and 2×4 layouts, cabin image, balance, claimable pill, monthly/next-gift line, accessibility text, tap action. | 120 min |
| 5 | Hook `Cabin.setRoom` and `Index` sign-out/foreground; ensure no blocking of the main UI. | 45 min |
| 6 | Build/sign/install on the emulator; fix manifest/config/build issues. | 60 min |
| 7 | Add the widget, verify updates, force-stop, reboot, screenshot; repeat on the phone if available. | 60 min |
| **Total** | | **~7.5 h** (agent-assisted 4–6 h) |

### 7.6 Acceptance criteria

1. The signed HAP still installs and launches on the Oniro API 26 emulator and the Huawei API 26 phone.
2. The system widget picker lists **Cabin** with a 2×4 and 2×2 option; the widget can be added to the home screen.
3. The widget renders the cabin image, donor Glimmer balance, claimable count, monthly amount and next-gift hint.
4. After collecting Glimmers in the app, the widget shows the new balance/claimable count within ~2 seconds.
5. After a purchase or upgrade that changes the wallet/room, the widget reflects the new state on the next app foreground.
6. Tapping the widget opens Charity Cabin without a crash.
7. Force-stopping the app does not blank the widget; it shows the last snapshot.
8. Signing out switches the widget to a signed-out state and does not expose the previous donor's balance.
9. No new dangerous permission is requested; no token, email or full room DTO is stored in the widget snapshot.
10. The card has an accessibility label and remains readable at 2×2 and 2×4.

### 7.7 Physical-device verification procedure

**Build and install**

```sh
scripts/dev build
scripts/dev artifact
scripts/dev verify dist/charity-cabin.hap
scripts/dev install dist/charity-cabin.hap
scripts/dev launch --smoke
```

For the phone, use the existing private helper (if still present) or the documented Huawei signing procedure:

```sh
scripts/dev build && bash /tmp/charity-install-fullscreen-phone.sh
sha256sum dist/charity-cabin-huawei-room.hap
```

**Add the widget**

- Emulator/phone: long-press the Charity Cabin app icon → widget/card management → add **Cabin** 2×4. If the launcher does not expose it, use the in-app `formProvider.openFormManager` action (API 18) from Settings as a demo shortcut.
- If the widget is missing: check `bm dump -n org.charitycabin.app` for the form extension, `hilog` for `CabinForm`, and `unzip -p dist/charity-cabin.hap module.json` for the extension entry.

**Verify behavior**

1. Sign in with the seeded donor; note the balance and claimable count.
2. Go home; confirm the widget shows the same values.
3. Open the cabin; collect; return home; confirm the widget updates.
4. Buy/upgrade an affordable item; return home; confirm the wallet/room state.
5. Force-stop the app; confirm the widget still renders the last snapshot.
6. Reboot the emulator/phone; confirm the widget persists.
7. Sign out; confirm the widget shows the signed-out state.
8. Capture screenshots: widget on home screen, pre-collect, post-collect, signed-out.
9. Check `scripts/dev logs -T CabinForm` for provider errors.

**Evidence to record**

- HAP SHA-256, install/launch result, widget screenshots, balance before/after, force-stop result, phone result (if used).
- Explicitly mark any emulator-only or phone-only result; do not claim phone widget behavior if it was not observed.

### 7.8 Demonstration narrative (30–40 seconds)

> "Recurring giving is easy to forget. Charity Cabin now lives on the home screen. This is the donor's cabin, their Glimmer balance, and 25 Glimmers ready to collect. I tap the widget, open the cabin, collect — and back home, the widget has already updated. The same account and the same cabin are on the web. The widget is built with HarmonyOS Form Kit; it is not a web view, and it keeps working when the app is closed."

### 7.9 Blockers and fallback strategy

| Blocker | Likelihood | Mitigation |
| --- | --- | --- |
| Widget does not appear in the Oniro launcher | Medium | Check `form_config.json`, extension metadata, `deviceTypes`; try `openFormManager`; if still missing, switch to C2 at the 3-hour checkpoint. |
| Widget appears but does not render the image | Medium | Use a converted PNG/WebP in `resources/base/media`; avoid `$rawfile` in the card; simplify to a solid background + Mochi if needed. |
| `updateForm` fails because no running forms are returned | Medium | Also persist form IDs from `onAddForm` and update them directly; fall back to `getPublishedRunningFormInfos`. |
| Provider cannot read Preferences | Low | Use a small JSON file in `context.filesDir` instead; both UIAbility and FormExtensionAbility share the app sandbox. |
| Phone launcher does not list the widget | Medium | Demo on emulator; keep phone demo on the existing app + C2. Do not convert the build to HarmonyOS. |
| Card UI API unsupported | Low | Stick to `Stack`, `Column`, `Row`, `Text`, `Image`, `Blank`, `Button`, `Progress`; no `setTimeout`, no network, no custom drawing. |
| Time runs out | Medium | The fallback is independent and can ship alone. |

---

## 8. Fallback recommendation — Actionable Glimmer notification + deep link

### 8.1 Recommendation

If the widget misses the 3-hour checkpoint, implement **C2**. It is the fastest way to add a second OS surface with a visible, reliable demo.

### 8.2 UX

- On first use (or from Settings), request notification consent.
- When the app detects `wallet.claimable > 0` and goes to the background, post a local notification:
  - title: "Your cabin is waiting"
  - text: "25 Glimmers are ready to collect."
  - action button: "Open cabin".
- Tapping the notification or button opens Charity Cabin through `charitycabin://cabin`.
- A Settings "Send a test reminder" action posts the same notification immediately for the demo.

### 8.3 APIs and configuration

- `@kit.NotificationKit`: `isNotificationEnabled`, `requestEnableNotification(context)`, `publish`.
- `@kit.AbilityKit`: `wantAgent.getWantAgent({ actionType: START_ABILITY, ... })`.
- `module.json5`: a second `skills` object on `EntryAbility` with `actions: ["ohos.want.action.viewData"]`, `entities: ["entity.system.browsable"]`, `uris: [{ scheme: "charitycabin", host: "cabin" }]`.
- `EntryAbility.onCreate` / `onNewWant`: parse `want.uri` and store a pending route.
- `pages/Index.ets`: consume the pending route and open the cabin.

### 8.4 Effort and acceptance

- Effort: **2–3 hours**.
- Acceptance: notification permission dialog appears; notification is visible in the shade; action button opens the cabin; denial is handled without a crash; no push/AGC dependency; works on emulator and phone.

### 8.5 Risks

Notification denial; local-only delivery; the notification is immediate rather than scheduled. These are acceptable for a fallback because the demo can trigger it explicitly and label it honestly.

---

## 9. Optional stretch

### 9.1 Preferred stretch — Calendar giving anniversary (C3)

Add a "Add giving day to Calendar" action in Settings or Impact. It writes a recurring monthly event with a reminder to an app-owned calendar account. It is a genuine system-data integration with clear user value.

**Only attempt if:** the primary/fallback is verified, the calendar permission prompt works on the phone, and the Calendar app shows the event. If the China-mainland service limit or a missing provider blocks it, drop it without regret.

**Effort:** 3–5 hours.

### 9.2 Alternate stretch — Cabin tilt parallax (C4)

If the demo needs a visual differentiator more than another data integration, add a subtle sensor-driven parallax to the cabin, gated by the existing reduce-motion setting. It addresses Spatialization and is low-risk on the phone/emulator, but it is delight rather than a solved problem. Do not let it delay the demo recording.

**Effort:** 3–5 hours.

---

## 10. Verification and demonstration plan

### 10.1 Requirement-to-evidence map

| Requirement | Evidence to capture after implementation |
| --- | --- |
| API 20 minimum / compatible SDK | `build-profile.json5`; built HAP metadata; `scripts/dev verify` |
| Runs on emulator | Install/launch log, widget screenshot on API 26 |
| Runs on phone | Install/launch log, widget screenshot on HarmonyOS 7/API 26 |
| Platform capability | Form Kit extension in HAP; widget on home screen; update after collect |
| Reproducibility | Updated README/DEV_SETUP notes; exact HAP SHA-256; code paths |
| Architecture | This document + `ARCHITECTURE.md` update after implementation |
| AI workflow | This research section in `AI_WORKFLOW.md` |
| No unnecessary permissions | `module.json5` diff: no new dangerous permission for the widget |
| Honest simulation | Label demo clock/payments; label widget as local snapshot, not push |

### 10.2 Commands

```sh
scripts/dev lint
scripts/dev build
scripts/dev artifact
scripts/dev verify dist/charity-cabin.hap
scripts/dev install dist/charity-cabin.hap
scripts/dev launch --smoke
scripts/dev screenshot dist/widget-home.jpeg
scripts/dev logs -T CabinForm
```

Phone:

```sh
scripts/dev build && bash /tmp/charity-install-fullscreen-phone.sh
sha256sum dist/charity-cabin-huawei-room.hap
```

### 10.3 Evidence discipline

- A successful build or launch does **not** prove the widget works. Only an observed widget addition, render, tap and update count.
- Record emulator and phone results separately.
- Do not claim a phone widget result unless the phone was actually used.
- Keep device identifiers, signing material and personal data out of screenshots and Git.

---

## 11. Risks and limitations

| Risk | Severity | Status | Mitigation |
| --- | --- | --- | --- |
| Widget runtime on the Oniro emulator is unverified | High | **Unverified** | 3-hour checkpoint; test early; fallback C2 |
| Widget addition on the Huawei phone is unverified | High | **Unverified** | Test on phone; if it fails, demo on emulator and use C2 on phone |
| Card UI is not debuggable and has restricted APIs | Medium | Verified limitation | Keep UI simple; no network/timeouts; log provider only |
| Provider process dies after 10 s | Medium | Verified | Read cached Preferences only; no long work |
| Timed refresh is 30-min granularity / 50 per day / visible-only | Medium | Verified | App-driven `updateForm` is the primary path |
| Five-tuple change deletes the widget | Medium | Verified | Freeze names/dimensions before adding |
| `deviceTypes: ["default"]` may not be accepted by the form host | Low–Medium | **Assumption** | Add `"phone"` if the widget is missing; verify install |
| Phone build is OpenHarmony-built + Huawei-signed | Medium | Verified current path | Widget travels in the same HAP; do not convert to HarmonyOS |
| `/room` is heavier than a summary endpoint | Low | Verified | Snapshot only the needed fields; no widget API calls |
| Privacy: balance visible on home screen | Medium | Design issue | Show first name/balance only; signed-out state; no email; consider a future hide-balance setting |
| Accessibility: small card text | Medium | Design issue | Use large type, high contrast, `accessibilityText`; test 2×2 |
| Time | High | Known | Fallback is independent; stop at the checkpoint |

**Explicitly unverified assumptions:**

1. The Oniro v7.0.4 launcher will list and render a third-party ArkTS widget from this HAP.
2. The Huawei HarmonyOS 7 launcher will list a widget from an OpenHarmony-built, debug-signed HAP.
3. `FormExtensionAbility` and the UIAbility share the same Preferences sandbox for this app.
4. `formProvider.getPublishedRunningFormInfos()` returns the added widget instances on both runtimes.
5. Calendar Kit works outside mainland China for local app-owned events.

**Verified non-blockers:** widget needs no permission/account/AGC; Form Kit is in the installed SDK; widget support is documented for both emulators; the phone has the form manager/render/launcher packages; Notification Kit and Calendar Kit are in the SDK; Live View/Reminder/AI HMS paths are not viable.

---

## 12. References

### Challenge and workshop

- Challenge statement (commit `fe23fc77e361bc5568986e536382432b09f6595a`): <https://github.com/onirodeveloper/hackatum2026-challenge/blob/fe23fc77e361bc5568986e536382432b09f6595a/huawei-challenge.md> — § Challenge, § Technical Requirements, § Use of AI, § Required Deliverables, § Evaluation Criteria.
- Participant README: <https://github.com/onirodeveloper/hackatum2026-challenge/blob/fe23fc77e361bc5568986e536382432b09f6595a/README.md> — "Three names, one platform", "Emulator capability comparison" (widgets ✅ both emulators; distributed ❌; camera/NFC/biometrics ❌), "From zero to submission".
- FAQ: <https://github.com/onirodeveloper/hackatum2026-challenge/blob/fe23fc77e361bc5568986e536382432b09f6595a/FAQ.md> — API levels, signing, emulator limits, submission.
- Workshop PDF: <https://github.com/onirodeveloper/hackatum2026-challenge/blob/fe23fc77e361bc5568986e536382432b09f6595a/presentation/Huawei%20Challenge%20Workshop.pdf> — slide 8 (themes), slide 9 (API targets), slide 10 (development paths), slide 11 (Path A), slide 13 (Path C), slide 14 (app model), slide 16 (deliverables), slide 18 (judging), slide 20 (scoping advice). The PDF has no text layer; slides were rendered and OCR-checked.
- Local audit: `SUBMISSION_CHECKLIST.md`, `HACKATHON_BRIEF.md`, `ARCHITECTURE.md`, `TEST_REPORT.md`, `FEATURE_PARITY.md`, `DEV_SETUP.md`.

### Form Kit / widgets

- OpenHarmony, "Configuring ArkTS Widget Configuration Files": <https://raw.githubusercontent.com/openharmony/docs/master/en/application-dev/form/arkts-ui-widget-configuration.md> — FormExtensionAbility metadata, `form_config.json` fields, dimensions, update fields, five-tuple note.
- OpenHarmony, "Creating an ArkTS Widget": <https://raw.githubusercontent.com/openharmony/docs/master/en/application-dev/form/arkts-ui-widget-creation.md>.
- OpenHarmony, "ArkTS Widget Overview": <https://raw.githubusercontent.com/openharmony/docs/master/en/application-dev/form/arkts-form-overview.md> — provider/host/manager/render service, dynamic/static/interactive widgets, constraints.
- OpenHarmony, "Overview of ArkTS Widget UI Development": <https://raw.githubusercontent.com/openharmony/docs/master/en/application-dev/form/arkts-ui-widget-page-overview.md>.
- OpenHarmony, "Transferring Messages to an Application (message Event)": <https://raw.githubusercontent.com/openharmony/docs/master/en/application-dev/form/arkts-ui-widget-event-formextensionability.md>.
- OpenHarmony, `postCardAction`: <https://raw.githubusercontent.com/openharmony/docs/master/en/application-dev/reference/apis-arkui/js-apis-postCardAction.md> — router/message/call, URI action.
- Huawei, `FormExtensionAbility`: <https://developer.huawei.com/consumer/en/doc/harmonyos-references/js-apis-app-form-formextensionability> — lifecycle, 10-second provider limit, forbidden imports.
- Huawei, `formProvider`: <https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/js-apis-app-form-formprovider> — `updateForm`, `setFormNextRefreshTime` (≥5 min), `openFormManager` (18+), `getPublishedRunningFormInfos` (20+).
- Huawei, widget passive refresh limits: <https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/arkts-ui-widget-passive-refresh> — 50 triggers/card/day, 30-min granularity, visible-only.
- OpenHarmony sample: <https://github.com/openharmony/applications_app_samples/tree/master/code/SuperFeature/Widget/ArkTSCard>.
- Huawei sample: <https://gitcode.com/HarmonyOS_Samples/CardInfoRefresh>.

### Notifications, links, calendar, background

- Huawei, Notification Kit overview / request authorization: <https://developer.huawei.com/consumer/en/doc/harmonyos-guides/notification-enable>.
- Huawei, "Adding a Behavior Intent to a Notification": <https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/notification-with-wantagent> — WantAgent, action buttons (max 2).
- Huawei, `notificationManager`: <https://developer.huawei.com/consumer/cn/doc/harmonyos-references/js-apis-notificationmanager>.
- OpenHarmony, App Linking: <https://gitee.com/openharmony/docs/blob/master/en/application-dev/application-models/app-linking-startup.md> — `skills`, `uris`, `domainVerify`, `openLink`.
- Huawei, "Using App Linking for Application Redirection": <https://developer.huawei.com/consumer/en/doc/harmonyos-guides/app-linking-startup> — domain association, `.well-known/applinking.json`, AGC.
- Huawei, Calendar Kit event management: <https://developer.huawei.com/consumer/en/doc/harmonyos-guides/calendarmanager-event-developer>.
- Huawei, Calendar Kit constraints / region: <https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/calendarmanager-overview>.
- Huawei, Reminder Agent: <https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/agent-powered-reminder> — phone control, AGC open-capability approval, Calendar recommendation.
- Huawei, WorkScheduler: <https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/work-scheduler> — no permission, 2 h minimum.

### Live View / AI / HMS

- Huawei, Live View Kit introduction: <https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/liveview-introduction> — scenario gate, China-only, limits.
- Huawei, "Applying for the Formal Permission on Live View Kit": <https://developer.huawei.com/consumer/en/doc/harmonyos-guides/liveview-formal-authority> — AGC entitlement.
- Huawei, "Building a Local Live View": <https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/liveview-create-locally>.
- Huawei, Core Speech Kit: <https://developer.huawei.com/consumer/en/doc/harmonyos-guides/core-speech-kit-introduction> — China mainland, offline TTS, voice download.
- Huawei, Scan Kit: <https://developer.huawei.com/consumer/en/doc/harmonyos-guides/scan-kit-introduction>.
- Installed HMS declarations: `/oniro/cmd-tools/sdk/default/hms/ets/kits/@kit.LiveViewKit.d.ts`, `@kit.CoreSpeechKit.d.ts`, `@kit.ScanKit.d.ts`, `@kit.IntentsKit.d.ts`; these are **not** in the OpenHarmony SDK used by the build.

### Local SDK and device evidence

- `/oniro/sdk/linux/23/ets/kits/@kit.FormKit.d.ts` — Form Kit exports.
- `/oniro/sdk/linux/23/ets/api/@ohos.app.form.FormExtensionAbility.d.ts` — `@since 9` lifecycle.
- `/oniro/sdk/linux/23/ets/api/@ohos.app.form.formProvider.d.ts` — `updateForm` (9), `setFormNextRefreshTime` (9), `openFormManager` (18), `getPublishedRunningFormInfos` (20).
- `/oniro/sdk/linux/23/ets/api/@ohos.app.form.formInfo.d.ts` — `FormParam.IDENTITY_KEY`, `RunningFormInfo.formId` (20).
- `/oniro/sdk/linux/23/ets/api/@ohos.notificationManager.d.ts` — publish/request APIs.
- `/oniro/sdk/linux/23/ets/api/@ohos.calendarManager.d.ts` — `WRITE_CALENDAR`/`READ_CALENDAR`.
- `/oniro/sdk/linux/23/toolchains/lib/PermissionDefinitions.json` — `PUBLISH_AGENT_REMINDER` (`system_grant`), `ACCELEROMETER` (`system_grant`), `WRITE_CALENDAR`/`READ_CALENDAR` (`user_grant`).
- Device probes: Oniro emulator API 26 (packages `com.ohos.formrenderservice`, `com.ohos.sceneboard`); Huawei phone API 26 (packages `com.ohos.formrenderservice`, `com.ohos.sceneboard`, `com.huawei.hmos.systemmanagerform`).
- Local HAP manifest: `dist/charity-cabin-huawei-room.hap` → `module.json` shows `deviceTypes: ["default"]`, `EntryAbility`, `EntryBackupAbility`; no form extension yet.

### Repository files

- `build-profile.json5` — API 23/20/23, OpenHarmony runtime.
- `entry/src/main/module.json5` — current abilities, extension abilities, permissions.
- `entry/src/main/ets/pages/Index.ets` — navigation and session branches.
- `entry/src/main/ets/screens/Cabin.ets` — `/room` load, collect, upgrade, `setRoom`.
- `entry/src/main/ets/services/ApiClient.ets` — REST client and origin validation.
- `entry/src/main/ets/models/Donor.ets` — `RoomData`, `Wallet`, `Clock`, `RoomLayer`.
- `entry/src/main/ets/platform/PostcardExport.ets` — existing Share Kit/file picker pattern.
- `entry/src/main/ets/entryability/EntryAbility.ets` — current `onCreate` only; no deep-link handling.
- `entry/src/test/` — local unit test location.
