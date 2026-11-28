# Hackathon Brief

## Pitch

**User problem**. Charities need steady funding for long-term work. Donors who give a little each month can struggle to see what their commitment adds up to.

**Target audience**. People starting or maintaining recurring gifts who want to see their contribution grow into a visible, personal space.

**Product pitch**. Charity Cabin turns recurring giving into a cabin you build over time. See where your giving goes, collect daily Glimmers and unlock furnishings linked to the causes you support.

**Desired demonstration**. Open the same seeded donor account on web and mobile, spend its accumulated Glimmers on a furnishing in the native room, and see that change appear on the web. From Impact, preview and save a postcard built from the donor's cabin and a limited impact summary.

**Lead challenge theme**. Unification. The same account and persisted cabin carry across web and native. The postcard gives the donor a user-controlled way to carry an update from Charity Cabin into the system's Files interface or paste it into another app.

**Distinctive platform capability**. Capture the rendered ArkUI postcard, encode it as a PNG and let the donor choose its location in the OpenHarmony system file picker. A text summary can be written to the OpenHarmony system pasteboard. See [DEMO.md](DEMO.md) and [TEST_REPORT.md](TEST_REPORT.md) for demonstration steps and verification.

## Target

- Platform — OpenHarmony native app on Oniro.
- API level — compatible API 20. OpenHarmony SDK 6.1/API 23 is the build and target API.
- Device type — phone.
- Validation target — Oniro v7.0.4 on an x86-64 QEMU phone emulator, running OpenHarmony API 26 with KVM. See [ENVIRONMENT_STATUS.md](ENVIRONMENT_STATUS.md).

## Intended user flow

1. Open Charity Cabin on the Oniro phone and sign in with a local demo donor account.
2. Collect available Glimmers, pinch to zoom the native Cabin, pan from a furnishing, and tap it to view details. Tap Mochi to see its accessible response, then show the ready fireplace upgrade before resetting the view.
3. Preview an affordable Shop furnishing and buy it with Glimmers.
4. Reload the corresponding web Cabin to see the same furniture and balance.
5. Open Impact and the native postcard preview, save it through the system's file picker, and open the PNG from Files. Use system pasteboard to hand off the text summary when a PNG destination is unavailable.

## Acceptance checks

- [x] The signed package installs and opens on the declared Oniro emulator; see [TEST_REPORT.md](TEST_REPORT.md).
- [x] Native sign-in loads API-backed donor state and restores the session after force-stop/relaunch.
- [x] Cabin pinch zoom, pan from an item without selecting it, tap-to-open item details and pinch reset work on the Oniro emulator.
- [x] The ready room fireplace upgrade changes the sprite and wallet while preserving the furnishing position. Mochi tap feedback follows the system animation-reduction setting; both enabled and disabled paths passed Hypium.
- [ ] A visual web reload after the native furnishing purchase is still needed. The API integration suite verifies consistent shared-service/D1 state, but the host browser UI was unavailable for a post-purchase capture.
- [x] The postcard PNG was saved by the system picker to Downloads and visible in Files; no third-party share URL is created.
- [x] Cancelling the system file picker returned to the postcard preview with both actions available and explicit cancellation feedback; the summary was copied and pasted into Notepad.

## Scope boundaries

- In scope — A native donor experience centered on `/room`, its Shop and Impact journeys, shared SvelteKit business logic, a versioned REST API and the Impact postcard. The already-implemented NGO Studio may remain available as an optional route; further operator workflow is not part of the submission's core scope.
- Out of scope — Real financial transactions during demonstration, production database changes and publication without the owner's authorization.
- Mocked or simulated behavior — The demo uses seeded local accounts and the backend's supported no-charge payment mode. The donor's demo clock can advance giving and Glimmer schedules. Cabin updates, database state, application rendering and system handoff are intended to execute on the real development stack.

## First-minute narrative

“A charity can plan better around a small gift that arrives every month. For the donor, those gifts add up quietly. Charity Cabin gives that commitment somewhere to live.”

Switch from the browser to the Oniro phone. Open the seeded donor's cabin, collect Glimmers and buy an affordable furnishing. Reload the web cabin to show the shared change. Open Impact on the phone and introduce the postcard as a way to show the cabin and its impact from outside the app.
