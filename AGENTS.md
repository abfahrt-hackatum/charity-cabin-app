# Charity Cabin agent guide

This project is a native OpenHarmony/Oniro entry for the [hackaTUM 2026 Huawei Challenge](https://github.com/onirodeveloper/hackatum2026-challenge/blob/fe23fc77e361bc5568986e536382432b09f6595a/huawei-challenge.md). Read [HACKATHON_BRIEF.md](HACKATHON_BRIEF.md), [AI_WORKFLOW.md](AI_WORKFLOW.md), and [SUBMISSION_CHECKLIST.md](SUBMISSION_CHECKLIST.md) when starting a session. The published challenge statement governs submission. Its [official agent template](https://github.com/onirodeveloper/hackatum2026-challenge/blob/fe23fc77e361bc5568986e536382432b09f6595a/default_template/AGENTS.md) describes the baseline workflow.

## Repository ownership

- This repository owns ArkTS, ArkUI, tests, container tooling, evidence and submission documents. Start work on a branch and leave publication and merging to the maintainers.
- The independent SvelteKit backend is [abfahrt-hackatum/charity-cabin](https://github.com/abfahrt-hackatum/charity-cabin), typically checked out at `../charity_cabin`. All backend edits and commits belong on `feat/rest-api`. Verify Git state and use explicit repository paths for each Git operation. Preserve existing changes and worktrees.
- Reuse the backend D1/R2 data and services. Changing a shared rule requires API integration tests and existing web regression tests.

## Native development and verification

- Build, sign, test and run the emulator exclusively inside Docker. Use the Eclipse Oniro `ohos-app-scaffold` and `ohos-app-dev` skills and the `oniro-app` CLI documented in [DEV_SETUP.md](DEV_SETUP.md). Keep the emulator running between builds.
- Target API 20 or later and declare API 20 as the minimum. Run on a compatible device or emulator, produce a signed HAP, and show a real platform capability. Label demo payments, test data and any simulations.
- Preserve host isolation. Keep signing keys and tokens outside Git. Pass only the required repository mounts and devices. Use scoped local services and local Wrangler D1/R2. Use synthetic accounts and keep production, real payments and real donation processing out of testing.
- The user has delegated implementation, architecture, UI, tests, and local commits for this project. Deterministic multi-step emulator automation is explicitly authorized. Coordinate a single device operator and delegate code by file ownership.

## Definition of done

Check the smallest relevant cases, run the native compiler, install the signed result, and exercise normal user paths through the real test backend. For platform changes, exercise the visible system behavior and any error or cancellation path that the target supports. Update [FEATURE_PARITY.md](FEATURE_PARITY.md) from observable results and record evidence in [TEST_REPORT.md](TEST_REPORT.md). A build or successful launch does not verify an interaction. Keep the architecture, setup, checklist and AI disclosure current. Review diffs and artifacts for secrets and personal data before committing. Report unverified requirements and leave any public upload, official recording submission, push or merge to the maintainers.
