# Repository Guidelines

## Project Structure & Module Organization
- `vCursor/vCursor.xcodeproj`: Xcode project for the macOS app.
- `vCursor/vCursor/*.swift`: App sources (e.g., `AppCoordinator.swift`, `EventTapController.swift`, `MenuView.swift`).
- `vCursor/vCursor/Assets.xcassets`: App assets and app icon.
- `vCursor/vCursor/vCursor.entitlements`: App Sandbox and runtime entitlements.
- `vCursor/build/Build/Products/<Config>/vCursor.app`: Build output (Debug/Release).
- Docs and assets: `README.md`, `FILE_INDEX.md`, `Icon.png`, kit notes.

## Build, Test, and Development Commands
- Open in Xcode: `open vCursor/vCursor.xcodeproj`.
- Debug build (CLI): `xcodebuild -project vCursor/vCursor.xcodeproj -target vCursor -configuration Debug build`.
- Clean: `xcodebuild -project vCursor/vCursor.xcodeproj -alltargets clean`.
- Run built app: `open vCursor/build/Build/Products/Debug/vCursor.app` (or `Release/vCursor.app`).
- Tests: No test target yet. After adding one, run: `xcodebuild -project vCursor/vCursor.xcodeproj -scheme vCursor -destination 'platform=macOS' test`.

## Coding Style & Naming Conventions (Swift)
- Indentation: 4 spaces; trim trailing whitespace; UTF‑8.
- Naming: Types/Enums in UpperCamelCase; methods/vars in lowerCamelCase; files match primary type (e.g., `OverlayController.swift`).
- Imports: Prefer module‑scoped imports; keep sorted; avoid unused.
- Access control: Default to internal; mark `public` only when needed; prefer `final` where applicable.
- UI: Use SwiftUI previews guarded behind `#if DEBUG`.

## Testing Guidelines
- Framework: XCTest. Create `vCursorTests` and (optionally) `vCursorUITests` targets.
- Naming: `ThingTests.swift`; test methods `test_doesWhat_whenGiven_input`.
- Coverage: Aim ≥80% for new/changed code; focus on controllers and key logic (e.g., hotkeys, event taps). 
- Run: From Xcode Product > Test or CLI as above.

## Commit & Pull Request Guidelines
- Commits: Imperative present tense; small, focused. Conventional prefixes encouraged: `feat:`, `fix:`, `refactor:`, `chore:`, `docs:`.
- PRs: Clear description, rationale, and scope; link issues; include before/after screenshots or short clips for UI changes; note signing/entitlement changes.
- Checks: Build locally in Debug; ensure app launches; verify Accessibility permission flows.

## Security & Configuration Tips
- Signing: Update `PRODUCT_BUNDLE_IDENTIFIER` and set `DEVELOPMENT_TEAM` if distributing.
- Entitlements: `vCursor.entitlements` enables App Sandbox and hardened runtime. Only add capabilities you need.
- macOS privacy: The app uses event taps; grant Accessibility permissions in System Settings > Privacy & Security > Accessibility when prompted.

