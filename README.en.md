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
| Tablet, PC | Planned |

## Status

**Verification stage. Not usable yet.** There is no installable build.

Checks that have passed so far (full records are in a local VERIFICATION-RESULTS document, not yet published in this repository):

| ID | What | Result |
| --- | --- | --- |
| V-01 | Rust cross-compiles to `aarch64-unknown-linux-ohos` on a Windows host | Passed |
| V-02 | The Tauri-independent dependencies of the upstream Rust backend build for HarmonyOS | Passed (2 TLS config changes needed) |
| V-03 | Rust → N-API → HAP, called on a cloud device (Mate 90, HarmonyOS 7.0.0.130) | Passed |
| V-04 | Host-side unit tests and golden vectors for core logic | Passed (15/15; one Unicode version difference found) |
| V-06/07/08 | ArkWeb capabilities, bridge security, bridge throughput (device probes) | Mostly passed; 3 open issues |
| V-09 | SQLite engine consistency | Passed on host; device side pending review |

Not yet verified: running the original front end fully offline in ArkWeb (V-05), data interoperability with the desktop app (V-11), input methods, performance, background resume, and more.

The `harmony/port` branch currently holds the upstream source plus a few port patches. The HarmonyOS host project is not published here yet (planned).

## Architecture

ArkWeb hosts the original NoteGen front end, an ArkTS host provides system features, and a Rust core reuses the upstream backend logic (called through N-API).

## Data interoperability with the desktop app (goal)

The goal is to share data with the NoteGen desktop app: notes stay plain Markdown files, and the database schema and sync protocol stay the same. This is still being verified (V-11) and is not guaranteed today.

## Building

Build instructions are not published in this repository yet (planned).

## Modifications

As required by GPL-3.0 section 5(a), the changes to the original work are:

| Date | Change |
| --- | --- |
| 2026-12-16 | Created the `harmony/port` branch from NoteGen 0.41.0 (upstream commit `5247db2`) |
| 2026-12-16 | `src/lib/check.ts`: treat the `ohos` platform as mobile (prototype) |
| 2026-12-16 | Replaced the README with this port's description (Chinese `README.md`, English `README.en.md`); removed upstream `README.zh-CN.md` |

Planned changes: add a HarmonyOS host (ArkTS + ArkWeb), adapt the upstream Rust backend into a core library that runs on HarmonyOS, and change the app name and icon.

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
