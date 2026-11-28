# Charity Cabin demo

Target roughly 90 seconds for the official recording. The participant records and submits it. A 43-second captioned rehearsal is available locally at `dist/charity-cabin-rehearsal.mp4`. It shows live emulator input, saved postcard confirmation, and a side-by-side comparison of the resulting web and native rooms. [Challenge FAQ](https://github.com/onirodeveloper/hackatum2026-challenge/blob/fe23fc77e361bc5568986e536382432b09f6595a/FAQ.md#who-records-the-demo-video)

## Opening pitch

“Charities can plan around the gifts that arrive every month. Charity Cabin makes that quiet commitment visible. Your giving builds a cabin, and each cause you support stays part of the story.”

## Run of show

| Time | On screen | Narration |
| --- | --- | --- |
| 0–10 sec | Start on the native Oniro cabin with the browser nearby. | “This is Charity Cabin running natively on Oniro. I’m using a local demo donor account. Monthly gifts are simulated and no money moves.” |
| 10–35 sec | Collect available Glimmers. Show the ready fireplace upgrade and take it to level 3. Pinch-zoom the cabin, pan beginning on a furnishing and tap the same item to show its details. | “My giving has made this fireplace ready to grow. A tap upgrades it; I can also look around the room, even when I start my drag on a furnishing. A tap still opens its details.” |
| 35–50 sec | Refresh the same donor's web cabin. Show the level 3 fireplace and 133 Glimmers in both views. | “The web and phone share the same Charity Cabin account. The upgrade appears in both because they use the same backend.” |
| 50–75 sec | Open Impact and the postcard. Press the PNG action, choose a destination in the system file picker and open the image in Files. | “I can take the cabin and a small impact summary outside the app. Oniro renders the card and gives me control over where it goes.” |
| 75–90 sec | Hold on the postcard or the native preview. | “The web cabin and giving model were already here. We built the native app, the REST integration and the system postcard handoff for the challenge.” |

## Prepare and rehearse

1. Start the local backend and containerized emulator using [DEV_SETUP.md](DEV_SETUP.md). Use the tested backend revision recorded in [ARCHITECTURE.md](ARCHITECTURE.md).
2. Use the backend's own seeded development fixtures and leave Stripe credentials unset. Sign in as the documented demo donor in the browser and on the native app. Use a disposable local database for repeatable takes.
3. Run the local `scripts/demo-reset.sql` fixture in the native-demo database before the take. It restores the level-2 fireplace upgrade at 113 Glimmers and the documented seeded donor balance. If you spend the Glimmers during rehearsal, rerun the reset against that disposable database. Return to the cabin before recording.
4. Rehearse the save and open sequence on the final installed HAP. Confirm the preview has the expected room art and impact summary. Confirm no personal contact details, account identifiers or payment metadata appear in the export.
5. Rehearse the fallback, copying the text summary and pasting it in a second local app or text input through the system paste action. Cancel the picker once to check recovery separately from the recording.

## Record the demonstration

1. Start the loopback-only VNC relay below from the native checkout and leave it running during the take. Connect a VNC viewer such as Remmina to `127.0.0.1:55901`. Keep the desktop browser open on the same donor's cabin.
2. Use the desktop's screen recorder or OBS to capture the emulator and browser in the same 1080p frame. Arrange the windows before recording so the phone's controls and the web room are both legible. Record microphone narration or add captions.
3. Start recording with the cabin already signed in. Collect 25 Glimmers, spend 113 on the fireplace upgrade, and reload the browser room. Then show the system save UI and the exported file. Keep the API URL setup, terminal and test passwords out of the recording.
4. Review the resulting video at normal speed. Verify legible confirmation of furniture placement, continuity, the system handoff and the payment simulation label. Trim idle time and save the chosen take as `charity-cabin-demo.mp4`. The participant attaches the reviewed recording to the official submission.

```bash
socat TCP4-LISTEN:55901,bind=127.0.0.1,reuseaddr EXEC:'./scripts/dev vnc-stdio'
```

## Fallback plan

- If the runtime lacks a document picker or image viewer, demonstrate the verified text-copy action and paste in another app on camera. Say which system action the viewer is seeing and describe PNG export status accurately.
- If the fireplace upgrade is unavailable, restore the disposable demo fixture with the documented reset command. Keep the upgrade and browser refresh in one take.
- If the final runtime cannot be captured, retain safe screenshots and describe the failed recording in the test report. The official recording remains outstanding.
