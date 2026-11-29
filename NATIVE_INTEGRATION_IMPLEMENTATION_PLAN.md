# Implementation plan — Cabin widget + inactivity/fast-forward notifications

Status: **implemented 2026-11-29.** Observed verification is in [TEST_REPORT.md](TEST_REPORT.md). Post-implementation revision: the widget shipped as an **image-only** complete-cabin card at 2×2/4×4, not the text/balance card described in the original plan. This plan is retained as the implementation record.

1. **Cabin home-screen widget** (Form Kit) — the primary OS surface.
2. **Cabin notification** (Notification Kit) — delivered after inactivity and deterministically after a demo fast-forward, **once per fast-forward operation**.

The plan is written to be executed in this order: shared state/routing, widget, notification, verification. The widget is the larger risk; the notification is the safety net. If time runs out, the widget can ship without the notification, and the notification can ship without the widget.

---

## 1. Scope and outcome

### In scope

- A 2×4 and 2×2 ArkTS service widget showing the donor's cabin, Mochi, Glimmer balance, claimable Glimmers, monthly gift and next-gift hint.
- Widget updates after collect, purchase, upgrade, sign-in/out, app foreground and fast-forward.
- Tap-to-open the app (cabin).
- Opt-in local notifications in Settings.
- Notification content selected from state:
  - claimable Glimmers > 0 → “Your Glimmers are ready” / “come collect them”;
  - otherwise, after inactivity → “Mochi is missing you”.
- Inactivity trigger: when the app next becomes active after **≥ 3 days** away, the room load evaluates the gap and posts one notification.
- Fast-forward trigger: every Settings “Skip a day/week/month” action posts **exactly one** notification for that operation, regardless of how many days were skipped.
- One notification ID, so repeated triggers replace rather than stack.
- Cancel the notification when the donor opens the app or collects.
- Unit tests for pure summary/copy/dedupe logic; manual device verification for the widget and notification surfaces.

### Out of scope

- Push Kit, Huawei AGC, Live View, Reminder Agent, WorkScheduler, or any server-side scheduler.
- True background delivery while the app is terminated. Local notifications cannot do that; see §12.
- Auto-collect from the notification. The action opens the cabin; collecting remains a visible in-app action.
- A new backend endpoint. The app reuses `GET /room`.
- NGO Studio changes, payment changes, onboarding changes, or web changes.

---

## 2. User experience

### Widget

- The donor adds **Cabin** from the launcher’s widget picker (long-press app icon → widgets) or from a Settings “Add cabin widget” action.
- 2×4 layout: cabin artwork on the left; right column shows “Charity Cabin”, a “25 ready” pill, “221 Glimmers”, and “€10 / month · Gift in 12 days”.
- 2×2 layout: full-bleed cabin artwork with a bottom overlay: Glimmer balance and a small claimable pill.
- Tapping anywhere opens Charity Cabin.
- Signed-out state: “Open Charity Cabin to sign in” on a warm, simple background.
- The widget keeps rendering the last snapshot after the app is force-stopped.

### Notification

- Settings gains a **Cabin reminders** section:
  - a switch/button to enable or disable reminders;
  - “Preview reminder” to post one immediately;
  - a short note when system notifications are disabled.
- When enabled and the conditions are met:
  - title “Your Glimmers are ready” → “You have 25 Glimmers waiting in your cabin. Come collect them.”
  - or title “Mochi is missing you” → “Your cabin has been quiet for 3 days. Come say hello.”
- One action button: **Open cabin**. Tapping the body does the same.
- The notification opens the app on the cabin, even if the app was on Shop/Impact/Settings.
- The notification is cancelled when the donor opens the app or collects.

---

## 3. Trigger rules

