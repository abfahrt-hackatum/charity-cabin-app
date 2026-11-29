# Hackathon Brief

## Pitch

Charities can plan around recurring gifts. Donors often have little visibility into what those gifts add up to. Charity Cabin gives that commitment a place to grow. Donors see their impact, collect daily Glimmers and furnish a cabin that reflects the causes they support.

**Audience.** People starting or maintaining monthly gifts who want to see their impact over time.

**Lead theme.** Unification. One donor account carries the same cabin from the browser to the native app. The launcher widget brings the current cabin to the home screen, and a postcard lets the donor share or save a snapshot of the cabin and its impact.

**Platform capabilities.** Form Kit powers the Cabin and Cabin + stats widgets. The app renders the postcard with ArkUI and Image Kit, then hands the PNG to the HarmonyOS share sheet or the Oniro system file picker. Opt-in local reminders can open the cabin. [Platform verification](TEST_REPORT.md)

## Target

Native ArkTS and ArkUI for phones, compiled and targeted at OpenHarmony API 23 with compatible API 20. Tests used x86-64 Oniro v7.0.4 on KVM and a Huawei phone on HarmonyOS 7/API 26, with separately signed HAPs. [Environment](ENVIRONMENT_STATUS.md)

## Intended user flow

1. Tap the home-screen widget and open the seeded donor’s native cabin.
2. Collect Glimmers, upgrade a ready furnishing and refresh the same donor’s web cabin to see the new art and balance.
3. Open Impact and preview the postcard. Share on Huawei or save through Files on Oniro.

## Acceptance checks

- [x] Signed builds installed and launched on both targets. An emulator journey verified native sign-in and session restoration. [Test report](TEST_REPORT.md)
- [x] Cabin collect, upgrade and Shop purchase updated backend state. The same synthetic donor’s web room showed the result. [Web after upgrade](evidence/web/cabin-after-native-upgrade.png) · [Web after purchase](evidence/web/cabin-after-native-purchase.png)
- [x] Oniro verified room pinch, pan, item selection and zoom reset. Mochi tap feedback was exercised with system animation reduction on and off. [Test report](TEST_REPORT.md)
- [x] The Cabin widget opened the app. The stats widget reflected an updated balance and next-gift countdown. [Cabin widget](evidence/native/widget-phone-4x4.jpeg) · [Stats widget](evidence/native/widget-phone-stats.jpeg)
- [x] The Huawei share sheet opened. Oniro saved a PNG and returned to the preview after cancellation. [Postcard evidence](TEST_REPORT.md)
- [ ] Rehearse the journey on the submitted HAP and attach the official recording. [Demo](DEMO.md)

## Scope boundaries

The existing web cabin, art and giving rules predate the challenge. The challenge work adds the native donor experience, REST integration and platform capabilities. NGO Studio is retained outside the core donor demo. The demo uses synthetic accounts, simulated payments and an optional test clock. It exercises the real app, backend and system services. The experimental live wallpaper export is outside the demo. [Feature parity](FEATURE_PARITY.md)

## First-minute narrative

“A monthly gift helps a charity plan. Charity Cabin gives donors a way to see that quiet commitment grow.” Open the cabin from its widget, collect Glimmers, upgrade the ready furnishing and refresh the browser. Show the same result in both places.
