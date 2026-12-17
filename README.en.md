<div align="center">

# JotBrew 轻萃

**Toss it in. Let AI brew it.**

JotBrew is a HarmonyOS port of the open-source NoteGen. Toss in your ideas like raw ingredients into a cup — no order, no formatting. When you're ready, AI slowly brews them into clear, useful notes.

<p>
  <a href="./README.md">简体中文</a>
  ·
  English
</p>

</div>

> [!IMPORTANT]
> **This is an unofficial port.** JotBrew is a modified version of [NoteGen](https://github.com/codexu/note-gen) by [codexu](https://github.com/codexu). It is not affiliated with, endorsed by, or connected to NoteGen or its author. The name "NoteGen" is used here only to describe where this project comes from.
>
> Original copyright notice (verbatim from the upstream [LICENSE](./LICENSE)): `Copyright (C) 2025 codexu, https://notegen.top/.`
>
> This project is also released under the [GNU General Public License v3.0](./LICENSE). Source code: <https://github.com/cnChenKai/note-gen> (branch `harmony/port`). See [Modifications](#modifications) for what was changed and when.

## The idea

The name comes from a picture:

- **Capturing** is tossing raw ingredients into a cup. A sentence, a screenshot, a link: drop it in as it comes, in any order, with no formatting.
- **Organizing** is left to AI. It slowly brews those ingredients into something worth keeping: a clear note you can keep editing.

This carries on NoteGen's own idea, "Capture first. Organize later.": capturing and organizing are two separate steps, so you never have to pick a title or structure before saving a thought.

JotBrew is Jot (write it down quickly) plus Brew. "Brew" also feels at home in open-source tooling, where many people use Homebrew every day.

## Target devices

| Item | Plan |
| --- | --- |
| OS | HarmonyOS 7 (API 26.0.0) |
| Phone | First priority |
| Tablet, PC | Planned (development milestone M2) |

## Status

**Verification complete; development has started. Not usable yet.** There is no installable build.

The verification stage (V-01 to V-21) ended on 2026-12-17. Per-check verdicts, test environments and evidence are in the [verification summary `ohos/docs/VERIFICATION-SUMMARY.md`](./ohos/docs/VERIFICATION-SUMMARY.md) (Chinese); raw records are in [`ohos/docs/VERIFICATION-RESULTS.md`](./ohos/docs/VERIFICATION-RESULTS.md). Highlights:

- Route confirmed: ArkWeb hosts the original front end, an ArkTS host provides system features, and a Rust core is called through N-API. The Tauri HarmonyOS branch was compared and will not be used.
- Working on cloud devices and the emulator: calling the Rust core through N-API; loading the original front end offline into its home page (0 external requests by default); the bridge allowlist (iframes cannot reach native features); atomic writes with 0 corruptions across 1000 forced kills; notifications, text-to-speech, sharing, OCR.
- Only partly verified, or moved to the development stage: data interoperability with the desktop app, input methods inside the editor, performance on real devices, folder picking, speech recognition with real audio, tablet and PC layouts, the store pre-submission test.

The next step is development milestone M1: a minimal build that can create, edit and save notes offline. The draft scope is in [`ohos/docs/PLAN.md`](./ohos/docs/PLAN.md) §8 (Chinese).

## Repository layout

| Path | Contents |
| --- | --- |
| root | NoteGen 0.41.0 upstream source plus a few port patches (see [Modifications](#modifications)) |
| [`ohos/`](./ohos/) | HarmonyOS port workspace: host prototype, probes, scripts and docs |
| [`ohos/harmony/`](./ohos/harmony/) | HarmonyOS host project prototype (ArkTS + ArkWeb); not a usable app yet |
| [`ohos/probes/`](./ohos/probes/) | Probe projects from the verification stage (N-API, ArkWeb, system features, SQLite, crash tests) |
| [`ohos/core-v02/`](./ohos/core-v02/), [`ohos/core-v04/`](./ohos/core-v04/) | Build probe and unit tests for the Rust core |
| [`ohos/tools/`](./ohos/tools/) | Build, signing, emulator and official-docs lookup scripts |
| [`ohos/docs/`](./ohos/docs/) | Architecture, plan, verification, status and store checklist (Chinese) |

## Architecture

ArkWeb hosts the original NoteGen front end, an ArkTS host provides system features, and a Rust core reuses the upstream backend logic (called through N-API). Details: [`ohos/docs/ARCHITECTURE.md`](./ohos/docs/ARCHITECTURE.md) (Chinese).

## Data interoperability with the desktop app (goal)

The goal is to share data with the NoteGen desktop app: notes stay plain Markdown files, and the database schema and sync protocol stay the same. The verification stage covered only part of this (a desktop backup reads back byte for byte, and an old database accepts the current schema code). Full interoperability will be tested during development and is not guaranteed today.

## Building

Only the host prototype and the probes can be built today, and the result is not a usable app.

- Requirements: Windows; Huawei Command Line Tools 26.0.1 (DevEco Studio is not needed); Rust with the `aarch64-unknown-linux-ohos` target.
- Environment: `. ohos/tools/env.ps1` (sets variables for the current PowerShell process only; the tool paths inside are the author's and need to be changed to yours).
- Build the prototype HAP: `ohos/tools/build-hap.ps1`.
- Signing: `ohos/tools/sign-hap.ps1`. Certificates and passwords are not in the repository; see [`ohos/docs/SIGNING-STEPS.md`](./ohos/docs/SIGNING-STEPS.md) for how to get them.
- Local emulator: see [`ohos/tools/emu/README.md`](./ohos/tools/emu/README.md).

Note: these scripts follow the author's local workspace layout, where the upstream source sits in an `upstream/` subfolder. In this repository the upstream source is the root, so the front-end build (`build-arkweb.ps1 -WithFrontend`) and the unit tests that compile upstream Rust files (`core-v04`) need path changes before they run here.

## Modifications

As required by GPL-3.0 section 5(a), the changes to the original work are:

| Date | Change |
| --- | --- |
| 2026-12-16 | Created the `harmony/port` branch from NoteGen 0.41.0 (upstream commit `5247db2`) |
| 2026-12-16 | `src/lib/check.ts`: treat the `ohos` platform as mobile (prototype) |
| 2026-12-16 | Replaced the README with this port's description (Chinese `README.md`, English `README.en.md`); removed upstream `README.zh-CN.md` |
| 2026-12-17 | Added the `ohos/` folder: HarmonyOS host prototype, verification probes, scripts and docs (the verification-stage workspace). No upstream files changed |
| 2026-12-17 | README: status set to "verification complete, development started"; build notes and docs now point to `ohos/` |

Planned changes: turn the `ohos/harmony/` prototype into the real app, adapt the upstream Rust backend into a core library that runs on HarmonyOS, and replace the icon (currently a placeholder).

## License

This project is released under the [GNU General Public License v3.0](./LICENSE). The `LICENSE` file is kept exactly as in upstream.

Source code: <https://github.com/cnChenKai/note-gen> (branch `harmony/port`)

## Acknowledgments

Thanks to NoteGen's author [codexu](https://github.com/codexu) and all NoteGen contributors. JotBrew's front end and backend logic come from their work.

<a href="https://github.com/codexu/note-gen/graphs/contributors">
  <img src="https://contrib.rocks/image?repo=codexu/note-gen" alt="NoteGen contributors">
</a>

Thanks also to everyone who has reported a problem, proposed an idea, improved a translation, written documentation, or contributed code.

Some of the open-source projects NoteGen uses: Tauri, Next.js, React, Tailwind CSS, shadcn/ui, Radix UI, Tiptap, CodeMirror, Yjs, mermaid, KaTeX, and others. The bundled [tauri-plugin-clipboard](./src-tauri/vendor/tauri-plugin-clipboard) (MIT, Copyright (c) 2024 Huakun Shen) keeps its own license. Each dependency's license is as stated in its own repository.