| Trigger | When it runs | Condition | Copy | Dedupe / count |
| --- | --- | --- | --- | --- |
| Inactivity | `Cabin` loads `/room` after the app becomes active | reminders enabled, `inactiveDays >= 3`, and not first launch | Glimmers if `claimable > 0`, otherwise Mochi | At most once per 24 h |
| Fast-forward | `Settings.advance(days)` returns successfully | reminders enabled | Glimmers if `claimable > 0`, otherwise Mochi | **Exactly one per `advance` call**, even for 30 days; fixed notification ID replaces |
| Preview | Settings “Preview reminder” | reminders enabled/permission granted | Same selection using the latest room | One per tap; fixed ID replaces |
| Open app / collect | `Index` foreground or `Cabin.collect` success | — | — | Cancel the notification |
| Sign-out | `Index.signOut` | — | — | Cancel notification; clear widget snapshot |

**Critical rule:** the fast-forward path and the subsequent Cabin reload must not both post. `CabinNotice` records `lastNoticeAt` and `lastNoticeTrigger`; `Cabin` skips the inactivity path for 60 seconds after a fast-forward or preview.

---

## 4. Architecture and data flow

```mermaid
flowchart LR
  room[GET /api/v1/room] --> cabin[Cabin.ets]
  cabin --> summary[CabinSummary.fromRoom]
  summary --> widgetStore[WidgetSnapshot store]
  summary --> notice[CabinNotice]
  widgetStore --> provider[CabinFormAbility]
  provider --> card[CabinCard.ets]
  cabin --> publisher[WidgetPublisher]
  publisher -->|updateForm| card
  settings[Settings.advance] --> notice
  settings -->|GET /room| summary
  notice -->|publish / cancel| shade[Notification shade]
  shade -->|WantAgent| entry[EntryAbility]
  entry --> route[RouteIntent]
  route --> index[Index.ets]
  index --> cabin
```

### Data flow — widget

1. `Cabin.load()` fetches `/room` and calls `setRoom(room)`.
2. `setRoom` builds a compact `CabinSummary` and calls `WidgetPublisher.publish(context, summary)`.
3. `WidgetPublisher` writes the summary to Preferences and updates every running form via `formProvider.getPublishedRunningFormInfos()` + `formProvider.updateForm()`.
4. If the app is not running, `CabinFormAbility.onAddForm`/`onUpdateForm` reads the same Preferences snapshot and returns it.
5. The card renders strings from `@LocalStorageProp`; it never calls the network.

### Data flow — notification

1. `Index` marks the foreground and receives `inactiveDays` from `CabinNotice.markForeground(context)`.
2. `Cabin` loads `/room` and calls `CabinNotice.evaluate(context, summary, inactiveDays)`.
3. `CabinNotice` checks enabled/permission/dedupe and publishes with a fixed ID and a WantAgent.
4. `Settings.advance` calls `CabinNotice.onFastForward(context, api)` once after `/settings/time` succeeds.
5. `onFastForward` fetches `/room`, updates the widget snapshot, selects the copy, publishes once, and records `lastNoticeAt`.
6. Tapping the notification starts `EntryAbility` with `parameters: { 'charitycabin.route': 'cabin' }`; `RouteIntent` carries it to `Index`.

---

## 5. State model

### `CabinSummary`

Pure, privacy-safe, shared by widget and notification:

```ts
export interface CabinSummary {
  signedIn: boolean;
  name: string;          // first name or empty
  balance: number;       // wallet.balance
  claimable: number;     // wallet.claimable
  unread: number;        // unreadNews
  monthlyAmount: number; // user.monthlyAmount
  nextGiftDays: number;  // max(0, 30 - clock.dayInMonth)
  updatedAt: number;     // Date.now()
}
```

`CabinSummary.fromRoom(room: RoomData): CabinSummary` is pure and unit-tested. It must not include email, token, full layers, NGO lists or payment data.

### Preferences keys

Use the existing `preferences.getPreferencesSync(context, { name })` pattern.

