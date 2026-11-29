# Development setup

Charity Cabin builds inside Docker. Its independent SvelteKit repository supplies the web app, the REST API and development data. A collaborator with access can use the backend clone command below. Both checkouts can be anywhere on the same Linux machine. Commands use sibling directories for convenience. [Tested revisions](ARCHITECTURE.md)

## Prerequisites

- Linux x86_64, Docker Engine and Compose v2 or later, Bash, GNU tar, and `flock`/`setsid` from `util-linux`. Allow about 20 GB of free Docker disk space and 6 GB of available RAM for the initial download, extraction, emulator and builds.
- Access to `/dev/kvm` for normal emulator performance. The script only passes through that device when its caller can read and write it and adds the device's group to the container. `CHARITY_ACCEL=kvm` requires KVM and fails early when it is inaccessible. `CHARITY_ACCEL=tcg` explicitly selects software emulation.
- Git and the Node `npm` toolchain used by the [backend](https://github.com/abfahrt-hackatum/charity-cabin/tree/feat/rest-api). Node also runs the restricted bridge listener on the host.

The container uses the official Eclipse Oniro App Builder CLI 0.23.0, OpenHarmony SDK 6.1 / API 23, Linux command-line tools 5.1.0.840 (Hvigor 5.18.5), and Java 17 for offline signing. The test image is the official Oniro emulator x86_64 release v7.0.4. Docker gives the development container a private network with zero published ports. Named volumes retain the SDK, emulator data, signing files, dependency caches, and incremental build outputs. Host source is copied into a Docker volume from an explicit path list. Browser automation, if used, targets the host-local web app. [Oniro App Builder](https://github.com/eclipse-oniro4openharmony/oniro-app-builder/tree/63c4d748baea695eb87d0444e24febcadaf30927) · [Headless emulator CI](https://github.com/eclipse-oniro4openharmony/oniro-app-builder/blob/63c4d748baea695eb87d0444e24febcadaf30927/.github/workflows/emulator-run.yml) · [Oniro emulator v7.0.4](https://github.com/eclipse-oniro4openharmony/device_board_oniro/releases/tag/v7.0.4)

## Start the backend

Run in a terminal dedicated to the backend. The migration touches the isolated `.wrangler/native-demo` store. In native development mode Vite uses this store and the repository's `.env.example`. The demo uses seeded accounts, local D1/R2, and simulated payments.

```bash
git clone --branch feat/rest-api https://github.com/abfahrt-hackatum/charity-cabin.git charity_cabin
cd charity_cabin
# Check out the tested feat/rest-api commit from ARCHITECTURE.md when reproducing a release.
npm ci
npm run db:migrate:local -- --persist-to .wrangler/native-demo
npx wrangler d1 execute DB --local --persist-to .wrangler/native-demo --file scripts/demo-reset.sql
npx wrangler d1 execute DB --local --persist-to .wrangler/native-demo --file scripts/maxed-reset.sql
CHARITY_CABIN_NATIVE_DEV=1 npm run dev -- --host 127.0.0.1 --port 5173 --strictPort
```

The reset scripts create the safe donor/NGO demo fixtures in the dedicated local native-demo database. They erase and reseed only that local demo state; do not use them against a remote database. To reset a demo account between takes, stop the Vite process, rerun both commands, and restart it. For an existing checkout, verify its root, branch, revision, and working-tree state before switching or updating it. Keep the Vite terminal running. Check `curl -fsS http://127.0.0.1:5173/api/v1/health` from the host.

## Start Oniro

Run in the native repository with the backend still running. `bootstrap` downloads the SDK, the command-line tools, and the pinned emulator image on first use. Later runs reuse their volumes. `up --build` rebuilds the thin container after a Dockerfile change.

```bash
scripts/dev up
scripts/dev bootstrap
scripts/dev emulator start
scripts/dev backend-proxy 5173
scripts/dev doctor
```

The emulator uses QEMU's user-mode network. `10.0.2.2:5173` is the guest's alias for a container-loopback listener, which forwards to the dedicated Docker bridge host address. The host listener only accepts the Oniro container's source address and forwards to the Vite process on host loopback. The `5173` argument is the host backend port. The guest port stays `5173` if the host backend uses a different port. Restart `backend-proxy` after a container recreation or a change to the backend port. Use `http://10.0.2.2:5173` in the emulator's **Server connection** to reach this local backend. The app otherwise defaults to the published preview API at `https://feat-rest-api-charity-cabin.cloudflare-016.workers.dev`.

## Build, launch and test

```bash
scripts/dev lint
scripts/dev build
scripts/dev verify
scripts/dev artifact
sha256sum dist/charity-cabin.hap
scripts/dev install dist/charity-cabin.hap
scripts/dev launch --smoke
scripts/dev test --timeout 25000
```

The Hypium suite's cabin, Shop, Impact and Settings journeys need a signed-in demo donor and seeded cabin data on the emulator. From the backend checkout, reset the fixture with `npx wrangler d1 execute DB --local --persist-to .wrangler/native-demo --file scripts/demo-reset.sql`. Start the app with the backend and bridge up, sign in with the documented donor if needed, and check that the cabin shows two unread posts. Then run `scripts/dev test --timeout 25000`. The suite marks the synthetic news as read and changes the synthetic giving split. Reset the isolated fixture before each repeat and before handing over the emulator, then force-stop and relaunch Charity Cabin. Native unit and Studio artwork tests do not need a donor session.

`build` and `test` perform offline OpenHarmony developer signing automatically when the workspace needs it. `scripts/dev sign` runs the signing step explicitly. The host checkout keeps its unsigned `build-profile.json5`. The signed profile and SDK developer material live in Docker's `workspace` volume. The SDK’s `pki_internal` profile is intended for OpenHarmony development. On the validated emulator the SDK profile’s 2023 validity date is informational, and the verified signed HAP installs successfully. `scripts/dev verify dist/charity-cabin.hap` reports the artifact's signature, bundle, and profile. `artifact` exports the signed HAP from the workspace into `dist/`. `test` uses Oniro's Hypium runner and installs the test HAP as needed. After testing, install and launch the exported release candidate again if the goal is to verify the exact delivered file.

## Inspect the device

```bash
scripts/dev emulator status
scripts/dev device-cli devices --long
scripts/dev hdc shell param get const.ohos.apiversion
scripts/dev layout --flat
scripts/dev screenshot dist/screen.jpeg
scripts/dev input --type click --target 'Sign in'
scripts/dev input --type swipe --x 200 --y 650 --x2 200 --y2 300 --speed 450
scripts/dev input --type keyEvent --key Home
scripts/dev logs -T testTag
scripts/dev device-cli wait --target 'Sign in' --timeout 15000
```

Check the current hierarchy before using a label or injecting text. `scripts/dev input --help` lists target IDs, selector syntax, gesture coordinates, and keyboard controls. The `device-cli` passthrough selects the loopback-only emulator address for other Oniro commands, including `replay`, `wait`, and crash reports. Use `scripts/dev cli api show <symbol>` or `scripts/dev cli api search <terms>` to inspect the installed SDK declarations. [Oniro CLI reference](https://github.com/eclipse-oniro4openharmony/oniro-app-builder/tree/63c4d748baea695eb87d0444e24febcadaf30927/packages/cli) · [Official Oniro agent skills](https://github.com/eclipse-oniro4openharmony/agent-skills/tree/0f878dfbd0ca855e1865fb947cc58de9727dfafd/skills)

### Optional VNC view and recording

Run this in the native checkout and leave it open while a VNC viewer connects to `127.0.0.1:55901`. This uses `socat` for a foreground host-loopback relay, and Docker publishes no ports. Close the relay with Ctrl+C when finished. Use your desktop recorder on the viewer window. [Demo instructions](DEMO.md)

```bash
socat TCP4-LISTEN:55901,bind=127.0.0.1,reuseaddr EXEC:'./scripts/dev vnc-stdio'
```

## VS Code

Open this checkout and run **Tasks: Run Task**. Tasks cover ArkTS checks, signed builds, the native test suite, installation, and smoke launch. **Run Build Task** runs the signed build. Use the script commands to start the container, emulator and backend proxy first.

## Huawei handset signing

The Oniro offline signing profile works on the project emulator. A Huawei HarmonyOS 7/API 26 handset rejected it at install with `9568393`. A separate HAP signed with a Huawei developer certificate and matching debug profile for `org.charitycabin.app` installed and launched on the phone registered in that profile. Keep the signing files and passwords outside Git. The unsigned input comes from the same Docker build.

```bash
umask 077
docker compose exec -T oniro cat /workspace/entry/build/default/outputs/default/entry-default-unsigned.hap > dist/charity-cabin-unsigned.hap
```

Use the HarmonyOS CLI signing tool inside Docker with the developer's signing material. The tested signing options include `-compatibleVersion 20 -signCode 1`. Install the resulting HAP using USB HDC, launch `EntryAbility` in module `entry`, and set the HTTPS API origin under **Server connection**. Check that its `/api/v1/health` returns 200 before signing in. A debug HAP embeds its device-specific profile, so keep it local for that handset. [Huawei signing guide](https://developer.huawei.com/consumer/en/doc/HarmonyOS-Guides/ide-command-line-building-app/)

## Troubleshooting and cleanup

- `scripts/dev doctor` reports tool versions, emulator health, the QEMU arguments, and open KVM descriptors. `scripts/dev emulator status` checks the headless instance separately. If you need to change accelerators, stop the guest first, bring the container down, and start it with the same `CHARITY_ACCEL` setting for `up` and `emulator start`.
- `scripts/dev hdc shell power-shell wakeup` can wake the display. If `launch` reports a locked display after boot, wait for the launcher to settle and retry.
- If the guest cannot reach the backend, check its base URL, validate host health, and rerun `scripts/dev backend-proxy`. Keep both backend and container running. A host-loopback backend can remain off the LAN throughout.
- The Oniro image has no usable system CA store (`/system/etc/certs` is absent), so an HTTPS origin fails from the emulator. Use the local `http://10.0.2.2:5173` bridge there; the published preview origin is the default for the handset.
- `scripts/dev clean` removes this project's incremental build output inside its workspace. `scripts/dev emulator stop` preserves the guest data. `scripts/dev down` stops the bridge and container while retaining project volumes. When intentionally discarding the project, use `docker compose down --volumes` after `scripts/dev down` to remove this Compose project's SDK, caches, signing files, and emulator data. Other Docker projects are independent.
