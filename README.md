# iSnap

iSnap is a tiny, local-only macOS screenshot utility built around one fast workflow:

1. Trigger a screenshot from anywhere.
2. Capture an area or the full main display.
3. The image opens immediately in an iSnap preview.
4. Press **Command-C** to copy it and **Escape** to close.

There are no accounts, uploads, or background services.

The preview also includes red arrows, red rectangles, and a translucent highlighter.
Annotations are flattened into the image
when you copy or save it, and can be undone with **Command-Z**.

## Shortcuts

| Action | Global shortcut |
| --- | --- |
| Capture an area | Option-Command-5 |
| Capture the full main display | Option-Command-6 |
| Capture an area after 5 seconds | Shift-Option-Command-5 |
| Capture the full main display after 5 seconds | Shift-Option-Command-6 |

You can also trigger every action from the camera icon in the menu bar.

### Customize shortcuts

Open the camera menu and choose **Settings…** (or press **Command-,**). Click the shortcut beside any action, then press the new combination. iSnap saves custom shortcuts automatically and restores them the next time it launches. Duplicate combinations are rejected, and **Restore Defaults** returns all four actions to the original shortcuts.

## Run it

1. Open `iSnap.xcodeproj` in Xcode 15 or newer.
2. Select the **iSnap** scheme and **My Mac** destination.
3. Press **Command-R**.
4. Allow Screen Recording as described below.

Xcode builds are signed differently from the installed app but share its bundle ID, so
macOS may ask for Screen Recording again when you switch between them.

### Screen Recording permission

macOS requires this permission before iSnap can take screenshots. If it is missing, iSnap
asks at launch and shows a setup window:

1. Choose **Open Settings** and turn on **iSnap** under Screen Recording.
2. Choose **Quit & Reopen**. The permission only takes effect after iSnap restarts.

The same window appears if you try to capture without the permission.

iSnap is a menu-bar utility, so it intentionally does not appear in the Dock.

## How it works

iSnap uses macOS's built-in `/usr/sbin/screencapture` process for the native selection experience, then reads the resulting full-resolution image from the pasteboard. The app keeps only the current preview in memory unless you explicitly save it.

## Current scope

- Native area and full-screen capture
- Five-second delayed captures
- Global keyboard shortcuts
- Persistent, customizable keyboard shortcuts
- Immediate lightweight preview
- Arrow, rectangle, and highlighter annotations
- Undo, redo, and clear annotation actions
- Copy, save, and close actions
- Local-only operation

## Enhanced editor

- Arrow, rectangle, highlight, freehand pen, oval, text labels, and solid black redaction.
- Six colors and three thicknesses. Highlight defaults to yellow; color and size preferences persist.
- Hold Shift while drawing to snap arrow angles or draw squares/circles.
- Undo/redo includes Clear. Escape cancels an unfinished stroke before closing the window.
- Fit, 100%, and zoom controls with scrolling for large screenshots.
- Copy & Close for the fast capture → annotate → paste workflow.
- Source pixel dimensions are preserved in PNG/clipboard exports, including Retina images.
- Existing annotations keep the same exported geometry and thickness after zooming/resizing.
- Canceling a new capture restores the previous editor and its annotations.

| Editor action | Shortcut |
| --- | --- |
| Arrow / Rectangle / Highlight | A / R / H |
| Pen / Oval / Text / Redact | P / O / T / X |
| Copy | Command-C or Return |
| Copy & Close | Shift-Command-C |
| Save PNG | Command-S |
| Undo / Redo | Command-Z / Shift-Command-Z |
| Fit / 100% | Command-0 / Command-1 |
| Zoom in / out | Command-Plus / Command-Minus |
| Close / Cancel unfinished stroke | Escape |
| Close | Command-W |

Text is added through a small input sheet after clicking the image. Color and thickness
apply to new annotations. Redaction is an opaque black fill baked into copied/saved
pixels; the unedited screenshot remains in memory while editing and on the clipboard
until you explicitly Copy the edited result. There is no automatic saving or history on disk.

### Validation

CI builds and installs the app twice, to check that an update keeps its signature, and runs native AppKit regression checks for Retina pixel dimensions,
opaque redaction, export invariance after zoom/resize, drawing tools, undo/redo/Clear,
cancelled strokes, clipboard shortcuts, and minimum/large preview layouts. It also
uploads preview snapshots. Hands-on multi-display capture, permission prompts, and
interactive save/text sheets still need testing on a Mac.

## Install or update the local app

Works on Apple silicon and Intel Macs with macOS 13 or newer; CI installs it on macOS 15
and 26 on both. Each Mac builds and signs its own copy, so run the installer and allow
Screen Recording once on each one.

Full Xcode is not needed, only Apple's Command Line Tools (`xcode-select --install`).
After cloning the repository once, install or update the Applications copy with one
command from the repository root:

```bash
./scripts/install-local.sh
```

The installer checks that tracked work is clean, switches to `main`, pulls with
`--ff-only`, and builds the Release app. Only after a successful build does it quit
running iSnap copies, replace `/Applications/iSnap.app`, and relaunch it. If the build
or signature check fails, the currently installed app is untouched.

To install the current checkout as it is, including uncommitted changes and without
switching branches or pulling, use:

```bash
./scripts/install-local.sh --current
```

### Signing

macOS ties the Screen Recording permission to the app's signature. The first install
creates a self-signed **iSnap Local Signing** certificate in your login keychain and
reuses it for every update, so the permission carries over. macOS may ask for your
password to use the key; choose **Always Allow**. The certificate is only for this Mac
and is not added to the trusted certificates. If you delete it, the next install makes
a new one and you will need to allow Screen Recording again.

When testing a feature branch, use Command-R in Xcode or `--current`. Run the
installer without options once the feature is merged.
