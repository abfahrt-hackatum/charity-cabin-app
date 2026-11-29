# hackaTUM 2026 Huawei Challenge checklist

**Submission is pending.** The participant must publish the two tested source revisions, attach the working HAP and official recording, and verify that the submitted package uses signing accepted by the organizers. Finish the candidate regression and link its exact checksum before handover. [Test report](TEST_REPORT.md) · [Feature evidence](FEATURE_PARITY.md)

## Official sources

The challenge statement governs entry requirements. The organizer repository was reviewed at `fe23fc77e361bc5568986e536382b09f6595a`. All 22 workshop pages were rendered and visually inspected. OCR provided searchable text because the PDF has no text layer.

- [Challenge statement](https://github.com/onirodeveloper/hackatum2026-challenge/blob/fe23fc77e361bc5568986e536382b09f6595a/huawei-challenge.md) · [Setup README](https://github.com/onirodeveloper/hackatum2026-challenge/blob/fe23fc77e361bc5568986e536382b09f6595a/README.md) · [FAQ](https://github.com/onirodeveloper/hackatum2026-challenge/blob/fe23fc77e361bc5568986e536382b09f6595a/FAQ.md) · [Workshop PDF](https://github.com/onirodeveloper/hackatum2026-challenge/blob/fe23fc77e361bc5568986e536382b09f6595a/presentation/Huawei%20Challenge%20Workshop.pdf)
- Official [AGENTS.md](https://github.com/onirodeveloper/hackatum2026-challenge/blob/fe23fc77e361bc5568986e536382b09f6595a/default_template/AGENTS.md), [brief template](https://github.com/onirodeveloper/hackatum2026-challenge/blob/fe23fc77e361bc5568986e536382b09f6595a/default_template/project%20scaffolds/HACKATHON_BRIEF.md), [AI template](https://github.com/onirodeveloper/hackatum2026-challenge/blob/fe23fc77e361bc5568986e536382b09f6595a/default_template/project%20scaffolds/AI_WORKFLOW.md), [participant resources](https://github.com/onirodeveloper/hackatum2026-challenge/tree/fe23fc77e361bc5568986e536382b09f6595a/default_template/hackathon-resources), [quickstart](https://github.com/onirodeveloper/hackatum2026-challenge/blob/fe23fc77e361bc5568986e536382b09f6595a/quickstart-guide.md) and [Oniro FAQ](https://github.com/onirodeveloper/hackatum2026-challenge/blob/fe23fc77e361bc5568986e536382b09f6595a/oniro-faq.md)

## Requirements and deliverables

| Requirement | Source | Status, evidence and remaining action |
| --- | --- | --- |
| **Mandatory** Native app for HarmonyOS, OpenHarmony or Oniro | Statement, Challenge and Technical Requirements. Slides 8, 10–12 | **Verified.** Path A ArkTS/ArkUI app built, installed and exercised. Path B and C packaging requirements are inapplicable. [Test report](TEST_REPORT.md) |
| **Mandatory** Target API 20+ with minimum API 20 and a compatible SDK | Statement, Technical Requirements. Setup README, Create a project. FAQ, Building and testing. Slide 9 | **Verified.** Compile/target API 23, minimum 20. OpenHarmony SDK 6.1.0.31. [Environment](ENVIRONMENT_STATUS.md) |
| **Mandatory** Compatible device or emulator execution | Statement, Technical Requirements. Setup README, Start building. Slides 11, 16 | **Verified on recorded builds.** Oniro v7.0.4 and a Huawei phone, both API 26. Verify the submitted artifact by checksum. [Test report](TEST_REPORT.md) |
| **Mandatory** Demonstrate a real platform capability and explain verification | Statement, Technical Requirements. Slides 11, 14, 18, 20 | **Verified.** Form Kit widgets, HarmonyOS share sheet, Oniro system PNG save and actionable local reminders. Picker cancellation passed. Permission denial remains unverified. [Test report](TEST_REPORT.md) |
| **Mandatory** Public source repository | Statement, Deliverable 1. FAQ, Submission. Slide 16 | **Pending owner action.** Review public-safe history and publish the tested native and backend revisions. [Architecture](ARCHITECTURE.md) |
| **Mandatory** Reproducible setup, build, install and launch | Statement, Deliverable 2. Setup README, From zero to submission. Slides 11, 16, 20 | **Documented and exercised locally.** Repeat from public checkouts after publication. [Setup](DEV_SETUP.md) |
| **Mandatory** Working signed HAP | Statement, Deliverable 3. FAQ, Signing. Slides 14, 16, 20 | **Built and tested locally.** Export `dist/charity-cabin.hap`, verify its checksum and attach the accepted package. The SDK’s offline profile is expired and the tested emulator accepts it. Confirm the organizers’ distribution expectations. [Artifact records](TEST_REPORT.md) |
| **Mandatory** Brief participant-recorded demo | Statement, Deliverable 4 and Evaluation Criteria. FAQ, Who records the demo video? Slides 16, 18, 20 | **Pending.** A captioned local rehearsal exists. The participant records and attaches the official demo. [Demo guide](DEMO.md) |
| **Mandatory** Architecture and implementation description | Statement, Deliverable 5. Slide 16 | **Documented.** Includes the two repos, data flow, authentication, REST and platform APIs. [Architecture](ARCHITECTURE.md) |
| **Mandatory** Public-safe AI workflow disclosure when used | Statement, Use of AI and Deliverable 6. FAQ, Submission. Default AI template. Slides 16–17 | **Documented.** Models, agents, skills, tools, prompts, reviews, verification, failed approaches and limitations are recorded. Complete owner review before publication. [AI workflow](AI_WORKFLOW.md) |
| **Conditional** Further disclosure for a shipped AI feature | Statement, Use of AI and Deliverable 7. Slides 16–17 | **Inapplicable.** AI was used in development. [AI workflow](AI_WORKFLOW.md) |
| **Mandatory** README platform feedback | Statement, Deliverable 8 and Evaluation Criteria. FAQ, Submission. Slides 16, 18 | **Documented.** Includes actual toolchain, signing, device and system behavior. [README](README.md#harmonyosopenharmonyoniro-platform-feedback) |
| **Mandatory** Public-safe sources and evidence | Statement, Use of AI. FAQ, Signing. Default AGENTS.md. Slide 17 | **Audited for earlier revisions.** Recheck both histories, screenshots, recording and attachments before publishing. Keep signing material and personal data private. |

## Workshop guidance and source differences

- **Recommended.** Use a supported toolchain, prove installation early and finish one capability end to end. Oniro App Builder and the official skills supported an early scaffold smoke test and the later product builds. DevEco is the workshop’s suggested option. The FAQ’s Oniro setup uses SDK API 23 and an API 26 emulator, while the participant README’s DevEco example uses target API 24. [Setup](DEV_SETUP.md) · Slides 9, 14–15, 20–21.
- **Recommended.** Test physical hardware where available, document the simulation and show running software. The Huawei handset passed install and device-specific checks. Payments, the sample account and optional time advances are simulated. The statement’s runtime requirement allows either an emulator or compatible hardware. [Demo guide](DEMO.md) · Slides 16, 18, 20, 22.
- **Recommended.** Keep the brief, README and AI log current, verify tool success with device outcomes and record early. The DevEco capability matrix and FAQ device/log advice were reviewed. The optional DevEco download and event Discord QR resources were outside the Oniro workflow. The reviewed materials give no fixed recording length or upload destination. [Environment](ENVIRONMENT_STATUS.md) · Slides 17, 20–22.
- Slide 13 cautions against a straightforward port in the system-feature path. The statement permits a port that solves a non-obvious problem. The Cabin widget and native postcard demonstrate the donor experience outside the app. [Brief](HACKATHON_BRIEF.md)

## Judging evidence

| Criterion | Weight | Evidence |
| --- | ---: | --- |
| Innovation, ambition and usefulness | 25% | Unification connects one donor account across the native cabin, browser and widget. The postcard extends the impact view into the operating system. [Brief](HACKATHON_BRIEF.md) |
| Demonstration | 25% | Native upgrades and purchases appear in the web room. The rehearsal and device captures show working software and distinguish simulated payments. Official participant video remains pending. [Demo](DEMO.md) · [Test report](TEST_REPORT.md) |
| Technical execution and platform use | 25% | Shared services and D1 state. Recorded runs passed 62 web unit, eight compiled Worker API, 13 native regression and four widget-summary checks. Widget, share, file and notification interactions ran on device. [Test report](TEST_REPORT.md) |
| Reproducibility and transparency | 25% | Independent revisions, Docker workflow, artifact records, known limits and AI provenance. Candidate verification and public access remain pending. [Setup](DEV_SETUP.md) · [AI workflow](AI_WORKFLOW.md) |