| Store | Key | Type | Meaning |
| --- | --- | --- | --- |
| `charity_cabin_widget` | `summary` | string (JSON) | Last `CabinSummary` |
| `charity_cabin_notice` | `enabled` | boolean | Donor opted in |
| `charity_cabin_notice` | `lastActiveAt` | number | Last foreground/background timestamp |
| `charity_cabin_notice` | `lastNoticeAt` | number | Last publish timestamp |
| `charity_cabin_notice` | `lastNoticeTrigger` | string | `inactivity` / `fast-forward` / `preview` |
| `charity_cabin_notice` | `lastNoticeCopy` | string | `glimmers` / `mochi` |

### Notification identity

- Fixed ID: `7001`.
- Fixed `requestCode`: `7001`.
- `appMessageId`: `cabin-reminder` (optional, 24 h dedupe; fixed ID is the primary mechanism).
- Slot: `SERVICE_INFORMATION`.
- Content: `NOTIFICATION_CONTENT_BASIC_TEXT`.
- `autoDeleted`: default true (notification clears when tapped).

---

## 6. Files and responsibilities

### New files

| File | Responsibility |
| --- | --- |
| `entry/src/main/ets/platform/CabinSummary.ets` | `CabinSummary` type, `fromRoom`, default/signed-out summary. |
| `entry/src/main/ets/platform/WidgetStore.ets` | Preferences read/write for the widget snapshot. |
| `entry/src/main/ets/platform/WidgetPublisher.ets` | `formProvider.getPublishedRunningFormInfos` + `updateForm`; failure-tolerant. |
| `entry/src/main/ets/platform/CabinNotice.ets` | Permission, copy selection, dedupe, publish/cancel, inactivity/fast-forward/preview entry points. |
| `entry/src/main/ets/platform/RouteIntent.ets` | Static cold-start route capture and take. |
| `entry/src/main/ets/entryformability/CabinFormAbility.ets` | Form provider lifecycle. |
| `entry/src/main/ets/widget/pages/CabinCard.ets` | 2×2 / 2×4 card UI. |
| `entry/src/main/resources/base/profile/form_config.json` | Widget definition. |
| `entry/src/main/resources/base/media/cabin_widget.webp` | Widget-safe cabin artwork. |
| `entry/src/test/CabinSummary.test.ets` | Pure summary mapping/defaults. |
| `entry/src/test/CabinNotice.test.ets` | Copy selection, inactivity/dedupe predicates. |

### Modified files

| File | Change |
| --- | --- |
| `entry/src/main/module.json5` | Add `CabinFormAbility` (`type: "form"`, `ohos.extension.form` metadata). No new permission. Consider adding `"phone"` to `deviceTypes` only if the widget is not listed. |
| `entry/src/main/resources/base/element/string.json` | Widget name/description, reminder labels, signed-out copy. |
| `entry/src/main/ets/pages/Index.ets` | Mark foreground/background; pass `inactiveDays` to `Cabin`; subscribe to route events; apply pending route; clear notification on foreground; clear widget/notice on sign-out. |
| `entry/src/main/ets/screens/Cabin.ets` | Build/publish summary in `setRoom`; evaluate inactivity after load; cancel notice on collect. |
| `entry/src/main/ets/screens/Settings.ets` | Reminder section, permission toggle, preview, fast-forward hook. |
| `entry/src/main/ets/entryability/EntryAbility.ets` | Capture `want.parameters['charitycabin.route']`; handle `onNewWant`. |
| `entry/src/main/ets/viewmodels/SessionViewModel.ets` | Optional: expose a session-ready hook; no behavior change required if `Index` owns the route. |

No backend files. No `build-profile.json5` change. No new permission.

---

## 7. Implementation phases and estimates

