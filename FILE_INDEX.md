# vCursor Project File Index

Generated on: 2025-09-26

## Project Overview
**vCursor** - A lightweight macOS menu bar application that provides persistent cursor highlighting with customizable appearance, click animations, spotlight mode, and keystroke display.

## Directory Structure

```
vCrusor/
├── Icon.png                           # Project icon
├── README.md                          # Project documentation
├── vCursor_kit.md                     # Additional kit documentation  
├── .DS_Store                          # macOS system file
├── .claude/                           # Claude AI configuration
│   └── settings.local.json            # Local Claude settings
├── vCursor/                           # Main source directory
│   ├── .DS_Store                      # macOS system file
│   ├── vCursor/                       # Core application source
│   │   ├── vCursorApp.swift           # Main app entry point
│   │   ├── AppCoordinator.swift       # Application coordinator
│   │   ├── AppCoordinator+Extras.swift # Extensions for coordinator
│   │   ├── SettingsView.swift         # Settings UI view
│   │   ├── MenuView.swift             # Menu bar view
│   │   ├── PreferencesStore.swift     # User preferences storage
│   │   ├── EventTapController.swift   # Mouse/keyboard event handling
│   │   ├── OverlayController.swift    # Cursor highlight overlay
│   │   ├── SpotlightController.swift  # Spotlight mode controller
│   │   ├── KeystrokeHUDController.swift # Keystroke display controller
│   │   ├── Hotkey.swift               # Global hotkey handling
│   │   ├── vCursor.entitlements       # App entitlements/permissions
│   │   └── Assets.xcassets/           # App assets and icons
│   │       ├── Contents.json          # Asset catalog metadata
│   │       └── AppIcon.appiconset/    # App icon set
│   │           └── Contents.json      # Icon metadata
│   └── build/                         # Xcode build artifacts
│       ├── info.plist                 # Build info
│       ├── SDKStatCaches.noindex/     # SDK cache files
│       ├── ModuleCache.noindex/       # Compiled module cache
│       └── Logs/                      # Build logs
│           ├── Build/
│           ├── Test/
│           ├── Launch/
│           ├── Package/
│           └── Localization/
└── vCursor.app/                       # Built application bundle
    └── Contents/
        └── Info.plist                 # App bundle info
```

## Core Swift Files

### Application Structure
- **vCursorApp.swift** - Main app entry point and SwiftUI App protocol implementation
- **AppCoordinator.swift** - Central coordinator managing app state and controllers
- **AppCoordinator+Extras.swift** - Extensions and additional functionality for the coordinator

### User Interface
- **SettingsView.swift** - SwiftUI settings panel with customization options
- **MenuView.swift** - Menu bar interface and controls

### Core Controllers
- **EventTapController.swift** - Handles mouse and keyboard events using CGEventTap
- **OverlayController.swift** - Manages cursor highlight overlay windows
- **SpotlightController.swift** - Implements screen dimming with cursor spotlight
- **KeystrokeHUDController.swift** - Displays pressed keys near cursor

### Supporting Components
- **PreferencesStore.swift** - User settings persistence and management
- **Hotkey.swift** - Global hotkey registration and handling

### Configuration Files
- **vCursor.entitlements** - App sandbox and permission entitlements

## Key Features Implemented

### Core Features
- Persistent cursor highlighting (circle, square, triangle shapes)
- Customizable size (24-240px), color, and opacity
- Click animations with scaling and opacity effects
- Global hotkey toggle (default ⌘1)
- Low CPU usage (0% idle, <3% active)

### Advanced Features
- Spotlight mode with screen dimming
- Keystroke HUD with fade animations
- Multi-display support
- Full-screen app compatibility

## Technical Stack
- **Language**: Swift 5.9+
- **Frameworks**: SwiftUI, AppKit
- **APIs**: CGEventTap, Carbon (hotkeys)
- **Target**: macOS 13.0 (Ventura)+

## Build Requirements
- Xcode with Swift 5.9+ support
- macOS 13.0 deployment target
- Accessibility permissions required for full functionality

## File Types Summary
- Swift source files: 10
- Configuration files: 2 (entitlements, asset catalog)
- Documentation: 2 (README.md, vCursor_kit.md)
- Build artifacts: Multiple in build/ directory
- Assets: Icon sets and images

---
*Index generated automatically - last updated: 2025-09-26T22:37:00Z*