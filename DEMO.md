# Charity Cabin demo

The participant records, reviews and attaches the official demo. Plan for about 90 seconds. The local 43-second rehearsal at `dist/charity-cabin-rehearsal.mp4` shows an earlier real emulator upgrade, the resulting web room and the postcard save. [Challenge FAQ](https://github.com/onirodeveloper/hackatum2026-challenge/blob/fe23fc77e361bc5568986e536382432b09f6595a/FAQ.md#who-records-the-demo-video) · [Rehearsal evidence](TEST_REPORT.md)

## Run of show

| Time | On screen | Say |
| --- | --- | --- |
| 0–15 s | Tap the Cabin widget on the Huawei home screen to open the native cabin. | “Charities can plan around gifts that arrive every month. Charity Cabin makes that commitment visible. This is a demo account with simulated payments.” |
| 15–45 s | On Oniro, collect Glimmers and upgrade a ready furnishing. Refresh the same donor’s desktop browser and show the matching art and balance. | “I’ve used my Glimmers to upgrade the cabin. The phone and browser share the same account, so the change appears in both.” |
| 45–75 s | Open Impact and preview the postcard. On Huawei, show the system share sheet. On Oniro, save the PNG and show it in Files. Pick one handoff for the recording. | “I can take a snapshot of the cabin and its impact outside Charity Cabin.” |
| 75–90 s | Hold on the postcard or return to the launcher widget. | “The web cabin and giving model already existed. We built the native donor app, shared REST integration and system features during the challenge.” |

## Prepare

1. Start the isolated backend, bridge and emulator. Install the signed HAP and sign in to the web and native app with the same seeded donor. Use the separately signed handset HAP for Huawei footage. [Setup](DEV_SETUP.md)
2. Reset the disposable emulator/backend fixture before each take. The seeded run collected 25 Glimmers and spent 113 on the available bed upgrade. Verify the starting balance and ready item before recording. [Fixture command](DEV_SETUP.md) · [Observed journey](TEST_REPORT.md)
3. Add the Cabin widget to the Huawei launcher in advance. Rehearse its tap and the chosen share or save path. Keep personal notifications, terminal output, account credentials and private files off camera.

## Record

Start a loopback-only relay from the native checkout and connect a VNC viewer to `127.0.0.1:55901`. Capture the emulator and browser at readable sizes. Add the Huawei widget clip with the phone’s screen recorder, using synthetic data only.

```sh
socat TCP4-LISTEN:55901,bind=127.0.0.1,reuseaddr EXEC:'./scripts/dev vnc-stdio'
```

Review the simulation label, shared state change and system handoff at normal playback speed. Save the reviewed take as `charity-cabin-demo.mp4`.

## Fallback

If the Huawei phone is unavailable, show the Oniro Cabin widget if installed, then use **Save postcard** and show the PNG in Files. Reset the local fixture if the upgrade is unavailable. Retain the screenshots as supporting evidence if recording fails. The official recording remains outstanding until attached.