| Phase | Work | Estimate |
| --- | --- | ---: |
| 0 | `CabinSummary`, `WidgetStore`, `RouteIntent`; unit tests for summary. | 60 min |
| 1 | Widget manifest/config/provider/card; build and add to emulator. | 180–240 min |
| 2 | `WidgetPublisher` + Cabin/Index hooks; verify collect/purchase updates. | 60 min |
| 3 | `CabinNotice` + Settings section + fast-forward hook + route handling. | 120–150 min |
| 4 | Notification permission/denial, preview, dedupe, cancel-on-open. | 45 min |
| 5 | Emulator verification, phone verification, screenshots, evidence. | 90 min |
| **Total** | | **~9–12 h** (agent-assisted 6–8 h) |

**Execution order is deliberate:** Phase 1 is the riskiest. If the widget is not visible and updating by the end of Phase 1, stop and keep Phase 3 (notification) as the shipping feature. Do not let widget debugging consume the demo/submission window.

---

## 8. Detailed task list — widget

### 8.1 Manifest and config

`entry/src/main/module.json5`:

```json5
"extensionAbilities": [
  // existing EntryBackupAbility ...
  {
    "name": "CabinFormAbility",
    "srcEntry": "./ets/entryformability/CabinFormAbility.ets",
    "label": "$string:CabinFormAbility_label",
    "description": "$string:CabinFormAbility_desc",
    "type": "form",
    "metadata": [
      { "name": "ohos.extension.form", "resource": "$profile:form_config" }
    ]
  }
]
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

- `updateDuration: 1` = 30 minutes. It is a safety net, not the primary refresh path.
- Freeze `name`, `supportDimensions` and the ability name before adding the widget. Changing the five-tuple deletes the user's widget.
- Do not add `dataProxyEnabled`; it disables timed/next refresh before API 26.
- If the launcher does not list the widget, add `"phone"` to `module.deviceTypes` and reinstall before changing anything else.

### 8.2 `CabinFormAbility.ets`

- `onAddForm(want)`: read the stored `CabinSummary`; return `formBindingData.createFormBindingData(toBinding(summary))`.
- `onUpdateForm(formId)`: read the snapshot; `formProvider.updateForm(formId, ...)`.
- `onFormEvent(formId, message)`: optional; update from snapshot. No network.
- `onRemoveForm(formId)`: no per-form state to delete.
- `onAcquireFormState(want)`: return `formInfo.FormState.READY`.
- Use `hilog` with tag `CabinForm`; wrap failures so a bad snapshot cannot crash the provider.
- Do not import media/audio/camera/background-task modules in this file.

### 8.3 `CabinCard.ets`

- `@Entry(storage) @Component` (classic V1 component; do not use `@ComponentV2` in the card).
- `@LocalStorageProp` strings: `signedIn`, `name`, `balance`, `claimable`, `unread`, `monthly`, `nextGift`, `updated`.
- Parse numbers defensively (`Number.parseInt(value || '0')`).
- 2×4: `Row` with a 60/40 split; cabin image left; text right.
- 2×2: `Stack` with full-bleed image and a bottom overlay.
- Only use card-safe components: `Stack`, `Column`, `Row`, `Text`, `Image`, `Blank`, `Button`, `Progress`.
- No `setTimeout`, no network, no `getContext`, no Preferences.
- Root `onClick`:
  ```ts
  postCardAction(this, {
    action: 'router',
    bundleName: 'org.charitycabin.app',
    abilityName: 'EntryAbility',
    params: { 'charitycabin.route': 'cabin' }
  });
  ```
- `.accessibilityText(...)` describing balance/claimable and “Open cabin”.
- Signed-out state: no donor name/balance; “Open Charity Cabin to sign in”.
- Use `$r('app.media.cabin_widget')` for the image; avoid `$rawfile` in the card.

### 8.4 `WidgetPublisher` and hooks

```ts
export async function publishWidget(
  context: common.UIAbilityContext,
  summary: CabinSummary
): Promise<void> {
  WidgetStore.write(context, summary);
  try {
    const forms = await formProvider.getPublishedRunningFormInfos();
    for (const form of forms) {
      await formProvider.updateForm(form.formId, formBindingData.createFormBindingData(toBinding(summary)));
    }
  } catch (_) {
    // No forms, or the form service is unavailable. The snapshot remains for onAddForm/onUpdateForm.
  }
}
```

- `Cabin.setRoom(room)`: build summary, call `publishWidget` without awaiting on the UI path; log failures.
- `Cabin.collect()`: after success, `CabinNotice.clear(context)`; `setRoom` will publish the new balance.
- `Index.toCabin`/`back`: existing `revision++` causes `Cabin` to reload and publish.
- `Index.signOut`: `WidgetStore.clear(context)` and `publishWidget(context, signedOutSummary)`.
- `Index.appState.onApplicationForeground`: existing revision bump reloads `Cabin`, which publishes.

### 8.5 Widget acceptance criteria

1. Widget picker lists **Cabin** at 2×4 and 2×2.
2. Card renders cabin art, balance, claimable, monthly amount and next-gift hint.
3. Collect in app → home screen shows the new balance/claimable within ~2 s.
4. Purchase/upgrade → next app foreground shows the new state.
5. Force-stop app → widget still renders the last snapshot.
6. Tap → app opens without crash.
7. Sign-out → signed-out state, no previous donor data.
8. No new permission; no token/email in the snapshot.

---

## 9. Detailed task list — notification

### 9.1 Permission and Settings UI

Add a **Cabin reminders** section in `Settings.ets`, below the demo time machine or account section:

- `CabinNotice.isEnabled(context)` → toggle state.
- Toggle on:
  1. `notificationManager.isNotificationEnabledSync()`.
  2. If false, `await notificationManager.requestEnableNotification(context)`.
  3. Re-check. If still false, show “Notifications are off. Open system settings.” and offer `openNotificationSettings(context)`.
  4. Persist `enabled=true` only if the system check passes.
- Toggle off: persist `enabled=false`; `CabinNotice.clear(context)`.
- “Preview reminder” button: `CabinNotice.preview(context, api)`.
- Errors are shown in the existing `state.notice` / `state.error`; never crash Settings.

### 9.2 `CabinNotice` API

```ts
export type NoticeTrigger = 'inactivity' | 'fast-forward' | 'preview';

