<p align="center">
  <img src="design/app-icon.svg" width="160" height="160" alt="AI Usage app icon">
</p>

<h1 align="center">AI Usage</h1>

<p align="center">
  <strong>Your Claude and ChatGPT subscription limits, right in the macOS menu bar.</strong>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-12%2B-000000?logo=apple&logoColor=white" alt="macOS 12 or later">
  <img src="https://img.shields.io/badge/license-Apache%202.0-blue" alt="License: Apache 2.0">
</p>

AI Usage shows how much of your Claude (Pro/Max) and ChatGPT (Plus/Pro)
subscription limits you have used, without opening a browser or a terminal.
The menu bar shows the busiest main window of each provider, for example
`C 32% · O 15%` (C for Claude, O for OpenAI). Click it to see the details.

<p align="center">
  <img src="https://github.com/user-attachments/assets/8f7e885f-9115-4202-b000-b8c2e44b94a0" width="374" height="583" alt="The AI Usage card open under the menu bar, showing the Claude and ChatGPT usage windows">
</p>

## Features

- **Menu bar at a glance:** the busiest main window of each provider. It rolls
  over to 0% at the exact reset time.
- **Every usage window:** the 5-hour session, weekly and any model-specific
  weekly limits the provider reports, each with a usage bar, the percentage
  used and the time until it resets.
- **Plan and account:** the plan of each provider and its account email, partly
  hidden (`br•••@example.com`).
- **Clear status:** when the data was last updated, and a short message when
  something is wrong (not logged in, login expired, offline, rate limited).
- **Always fresh:** refreshes every 2.5 minutes, when you open the card and when
  your Mac wakes, plus a refresh button.
- **Native look:** a Liquid Glass card on macOS 26 and later that follows light
  and dark mode.
- **Open at Login** switch and **Quit AI Usage** (⌘Q) in the card.
- **Private:** reuses the logins of Claude Code and Codex CLI, never stores or
  refreshes tokens, and has no analytics.

## Requirements

