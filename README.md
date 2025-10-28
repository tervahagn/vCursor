# vCursor

A lightweight macOS menu bar application that provides persistent cursor highlighting with customizable appearance, click animations, spotlight mode, and keystroke display. Perfect for presentations, screen recordings, and improving cursor visibility.

## Features

### Core Features
- **Persistent Cursor Highlight**: Customizable shapes (circle, square, triangle) that follow your cursor
- **Customizable Appearance**: Adjustable size (24-240px), color, and opacity (0.05-1.0)
- **Click Animation**: Optional scaling and opacity pulse on mouse clicks
- **Global Hotkey**: Toggle highlight on/off with a customizable hotkey (default: ⌘1)
- **Low System Impact**: Event-driven updates only, 0% CPU at idle

### Advanced Features
- **Spotlight Mode**: Dim entire screen(s) with a clear "hole" around your cursor
- **Keystroke HUD**: Display pressed keys and modifier keys near the cursor with fade animation
- **Multi-Display Support**: Works across all connected displays
- **Full-Screen Compatible**: Visible in full-screen apps and across all Spaces

## Requirements

- macOS 13.0 (Ventura) or newer
- Accessibility permissions (required for cursor tracking and global hotkeys)

## Installation

1. Open the project in Xcode
2. Set the deployment target to macOS 13.0 or higher
3. Build and run the project
4. The app will appear in your menu bar with a cursor arrow icon

## First-Run Setup

1. **Grant Accessibility Permission**: On first launch, vCursor will prompt you to enable Accessibility permissions
   - Go to **System Settings** → **Privacy & Security** → **Accessibility**
   - Click the **+** button and add vCursor
   - Ensure the toggle is enabled

2. **Configure Settings**: Click the vCursor icon in your menu bar to access settings

## Usage

### Menu Bar Controls
- **Enable Highlight**: Toggle cursor highlighting on/off
- **Shape**: Choose between Circle, Square, or Triangle
- **Size**: Adjust highlight size (24-240 pixels)
- **Opacity**: Control transparency (5%-100%)
- **Color**: Pick any color using the color picker
- **Click Animation**: Toggle scaling animation on clicks

### Advanced Features
- **Spotlight Mode**: Dims all displays with a clear area around cursor
  - **Dim**: Control how dark the dimmed areas appear (20%-90%)
- **Keystroke HUD**: Shows keypresses near cursor with fade animation
- **Toggle Hotkey**: Configure global hotkey to instantly toggle highlighting

### Default Settings
- Shape: Circle
- Size: 80px
- Color: Yellow (RGB: 1.0, 0.9, 0.2)
- Opacity: 60%
- Click Animation: Enabled
- Global Hotkey: ⌘1

## Troubleshooting

### Cursor Highlight Not Visible
- Ensure vCursor is enabled in **System Settings** → **Privacy & Security** → **Accessibility**
- Check that "Enable Highlight" is toggled on in the menu
- Verify opacity is set high enough to be visible

### Global Hotkey Not Working
- Confirm Accessibility permissions are granted
- Try setting a different hotkey combination
- Restart the app if hotkey changes don't take effect

### Overlays Not Captured in Screen Recording
- vCursor overlays use `.screenSaver` window level for maximum compatibility
- If overlays don't appear in recordings, try different recording software
- QuickTime Screen Recording and OBS Studio are fully supported

### Performance Issues
- vCursor is designed for minimal CPU usage (0% at idle, <3% during active use)
- If experiencing issues, try disabling Spotlight Mode or Keystroke HUD
- Restart the app to reset all controllers

## Privacy

- **No Data Collection**: vCursor does not collect, store, or transmit any user data
- **Local Processing**: All cursor tracking and keystroke display happens locally
- **No Keystroke Storage**: Keystrokes are only displayed visually and never saved

## Technical Details

- **Framework**: Built with Swift 5.9+, AppKit, and SwiftUI
- **Window Management**: Uses borderless, transparent, click-through windows
- **Event Monitoring**: CGEventTap with listen-only mode for minimal system impact
- **Global Hotkeys**: Carbon API for system-wide hotkey registration
- **Multi-Display**: Automatic detection and support for all connected displays

## Building from Source

1. Clone the repository
2. Open `vCursor.xcodeproj` in Xcode
3. Set deployment target to macOS 13.0 or newer
4. Build and run (⌘R)
5. No additional dependencies or frameworks required

## License

This project is provided as-is for personal and commercial use. Modify and distribute freely.

---

**Made for macOS Ventura and later • Built with Swift & SwiftUI**
