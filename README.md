# trismegistus-mac

[![CI](https://github.com/xMuramasa/trismegistus-mac/actions/workflows/ci.yml/badge.svg?branch=develop)](https://github.com/xMuramasa/trismegistus-mac/actions/workflows/ci.yml)
![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)
![SwiftUI](https://img.shields.io/badge/SwiftUI-macOS_26-000000?logo=apple&logoColor=white)
[![License: MIT](https://img.shields.io/badge/license-MIT-green)](LICENSE)

A native macOS companion for [Hermes Agent](https://hermes-agent.nousresearch.com) running on a home server: a menu
bar app for chat, a glance and approvals, and a three-column review console for what waits on you. It talks to the relay in
[hermes-relay](https://github.com/xMuramasa/hermes-relay) over the same WebSocket protocol as the Android app
([trismegistus-android](https://github.com/xMuramasa/trismegistus-android)). SwiftUI, Swift 6 strict concurrency,
macOS 26. What it does and why: [SPEC.md](SPEC.md).

<p align="center">
  <img src="design/ui-draft/95b-window-review-home.png" alt="Review: approvals, runs and issues waiting on you, newest first" width="49%" />
  <img src="design/ui-draft/13e-a3-github.png" alt="GitHub: the project board and an issue with its decisions and checklist" width="49%" />
</p>
<p align="center"><sub>The window's design (the a3 skin since #69; the review console since #95). Penpot renders, with sample data.</sub></p>

## Highlights

- **Menu bar and review console.** The menu bar glyph shows the connection and pending approvals; the popover lists
  conversations by source (app, Telegram, terminal, one-shot and cron runs), holds the chat and hands any chat to Hermes
  Desktop (Open in Hermes Desktop). The window is the review console: Review (approvals, live and failed runs, finished
  runs whose issue is open, issues at Needs check or labelled needs-design / needs-decision), GitHub and Agents. It
  complements Hermes Desktop, the workbench, which has the terminal, scheduled jobs, search, model and effort controls.
- **Live runs.** Tool progress as it happens, steer or stop a turn, retry or edit a prompt.
- **Approvals and alerts.** Once, This session or Deny from the banner or a notification. Runs that finish or fail
  while you look elsewhere mark their conversation and play a sound, through macOS notifications so Focus applies.
- **GitHub and agents.** The project board and issues, a needs-check inbox for work waiting on review, and background
  agent runs dispatched from an issue.
- **Safe defaults.** The device token lives in the login Keychain, never in preferences or logs; images are resized
  and stripped of EXIF before upload.

## How it's built

- **`TrismegistusKit`**: a Swift package with no dependencies beyond Foundation: protocol types, the relay client
  (WebSocket + REST), reconnect and replay, the state model. Its tests run on Linux too, in CI.
- **`TrismegistusUI`** and **`App/`**: the SwiftUI views (with snapshot tests) and the app target, generated with
  XcodeGen.
- **`protocol/`**: a copy of the relay's JSON Schema and example messages. Contract tests decode and round-trip every
  valid example and reject the invalid ones; a test fails when the copy is stale.
- **Design tokens**: colours, spacing, type and radii are generated from `design/tokens.json`, shared with the
  Android app, and `scripts/check-tokens.sh` fails on any raw value in a view.

Built and tested on a Mac over SSH from the home server (`scripts/mac-build.sh`, `scripts/mac-test.sh`); `scripts/`
has the rest. Status: in daily use on a MacBook (release `v2026.11.24`).
