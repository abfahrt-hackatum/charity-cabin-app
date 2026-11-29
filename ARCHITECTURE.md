# Charity Cabin architecture

The native and web apps use the existing SvelteKit backend and share the same D1 account and cabin data. Business rules stay in the backend. The native app renders the donor experience with ArkTS and ArkUI.

## System context

```mermaid
flowchart LR
  donor[Donor] --> phone[Native ArkTS and ArkUI app]
  donor --> web[Existing SvelteKit web app]
  ngo[NGO operator] --> web
  ngo --> phone
  phone -->|Bearer token| api[REST API /api/v1]
  web -->|HTTP-only session cookie| actions[SvelteKit loads and actions]
  actions --> services[Shared server services]
  api --> services
  services --> d1[(D1 accounts, giving and cabin)]
  services --> r2[(R2 media)]
  services -->|Optional| stripe[Hosted Stripe Checkout]
  phone --> system[System share, Files, widgets and notifications]
```

### Repositories and revisions

| Repository | Branch | Responsibilities and verification |
| --- | --- | --- |
| `charity-cabin-app` | `feat/oniro-native` | Native app, device tests, container tooling, HAP evidence and submission docs. The donor and postcard release pass used `6b9b7ed9527eeac7be38dadbb91121716261f782`. The widget and reminder implementation is committed at `73a74df5ebf3ff78c246bf3e42ef472eadafeadb`. Device results are recorded per build. [Verification report](TEST_REPORT.md) |
| [abfahrt-hackatum/charity-cabin](https://github.com/abfahrt-hackatum/charity-cabin) | `feat/rest-api` | Existing web app, API handlers, shared services, D1/R2 bindings and API tests. Reproduce the local checks at `a5edf993fb4162ce865c1b5cf10e2c6dff6be326`. [Developer setup](DEV_SETUP.md) |

The two repositories have independent Git histories. Developers can keep their checkouts anywhere on the same host. The tested local backend revision identifies the source used for reproducible checks. The preview Worker has its own deployment history.

## REST contract and access control

The native client calls JSON endpoints under `/api/v1`. Studio uploads use multipart. Public file and artwork paths continue to use the existing backend routes. The OpenAPI contract defines request bodies, response fields, statuses and authorization. [OpenAPI contract](https://github.com/abfahrt-hackatum/charity-cabin/blob/feat/rest-api/docs/openapi.yaml) · [Backend API guide](https://github.com/abfahrt-hackatum/charity-cabin/blob/feat/rest-api/API.md)

| API area | Resources |
| --- | --- |
| Health and native session | `/health`, `/auth/login`, `/auth/register`, `/auth/session` |
| Donor setup and cabin | `/onboarding`, `/room`, `/room/collect`, `/room/items/{id}/upgrade` |
| Shop and record player | `/shop`, `/shop/{id}`, `/shop/{id}/purchase`, `/record-player`, `/record-player/vinyls/{id}/purchase`, `/record-player/playing` |
| Donor reporting and account | `/impact`, `/share`, `/settings`, `/settings/time`, `/payments/checkout` |
| NGO Studio | `/ngo`, `/ngo/impact`, `/ngo/posts`, `/ngo/assets` |

Web authentication retains SvelteKit’s existing HTTP-only cookie flow. Native login or registration returns a random opaque token. D1 stores its SHA-256 digest and expiry, and rate limits use hashed account and client keys. The API validates input and authorization before calling shared services. Donor routes require a donor role and completed onboarding where applicable. Studio reads and writes are scoped to the account’s NGO. Response errors use stable codes and omit internal credentials or payment identifiers.

The native client stores the bearer credential and its associated origin in OpenHarmony Asset Store. Preferences holds the selected API origin. The app revalidates saved sessions through `GET /auth/session`; logout clears the local credential and revokes its backend session. The API client validates remote origins and media paths, uses request timeouts, disables caching and implicit redirects, and requires HTTPS for remote servers. Isolated local demo mode explicitly enables HTTP for the emulator bridge.

## Native structure

| Path under `entry/src/main/ets` | Responsibility |
| --- | --- |
| `entryability/`, `pages/Index.ets` | Ability lifecycle, session routing and navigation. |
| `screens/` | Native sign-in, onboarding, Cabin, Shop, vinyl, Impact, postcard, Settings and optional NGO Studio. |
| `viewmodels/`, `models/` | Session and action state, donor and Studio DTOs, split handling and Mochi motion. |
| `services/ApiClient.ets` | HTTP transport, bearer header, JSON and multipart requests, typed decoding and user-facing errors. |
| `ui/` | Shared UI, room art and gestures, typography, sliders and charts. |
| `platform/`, `entryformability/`, `widget/` | Device services, secure storage, account-to-widget presentation, exports and system navigation. |

### Donor updates

1. Cabin or Shop loads the signed-in donor’s current state from the API.
2. The donor collects Glimmers, buys a furnishing or confirms an upgrade.
3. Shared services recheck ownership, availability, cooldown and spendable balance. Guarded D1 writes keep concurrent mutations from spending the same balance twice.
4. The native app reloads the result. The web room reads the same persisted state on refresh. The verification report includes both views after a native mutation. [Cross-client evidence](TEST_REPORT.md)

The native cabin keeps pinch and double-tap zoom on the room and permits a pan to start on furniture while zoomed. A recognized pan suppresses the release click. A tap still opens the furnishing’s details. The wall switch stores its preference on-device. Mochi uses a still acknowledgment when the API 23 system animation-reduction preference is enabled, with the query guarded for the API 20 minimum.

### Platform data flows

- **Impact postcard.** `/share` supplies cabin art and a limited donor summary. ArkUI renders and captures the preview, Image Kit encodes PNG, and the OS hands the file to Huawei’s share sheet or a user-selected `DocumentViewPicker` destination. The file is generated following an explicit user action. No public share URL is created.
- **Cabin widgets.** Form Kit provides the image-only 2×2/4×4 widget and a separate 4×4 stats widget. `OffscreenCanvas` composites the room and Mochi into a 900×900 PNG. The second image includes total given, Glimmer balance and next-gift countdown. Only widget presentation data is passed to the launcher. A changing stats image key makes Form Kit refresh the stats image. Signed-out state clears donor-specific widget content.
- **Reminders.** Notification Kit publishes opted-in local notifications. The fast-forward check triggers the same publish path used when the app next enters the foreground after an inactivity period. The Want agent routes **Open cabin** through the ability and into the signed-in cabin. The widget uses the same route intent.
- **Files and system actions.** The optional Studio uses the system picker for media. Wallpaper export uses Image Kit and the system save UI. The Huawei Themes export packages authored animation assets. Launcher activation remains unverified. [Wallpaper evidence and constraints](LIVE_WALLPAPER.md)

## Container and development data

```mermaid
flowchart LR
  source[Native checkout and scripts/dev] -->|Allowlisted source sync| container[Unprivileged Docker workspace]
  container <--> volume[(Toolchain, workspace, state and caches)]
  container --> emu[OpenHarmony API 26 guest with KVM]
  emu -->|10.0.2.2:5173| relay[Container loopback listener]
  relay -->|Oniro container address only| bridge[Host bridge listener]
  bridge -->|127.0.0.1:5174| vite[Vite using isolated local D1/R2]
```

Docker contains Oniro App Builder, SDK, compiler, signing, HDC and persistent QEMU. The container runs without elevated privileges, host filesystem or Docker socket mounts, and publishes no ports. `/dev/kvm` is passed when available. The verified instance used real KVM, confirmed from its live arguments and open KVM descriptors. [Environment measurements](ENVIRONMENT_STATUS.md)

The guest uses a private bridge to host-loopback Vite and its own local Wrangler data. `5174` is the tested host port and can be changed via `scripts/dev backend-proxy`. The handset uses the configured HTTPS preview by default. That origin is configurable in **Server connection**. [Startup and connectivity](DEV_SETUP.md)

## Security, design decisions and limits

- **One source of truth.** The backend owns roles, donations, media and the cabin. API contracts and native auth add integration tests alongside the web regression suite. The native client and widgets display derived data.
- **Explicit data handoffs.** Postcards contain the donor name, cabin, amount given and supported organisations. The app exports them following a donor action. Widget views place a limited room snapshot and optional totals on a launcher chosen by the donor. Signing keys, bearer credentials and personal device captures stay outside version control.
- **Safe checkout development.** Development uses isolated local D1/R2 and a no-charge payment mode. Optional Stripe checkout delegates to the system browser and checks state with the backend. Real Stripe checkout, webhooks and production mutations remain outside verification.
- **Device-specific operating system behavior.** The Oniro offline HAP is for emulator development. Huawei handset testing uses a separately signed device-bound profile. The tested Oniro image supports saving a postcard while its share chooser is unavailable. Its launcher can retain a widget surface until a restart. Inactivity checks run on foreground and do not schedule delivery after the app is terminated.
- **Verification scope.** Cabin, Shop and Impact are the submission’s core donor flows. Existing native NGO Studio remains optional. Individual results, remaining parity gaps and exact artifact checksums are in the evidence records. [Feature matrix](FEATURE_PARITY.md) · [Verification report](TEST_REPORT.md)