export class CabinNotice {
  static async markForeground(context: common.UIAbilityContext): Promise<number>;
  static async evaluate(context: common.UIAbilityContext, summary: CabinSummary, inactiveDays: number): Promise<boolean>;
  static async onFastForward(context: common.UIAbilityContext, api: ApiClient): Promise<boolean>;
  static async preview(context: common.UIAbilityContext, api: ApiClient): Promise<boolean>;
  static async clear(context: common.UIAbilityContext): Promise<void>;
  static async isEnabled(context: common.UIAbilityContext): Promise<boolean>;
  static async setEnabled(context: common.UIAbilityContext, enabled: boolean): Promise<boolean>;
}
```

Pure helpers (unit-tested):

```ts
export function selectCopy(summary: CabinSummary, trigger: NoticeTrigger): NoticeCopy | null;
export function shouldNotifyInactivity(now: number, lastActiveAt: number,
  lastNoticeAt: number, enabled: boolean): boolean;
```

Rules:

- `markForeground`: read `lastActiveAt`; `inactiveDays = lastActiveAt ? floor((now - lastActiveAt)/DAY_MS) : 0`; write `lastActiveAt = now`; return `inactiveDays`. First launch returns 0.
- `evaluate`: if not enabled → false; if `inactiveDays < 3` → false; if `now - lastNoticeAt < 24h` → false; if `lastNoticeTrigger` is `fast-forward` and `now - lastNoticeAt < 60s` → false; select copy and publish.
- `onFastForward`: if not enabled → false; `GET /room`; build summary; `publishWidget(context, summary)`; select copy; publish **once**; set `lastNoticeAt` and `lastNoticeTrigger='fast-forward'`; return true.
- `preview`: if not enabled → false; `GET /room`; publish once; set trigger `preview`.
- `clear`: `notificationManager.cancel(NOTICE_ID)`; catch “not found”.
- `setEnabled(true)`: request permission; persist only on success.
- Copy:
  - `claimable > 0`: title “Your Glimmers are ready”; text “You have N Glimmer(s) waiting in your cabin. Come collect them.”
  - else: title “Mochi is missing you”; text “Your cabin has been quiet for N days. Come say hello.” For preview/fast-forward with no inactivity, use “Come see what’s new in your cabin.”
- Use first name only if available: “Alex, your Glimmers are ready.” Keep the fallback generic.

### 9.3 Publish implementation

- `notificationManager.addSlot(notificationManager.SlotType.SERVICE_INFORMATION)` once, catch duplicates.
- Request:
  ```ts
  const request: notificationManager.NotificationRequest = {
    id: 7001,
    notificationSlotType: notificationManager.SlotType.SERVICE_INFORMATION,
    content: {
      notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
      normal: { title, text }
    },
    wantAgent: agent,
    actionButtons: [{ title: 'Open cabin', wantAgent: agent }]
  };
  await notificationManager.publish(request);
  ```
- WantAgent:
  ```ts
  const want: Want = {
    bundleName: 'org.charitycabin.app',
    abilityName: 'EntryAbility',
    parameters: { 'charitycabin.route': 'cabin', 'charitycabin.source': 'notification' }
  };
  const info: wantAgent.WantAgentInfo = {
    wants: [want],
    actionType: wantAgent.OperationType.START_ABILITY,
    requestCode: 7001,
    actionFlags: [wantAgent.WantAgentFlags.CONSTANT_FLAG]
  };
  const agent: WantAgent = await wantAgent.getWantAgent(info);
  ```
- Fixed ID means repeated fast-forwards replace the visible notification; they do not stack.
- `badgeNumber` is optional; leave it off for the MVP to avoid a stale app-icon badge.

### 9.4 Fast-forward hook

`Settings.advance(days)` currently:

1. `POST /settings/time` with `{ days }`.
2. `GET /settings`.
3. Show “Demo clock moved forward …”.

Add, after step 2 and **outside** the critical path of the notice:

```ts
try {
  await CabinNotice.onFastForward(context, this.api);
} catch (_) {
  // The time jump succeeded; a failed reminder must not break Settings.
}
```

- One call per button press. Do not loop over `days`.
- `onFastForward` fetches `/room` once; this also refreshes the widget.
- `lastNoticeAt`/`lastNoticeTrigger` prevent the Cabin reload on Back from posting a second notification.
- If notifications are disabled, no notification; the fast-forward still works.

### 9.5 Inactivity hook

- `Index.restore()`: `this.inactiveDays = await CabinNotice.markForeground(context)`; then `session.open`; then apply pending route.
- `Index.appState.onApplicationForeground`: `void CabinNotice.markForeground(context).then(days => { this.inactiveDays = days; this.revision++; })`; clear the notification.
- `Cabin` gets `@Param noticeDays: number = 0`.
- `Cabin.setRoom(room)`: `void CabinNotice.evaluate(context, CabinSummary.fromRoom(room), this.noticeDays)`.
- `Cabin.collect()`: `await CabinNotice.clear(context)` after success.
- First launch: `lastActiveAt=0` → 0 days → no notice.
- A 3-day gap plus `claimable > 0` → one Glimmer notice; a 3-day gap plus `claimable == 0` → one Mochi notice.

### 9.6 Routing

`RouteIntent.ets`:

```ts
export class RouteIntent {
  private static pending: string = '';
  static capture(want: Want): void {
    const route = want.parameters?.['charitycabin.route'];
    if (typeof route === 'string') RouteIntent.pending = route;
  }
  static take(): string {
    const route = RouteIntent.pending;
    RouteIntent.pending = '';
    return route;
  }
}
```

`EntryAbility`:

- `onCreate(want, launchParam)`: `RouteIntent.capture(want)`.
- `onNewWant(want, launchParam)`: `RouteIntent.capture(want); const route = RouteIntent.take(); if (route) this.context.eventHub.emit('charitycabin.route', route);`.

`Index`:

- `aboutToAppear`: `this.context().eventHub.on('charitycabin.route', this.routeHandler)`.
- `aboutToDisappear`: `off`.
- `restore()`: after `session.open`, `this.applyRoute(RouteIntent.take())`.
- `applyRoute(route)`:
  - `cabin`: if donor onboarded, `this.toCabin('')`;
  - `impact`: if donor onboarded, `this.navigate('impact')`;
  - ignore unknown routes.
- `toCabin` already clears the nav stack and bumps `revision`.
- If the app is on Settings and the donor taps the notification, the event handler returns to the cabin.

### 9.7 Notification acceptance criteria

1. Enabling reminders shows the system permission dialog once; denial is handled with a settings hint.
2. “Preview reminder” posts one notification with the correct title/text/action.
3. “Skip a day”, “Skip a week” and “Skip a month” each post **exactly one** notification; a 30-day skip does not post 30.
4. Returning from Settings to Cabin after a fast-forward does not post a second notification.
5. Tapping the notification/action opens the cabin.
6. Opening the app manually cancels the notification.
7. Collecting cancels the notification.
8. Disabling reminders cancels the notification and suppresses future posts.
9. No push/AGC dependency; works on emulator and phone (subject to notification permission).

---

## 10. Verification plan

### 10.1 Static/unit checks

- `scripts/dev lint` — zero errors (the existing INTERNET diagnostic is acceptable).
- `scripts/dev test --timeout 25000` — existing Hypium suite still passes.
- New local unit tests:
  - `CabinSummary.fromRoom` maps wallet/clock/name correctly; null clock → 0 next gift.
  - `CabinSummary` never contains token/email/layers.
  - `selectCopy` returns Glimmers for `claimable > 0`, Mochi for `claimable == 0`.
  - `shouldNotifyInactivity` rejects first launch, <3 days, disabled, and <24h dedupe; accepts 3+ days.
  - `toBinding`/`fromBinding` round-trip numbers as strings.
- Widget UI cannot be covered by Hypium; manual device verification is mandatory.

### 10.2 Emulator

1. Build/sign/install:
   ```sh
   scripts/dev build
   scripts/dev artifact
   scripts/dev verify dist/charity-cabin.hap
   scripts/dev install dist/charity-cabin.hap
   scripts/dev launch --smoke
   ```
2. Add the widget via long-press → widget manager. If unavailable, use the in-app `formProvider.openFormManager` shortcut.
3. Verify 2×4 and 2×2 render; screenshot both.
4. Collect; return home; verify the balance/claimable changed.
5. Force-stop (`scripts/dev hdc shell aa force-stop org.charitycabin.app`); verify the widget still renders.
6. Reboot the emulator; verify the widget persists.
7. Enable reminders; grant notifications; preview; screenshot the shade.
8. Fast-forward 1, 7 and 30 days; verify exactly one notification per tap and no duplicate after returning to Cabin.
9. Sign out; verify signed-out widget and no notification.
10. Check `scripts/dev logs -T CabinForm` and `CabinNotice` for errors.

### 10.3 Physical Huawei phone

1. Build and install in place with the existing signing helper:
   ```sh
   scripts/dev build && bash /tmp/charity-install-fullscreen-phone.sh
   sha256sum dist/charity-cabin-huawei-room.hap
   ```
2. Add the widget from the Huawei launcher; verify 2×4/2×2.
3. Repeat collect/force-stop/fast-forward checks.
4. Verify the notification shade, permission dialog and tap routing.
5. Record the exact HAP SHA-256 and whether each check was emulator-only or phone-observed.

### 10.4 Evidence

- Screenshots: widget 2×4, widget 2×2, post-collect widget, signed-out widget, notification shade, notification after fast-forward, Settings reminder section.
- Logs: form provider, notification publish, route intent.
- A short note in `TEST_REPORT.md` and `FEATURE_PARITY.md` after implementation, with the exact build and device.
- Do not mark the features implemented in `HACKATHON_BRIEF.md` or `SUBMISSION_CHECKLIST.md` until the checks pass.

---

## 11. Demo script (approx. 45 seconds)

1. Start on the web cabin, then switch to the phone.
2. Show the home-screen widget: “The cabin is on the home screen; 25 Glimmers are ready.”
3. Tap the widget → cabin opens.
4. Collect → return home → widget balance updates.
5. Open Settings → **Cabin reminders** → enable (permission dialog) → **Skip a week**.
6. Pull down the notification shade: “Your Glimmers are ready — come collect them.”
7. Tap the notification → cabin opens.
8. Say: “The reminder is a local HarmonyOS notification. The fast-forward is the demo clock; in real use the same check runs after three days away. No push service is involved.”

This shows both integrations, the platform surfaces and the honest simulation boundary.

---

## 12. Risks, limitations and fallbacks

| Risk | Severity | Mitigation |
| --- | --- | --- |
| Widget not listed by the Oniro launcher | High | Check `form_config`, extension metadata, `deviceTypes`; try `openFormManager`; if still missing by Phase 1 end, ship notification only. |
| Widget not listed by the Huawei launcher | High | Demo widget on emulator; use notification on phone. Do not convert the build to HarmonyOS. |
| Card image/API unsupported | Medium | Use a converted WebP/PNG in `media`; simplify to a solid background + Mochi. |
| `updateForm` finds no forms | Medium | Persist form IDs from `onAddForm` as a fallback; update those directly. |
| Provider cannot read Preferences | Low | Use a JSON file in `context.filesDir`; same app sandbox. |
| Notification permission denied | Medium | Show a settings hint and `openNotificationSettings`; demo can grant before the run. |
| Fast-forward posts twice | Medium | `lastNoticeAt` + `lastNoticeTrigger` suppression for 60 s; fixed notification ID. |
| 30-day skip posts 30 notifications | Low | `advance` calls `onFastForward` once; no per-day loop. |
| Local notification cannot fire while app is terminated | **Known limitation** | The inactivity check runs on next app activation; the fast-forward trigger is the deterministic demo. True background delivery needs Push Kit/AGC, Reminder Agent (AGC-gated on phone), or WorkScheduler (best-effort, ≥2 h). Not in scope. |
| Privacy: balance visible on home screen | Medium | First name only; signed-out state; no email/token; consider a future hide-balance setting. |
| Time | High | Phase order; widget first, notification second; stop at the Phase 1 checkpoint. |

### Explicit limitation to state in the demo and docs

A local notification cannot be delivered after the app has been terminated. The “3 days of inactivity” rule is evaluated when the donor next opens the app and the room loads. The **fast-forward** path is the deterministic way to show the same notification immediately. Do not describe it as a background push.

---

## 13. Approval checklist

Before implementation, confirm:

- [ ] The widget is the primary feature and the notification is the second feature.
- [ ] 3 days is the inactivity threshold.
- [ ] The notification is opt-in via Settings; no permission prompt on first launch.
- [ ] The fast-forward trigger posts exactly one notification per Skip action.
- [ ] Only one notification ID is used; newer triggers replace older ones.
- [ ] No backend changes, no AGC, no push, no Reminder Agent.
- [ ] The demo will state that inactivity is checked on the next app open, and fast-forward is the demo path.

After approval, execute Phase 0 → Phase 1 → Phase 2 → Phase 3 → Phase 4 → Phase 5, and stop at the Phase 1 checkpoint if the widget is not visible on the emulator.