- macOS 12 or later. "Open at Login" needs macOS 13 or later.
- [Claude Code](https://docs.anthropic.com/en/docs/claude-code) logged in with
  a Claude Pro or Max plan (run `claude` once and log in).
- [Codex CLI](https://github.com/openai/codex) logged in with your ChatGPT
  account (`codex login`, then "Sign in with ChatGPT").

> [!NOTE]
> AI Usage currently supports **one subscription per provider**: the Claude
> account Claude Code is logged into, and the ChatGPT account Codex CLI is
> logged into.

## Install

```sh
flutter build macos --release
cp -R "build/macos/Build/Products/Release/AI Usage.app" /Applications/
open "/Applications/AI Usage.app"
```

Then open the card and turn on "Open at Login". Install to `/Applications`
first: macOS registers the login item for the copy of the app that turns it
on, so enabling it from the build folder would register that path instead.
If macOS needs your approval, the card says so and has a button that opens
the Login Items page of System Settings.

The release build targets Apple Silicon (arm64) only. This works around
Flutter 3.41 with Xcode 27 failing universal builds at `lipo -verify_arch`
([flutter/flutter#189576](https://github.com/flutter/flutter/issues/189576)).
After upgrading to a Flutter version with the fix, delete the line
`EXCLUDED_ARCHS = x86_64;` from the Runner target's Release build settings in
`macos/Runner.xcodeproj/project.pbxproj` (in Xcode: Runner target → Build
Settings → Excluded Architectures → Release) to build a universal app again.

## How it works

The app calls two undocumented, read-only endpoints that the official tools use:

| Provider | Endpoints |
| --- | --- |
| Claude | `https://api.anthropic.com/api/oauth/usage`, plus `/api/oauth/profile` (at most once an hour) for the plan and email |
| ChatGPT | `https://chatgpt.com/backend-api/wham/usage` |

It reuses the logins of Claude Code and Codex CLI:

- **Claude:** the Keychain item `Claude Code-credentials`, read with
  `/usr/bin/security find-generic-password`. If it is missing, the app reads
  `$CLAUDE_CONFIG_DIR/.credentials.json`, then `~/.claude/.credentials.json`.
- **ChatGPT:** `$CODEX_HOME/auth.json`, or `~/.codex/auth.json` when
  `CODEX_HOME` is not set.

Tokens are only read. The app never refreshes, writes or logs them. It keeps
the Claude token in memory only, and reads it again after 15 minutes, when it
expires, or when Anthropic rejects it, whichever comes first.
When a token has expired, the provider shows "Login expired" until Claude Code
or Codex refreshes it.

When it refreshes:

- every 2.5 minutes per provider;
- when you open the card, if the last attempt is more than 90 seconds old;
- when the Mac wakes from sleep, with the same 90-second rule;
- when you press the refresh button.

A rate-limited provider (HTTP 429) waits for the server's `Retry-After`, or
60 seconds doubling on each consecutive rate limit up to 15 minutes, and is
skipped by the refresh triggers above until then. The other provider keeps
refreshing normally. The menu bar title rolls a window over to 0% at its exact
reset time, without making a request; the next refresh brings the new numbers.

## Privacy

- The last successful result of each provider is cached in
  `~/Library/Application Support/com.brunobarbosa.aiUsageBar/usage_snapshot.json`
  so the card has data right after launch. It holds the plan name, account
  email, the usage windows (label, percentage, reset time) and when they were
  fetched. It never holds tokens.
- No analytics, telemetry or crash reporting.
- Requests go only to Anthropic (`api.anthropic.com`) and OpenAI
  (`chatgpt.com`).
- The App Sandbox is turned off on purpose. A sandboxed app can't read
  `~/.claude` or `~/.codex`, and can't run `/usr/bin/security` to read the
  Keychain item Claude Code created.

## Caveats

- Only one subscription per provider is supported for now (see
  [Requirements](#requirements)).
- The endpoints are unofficial and undocumented. They may change or stop
  working at any time, and the app will show "Couldn't read usage" until it is
  updated.
- Anthropic's terms restrict using subscription OAuth tokens outside Claude
  Code. This app only reads your usage with the token Claude Code already
  stored, but it is still outside that use. Use it at your own risk.
- "Login expired" is normal when you haven't used Claude Code or Codex
  recently: their tokens are short-lived and this app never refreshes them.
  Run `claude` or `codex` once and the next refresh picks the new token up.

## Uninstall

1. Turn off "Open at Login" in the card.
2. Quit the app ("Quit AI Usage" in the card, or right-click the menu bar
   item).
3. Delete `/Applications/AI Usage.app`.
4. Delete `~/Library/Application Support/com.brunobarbosa.aiUsageBar`.

## Development

```sh
flutter run -d macos
flutter test
flutter analyze
```

Architecture, from the outside in:

- **Native shell** (`macos/Runner/`): `AppDelegate` hosts the Flutter view in a
  borderless, arrowless `NSPanel` (`CardPanel`, shown by `CardPanelController`)
  under an `NSStatusItem` (`StatusBarController`), forwards card and wake
  events, and registers the login item with `SMAppService`.
- **Platform channels:** `ai_usage_bar/status_bar` (title, popover height, quit,
  events) and `ai_usage_bar/launch_at_login` (status, enable, open Login
  Items), wrapped by services in `lib/data/services/status_bar/` and
  `lib/data/services/launch_at_login/`.
- **Cubits** (`lib/ui/usage/`): `UsageCubit` owns the refresh policy, backoff,
  snapshot cache and menu bar title; `LaunchAtLoginCubit` owns the "Open at
  Login" switch.
- **Repositories** (`lib/data/repositories/`): one per provider, turning API
  responses into domain models (`lib/domain/models/`), plus the snapshot cache.
- **Services** (`lib/data/services/`): HTTP, Keychain, credential files and the
  file system, each doing I/O only.

Dependencies are wired with `get_it` in `lib/di/dependency_container.dart`.

The `design/` folder holds the source artwork: `app-icon.svg` (the logo) and
`menubar-icon.svg` (the 18 pt menu bar template icon, shown only until the
first title arrives). The app icon itself is
the Icon Composer document `macos/Runner/AppIcon.icon`; open it in Icon
Composer to adjust its Liquid Glass look.

## License

Licensed under the [Apache License 2.0](LICENSE).
