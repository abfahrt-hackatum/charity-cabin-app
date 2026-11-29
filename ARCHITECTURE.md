# Architecture

## System context

```mermaid
flowchart LR
  donor[Donor] --> native[Charity Cabin native app\nArkTS + ArkUI]
  ngo[NGO operator] --> native
  donor --> web[Existing SvelteKit web app]
  ngo --> web
  native -->|HTTPS in deployment\nprivate HTTP bridge in local demo| api[Versioned REST API\n/api/v1]
  web -->|SvelteKit actions and loads| domain[Shared server-side services]
  api --> domain
  domain --> d1[(Existing D1 database)]
  domain --> r2[(Existing R2 media)]
  native -->|ArkUI snapshot + Image Kit| postcard[PNG postcard]
  postcard -->|DocumentViewPicker| files[User-selected system file]
  postcard -->|HarmonyOS Share Kit| share[System share sheet]
  api -->|Optional hosted checkout| stripe[Stripe Checkout]
```

The native and web clients are independent applications over one backend and existing database. The SvelteKit app remains the business source of truth. The native API calls the same server-side services used by web route loads and actions rather than duplicating domain rules.

## Repository ownership and tested revisions

| Repository | Responsibility | Branch | Tested revision |
| --- | --- | --- | --- |
| `charity-cabin-app` | ArkTS/ArkUI client, tests, Docker environment, HAP instructions, evidence and challenge docs | `feat/oniro-native` | `6b9b7ed9527eeac7be38dadbb91121716261f782` contains the tested native sources; audit docs may advance `HEAD` |
| [abfahrt-hackatum/charity-cabin](https://github.com/abfahrt-hackatum/charity-cabin) | Existing SvelteKit web app, shared business services, REST API, D1/R2, API tests and OpenAPI | `feat/rest-api` | `a5edf993fb4162ce865c1b5cf10e2c6dff6be326` |

The repositories are separate Git histories, with no submodule. Reproduction uses two ordinary checkouts. Every backend change stays on `feat/rest-api`. The remote branch contains the deployed base. The tested reward count commit and the native branch are local. Public visibility is pending. [Developer setup](DEV_SETUP.md)

The owner identified the donor-facing `/room` view as the priority for the submission. The current native NGO Studio is retained as an optional route; the backend also retains the NGO API needed by the existing web product.

## Web, native, API and persistence

```mermaid
flowchart TB
  subgraph clients[Clients]
    browser[Web browser\nSvelteKit routes + actions]
    phone[OpenHarmony app\nIndex + screens + view models]
  end
  subgraph server[Existing SvelteKit backend]
    browserRoutes[Web route loaders/actions]
    rest[/api/v1 handlers]
    services[Shared auth, account, donor, NGO, asset, media and payment services]
    browserRoutes --> services
    rest --> services
  end
  services --> db[(D1 domain data)]
  services --> media[(R2 public media)]
  phone -->|Bearer token| rest
  browser -->|HTTP-only cookie| browserRoutes
```

### REST surface

OpenAPI and field-level schemas are maintained in the backend at `docs/openapi.yaml`; examples and configuration are in `API.md`. The principal resource groups are:

- `/health` and `/auth/login`, `/auth/register`, `/auth/session` for health and native credentials/session lifecycle.
- `/onboarding`, `/room`, `/room/collect`, and `/room/items/{id}/upgrade` for donor setup, room state, claims and upgrades.
- `/shop`, `/shop/{id}`, purchases and `/record-player` for offers, collections and vinyl placement.
- `/impact`, `/share`, `/settings` and `/settings/time` for the donor record, local postcard data, giving settings and demo clock.
- `/ngo`, `/ngo/impact`, `/ngo/posts` and `/ngo/assets` for the signed-in NGO's own dashboard, estimates, posts and rewards.
- `/payments/checkout` for a native Stripe handoff when valid Stripe configuration exists.
- `/media/{key}` for the existing public image resources.

Responses are explicit DTOs, no-store and JSON. The handlers validate body types, bounds, domain values and multipart uploads. D1-backed purchase/claim/upgrade rules stay server-side. Studio queries verify both NGO role and record ownership. Media keys are random, and uploaded images have size/type validation. The API integration suite exercises the compiled Worker through local HTTP, including both roles, unauthorized access, malformed inputs, ownership, business rules, concurrent mutations and web/native state consistency.

## Authentication and authorization

- Web authentication remains the existing HTTP-only cookie flow. The REST API does not replace or weaken it.
- Native login/register returns an opaque random bearer token. The existing D1 session table stores only its SHA-256 hash and expiry; tokens are not in URLs, logs, screenshots or backend responses after login.
- The native client stores the token using OpenHarmony Asset Store Kit, under a device-private alias, and stores only the API origin in Preferences. Session restoration revalidates with `GET /auth/session`; logout clears the local credential and revokes the remote session.
- NGO routes require the NGO role. Record reads and mutations are scoped to the session's NGO; a foreign record returns not found. Donor routes require donor role and, where applicable, completed onboarding.
- Authentication rate limits apply by account/client key. API errors avoid returning hashes, payment identifiers or internal NGO author IDs.
- Production origins require HTTPS. `NATIVE_ALLOW_INSECURE_HTTP=true` exists only for the isolated local emulator route. The native demo backend binds to host loopback, and a private bridge only admits traffic from the Oniro container.
- Payment UI can hand off to Stripe's fixed checkout origin, then reconciles through the authenticated backend and existing signed webhook. This flow was not validated because the demo deliberately has no Stripe secrets.

## Native application architecture

The lightweight MVVM-style application is under `entry/src/main/ets`:

| Layer | Code | Responsibility |
| --- | --- | --- |
| Entry/navigation | `pages/Index.ets` | Owns session state, destination stack and role-based route selection. |
| Screens | `screens/` | Sign-in, onboarding, cabin, shop, vinyl, impact, postcard, settings and NGO Studio. |
| View models | `viewmodels/` | Session and action state, donation split constraints and state updates. |
| API client | `services/ApiClient.ets` | Configurable validated origin, bearer auth, timeouts, multipart/JSON, typed decode and centralized errors. |
| DTO/domain models | `models/` | Typed account, donor and studio transport/domain values. |
| Platform integrations | `platform/` | Secure session, system browser, photo selection/upload, postcard snapshot/file export. |
| Reusable UI | `ui/` | Charity Cabin color, type, controls, charts and room scene. |

ArkUI owns all screens. No WebView or second database is used. The app's server origin defaults to the published preview API at `https://feat-rest-api-charity-cabin.cloudflare-016.workers.dev` and can be changed from the connection screen; `10.0.2.2:5173` reaches the local emulator bridge. The donor and NGO screens use the same signed-in session with role-specific destinations.

The donor cabin uses a parallel parent gesture group for pinch and double-tap zoom, with a pan gesture on the room canvas for empty areas and on each furnishing while zoomed. A recognized pan suppresses the release click; a stationary tap still selects the item. This preserves access to item details while supporting drags that begin on furniture.

## Data flows

### Donor purchase across clients

1. Native cabin and shop load current server DTOs using the bearer session.
2. The donor previews an offer and confirms the purchase.
3. The API rechecks role, dependency, price and available Glimmers in a guarded D1 mutation.
4. The native app reloads room, shop and wallet state from the backend.
5. The existing web app then reads the same persisted D1 state. No device-local mutation is treated as authoritative.

### NGO content

1. Native Studio loads aggregates and owned resources through NGO-authorized API handlers.
2. Form mutations include the API origin for SvelteKit origin protection and a bearer token.
3. Multipart image/sprite data is bounded and validated by the existing media service before R2 storage.
4. The Studio list and donor news/loyalty views read the saved backend state.

### Impact postcard

1. `/share` returns a limited donor DTO, totals and image paths; no public share URL is created.
2. Native ArkUI renders the preview and `componentSnapshot` captures that view.
3. Image Kit encodes PNG bytes.
4. **Share postcard** prepares a file URI from the app's private cache and opens the HarmonyOS system share panel. The app tries the system Want chooser when Huawei Share Kit is unavailable.
5. **Save postcard** asks the donor to choose a destination through `DocumentViewPicker` and writes the PNG there.

## Containerized development architecture

```mermaid
flowchart LR
  host[Host Linux\nsource checkout + scripts/dev]
  docker[Restricted Docker Compose service\nOniro App Builder + SDK + HDC + QEMU]
  volumes[(Named toolchain, workspace, state and cache volumes)]
  guest[Headless API 26 guest\nQEMU x86_64 + KVM]
  backend[Host-loopback Vite\nSvelteKit + isolated Wrangler D1/R2]
  host -->|explicit source allowlist| docker
  docker <--> volumes
  docker --> guest
  guest -->|10.0.2.2:5173| docker
  docker -->|only Oniro container IP| host
  host -->|127.0.0.1:5173| backend
```

The app SDK, compiler, signing and all emulator/device tooling are inside Docker. The app builder container runs as an unprivileged user with capabilities dropped, no host filesystem or Docker socket, no published ports, explicit source synchronization and named caches. `/dev/kvm` is passed only when available and permitted. The emulator stays running between builds. `scripts/dev doctor` inspected live QEMU arguments and `/dev/kvm` descriptors to confirm KVM acceleration.

The Vite process uses the backend's isolated native-demo mode, local Wrangler D1/R2 storage and empty Stripe keys. The host binds to loopback. A restricted host listener forwards only the Oniro container source to that loopback port. The emulator uses its standard `10.0.2.2` host alias. This avoids assuming emulator `localhost` is the host and keeps the backend off public interfaces.

## Platform integrations

- `@kit.AssetStoreKit`: private bearer credential storage.
- `@kit.ArkData` Preferences: API origin settings.
- `@kit.NetworkKit`: HTTP API client.
- `@kit.ArkUI`: native navigation, gestures, rendering and component snapshot.
- `@kit.AccessibilityKit`: query and state-change listener for system animation reduction; Mochi uses a still tap acknowledgment when the preference is enabled. The query is available since API 23 and is guarded for the app's API 20 minimum. [Official API reference](https://developer.huawei.com/consumer/en/doc/harmonyos-references/js-apis-accessibility/).
- `@kit.ImageKit`: PNG encoding.
- `@kit.CoreFileKit` picker and file I/O: `DocumentViewPicker` user-selected PNG destination and Studio image selection.
- HarmonyOS System Share loads when the system advertises the capability. The app attempts the system Want chooser on other builds. [System Share documentation](https://developer.huawei.com/consumer/en/doc/harmonyos-references/share-system-share/)
- `@kit.AbilityKit` system browser link: hosted checkout handoff when configured.
- `@kit.FormKit`: two service widgets — the image-only `Cabin` (`2*2`/`4*4`) and `Cabin + stats` (`4*4`). The app composites the current room layers and Mochi into a transparent 900×900 PNG with `OffscreenCanvas`; the stats variant bakes total given (`/share`), Glimmer balance and next-gift days into a second PNG. The provider serves the image matching each form, and updates use `formImages` with a changing stats key so the launcher refreshes it. No widget permission or backend endpoint.
- `@kit.NotificationKit` + `@kit.AbilityKit` `wantAgent`: opt-in local cabin reminders. The fast-forward path publishes one notification per action; the inactivity path checks the foreground gap. Tapping opens the cabin through `RouteIntent`.
- OpenHarmony UI test tools and HDC: Hypium tests, installation, launch, logs, screenshots, hierarchy and touch/text input.

The physical Huawei phone opened the OS share sheet for the postcard. The Oniro emulator wrote the PNG through the OS file picker. The emulator lacks a compatible share chooser, so sharing there shows recovery guidance and keeps **Save postcard** available.

## Security, privacy and constraints

- Use synthetic local accounts and a local-only demo database. No production endpoint or real donation is used during verification.
- Store signing keys, test credentials and API bearer values outside Git. Native docs use public-safe sample accounts only.
- Set `usingProxy: false`, require HTTPS for remote servers, validate configured origins and media paths, disable HTTP caching, cap request times and disable implicit redirect following.
- Keep uploaded and rendered content separate from session secrets. The postcard includes the donor name, cabin artwork, giving total and supported organisations. The app renders an export after an explicit share or save action. Sharing stages a PNG in private cache and grants access through the OS handoff.
- No payment card data, AI inference, analytics or crash-reporting service is added by the native app.
- The offline HAP signing profile shipped with the SDK had an old validity date but passed local signature verification and emulator installation. This is local development evidence only; public submission/distribution needs an acceptable signing identity and policy check.

## Decisions and trade-offs

| Decision | Reason | Cost or limitation |
| --- | --- | --- |
| Extend the existing SvelteKit worker with `/api/v1` | Preserve existing database, credentials, business rules, web behavior and operational model. | API serializers and native auth need careful tests alongside the existing web app. |
| Add hashed bearer sessions beside current web cookies | Native clients cannot safely use browser-only web sessions. This keeps web auth intact. | Token lifecycle and secret storage add native and server responsibilities. |
| Use Oniro App Builder and container-only SDK | Matches the challenge's open-source path and isolates host dependencies. | First-time image/toolchain transfer requires disk, RAM and network; HAP uses its development signing profile. |
| Select Unification and native postcard export | Extends the shared cabin with an image that the donor can hand off through system UI. | Share targets depend on the installed system services. The tested Oniro emulator supports saving. |
| Keep demo checkout simulated | Avoid money movement and Stripe secrets during emulator testing. | Hosted checkout return and live subscription updates remain unverified. |

## Known limitations

- Feature-level unverified interactions are enumerated in [FEATURE_PARITY.md](FEATURE_PARITY.md).
- The browser checkout, live Stripe webhook, production deployment and physical phone were not available for validation.
- The HAP is offline development signed; organizer-approved artifact distribution may require a different current signer.
- Exact revisions, package checksum and final launch evidence are in [TEST_REPORT.md](TEST_REPORT.md) and must match the committed sources before public submission.
