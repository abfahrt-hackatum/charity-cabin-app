# How we built Charity Cabin with AI

We started with a fully agentic development loop. Codex wrote the native client, built and signed it in Docker, installed it on the Oniro emulator, and operated the app itself. Midway through the hackathon we changed who tested each iteration. The agent still implemented and flashed each feature, but a team member tried it on a Huawei phone and described what they saw. That became our main loop for the donor experience.

## Why we switched

The emulator could tell us whether a purchase survived a reload or a slider saved the right split. It was harder to judge whether the room *felt* like the web app. Mochi made the gap obvious. A build could pass while the character appeared to teleport between pieces of furniture. On the phone, the tester could point to the exact jump that looked wrong. The agent changed the animation timing, flashed another build, and the tester confirmed the hopping looked right.

The phone also exposed platform differences. The emulator could save a postcard PNG through the system picker, while the Huawei handset could open the native share sheet. The team checked each path on the device that supported it. [Device evidence](TEST_REPORT.md)

## Work log · 28–29 November 2026

| Stage | Agent work | How we checked it |
| --- | --- | --- |
| Map the existing product | Read the SvelteKit routes, trace donor actions to the database, and design a versioned REST API around the same services. | Web regression tests and Worker API integration tests on local synthetic data. |
| Establish a working native build | Configure Docker, signing, a persistent KVM emulator and its connection to SvelteKit. Build ArkTS screens in end-to-end slices. | Install the signed HAP, drive the UI, inspect screenshots and hierarchy, and read the resulting backend state. [Environment](ENVIRONMENT_STATUS.md) |
| Refine the donor room on hardware | Prioritize the fullscreen cabin, floating controls, purchase and upgrade animations, Mochi, postcards and onboarding. Sign in Docker and install in place over USB after each change. | The owner tried the builds and reported clipping, jump timing and tiny onboarding icons. The agent compared the corresponding Svelte code, inspected screenshots when requested and shipped targeted fixes. |
| Add home-screen features | Research platform options, then implement cabin widgets and local reminders. | Check widget sizes and updates on hardware, and exercise notification delivery and the action that opens the cabin. [Feature evidence](FEATURE_PARITY.md) |
| Prepare the submission | Audit the challenge, draft the brief and demo, and collect evidence. | Render the 22 workshop slides and check the OCR against them. Track remaining participant actions separately. [Checklist](SUBMISSION_CHECKLIST.md) |

## Tools and delegation

- **Codex, GPT-6 family.** The lead agent integrated work across the two repositories. Three sub-agents handled the backend API, Docker and emulator setup, and challenge research. Later tasks also divided native UI work by component. Exact model point releases were unavailable.
- **omp and DeepSeek V4 Flash** (`deepseek/deepseek-v4-flash`). A research lead and five read-only scouts examined challenge fit, Form Kit, other system integrations, intelligence features and the cabin data model. An omp implementation agent worked on the widget and reminders.
- **Eclipse Oniro skills and App Builder.** The team used the scaffold and development skills at revision `0f878dfbd0ca855e1865fb947cc58de9727dfafd` and App Builder 0.23.0. Other tools included the session shell, web search, image inspection, computer-use tools, HDC, Hypium and the Codex PDF skill (runtime 26.1123.11515). No external project MCP service was reported. [Development setup](DEV_SETUP.md)

## Prompts and reusable instructions

The initial brief asked the agents to port the existing Charity Cabin product to native ArkTS and ArkUI, keep the two repositories independent, reuse the SvelteKit backend on `feat/rest-api`, target API 20 or later, and verify real user journeys. Later directions narrowed the demo to the donor room and asked the agent to build and flash while the owner assessed each change on the handset. The repository guide preserves the working agreement. [Agent instructions](AGENTS.md)

## Limits and lessons

A passing build establishes that code compiles. It takes a donor journey to establish that a purchase persists, and a person watching the phone to judge whether a hop looks natural. We record those observations separately. Full regression runs apply to the revisions in the test report. Some later visual changes have only build and launch evidence. No independent human code review was recorded. [Verification report](TEST_REPORT.md)

AI was used to develop Charity Cabin. The application itself uses no inference API or model, and donor data does not need to be sent to a model for the product to work.
