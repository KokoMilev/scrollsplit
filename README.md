<img src="icon/icon.png" width="64" alt="ScrollSplit icon">

# ScrollSplit

macOS has one "Natural scrolling" switch for both the trackpad and the mouse.
ScrollSplit lets you set them separately. For example, use natural scrolling on
the trackpad and standard scrolling on the mouse wheel.

<img src="docs/demo.gif" width="480" alt="Animation: a stick figure scrolls with the mouse at the desk, unplugs the MacBook, walks to a meeting room, and the trackpad scrolls the wrong way. macOS has one switch for both; with ScrollSplit each device has its own setting and the swipe works.">

It's a tiny menu bar app: one Swift file, no dependencies. ScrollSplit needs
Accessibility access to change scroll events, so it is small enough to read
before you grant that access.

## Install

You need macOS 12 or later.

### Download

1. Download `ScrollSplit.zip` from the
   [latest release](https://github.com/KokoMilev/scrollsplit/releases/latest).
2. Unzip it and move `ScrollSplit.app` to Applications.
3. Open it. The app is not notarized, so macOS blocks it the first time.
   Go to System Settings → Privacy & Security and click **Open Anyway**.

### Build from source

You need the Xcode Command Line Tools (`xcode-select --install`).

```bash
git clone https://github.com/KokoMilev/scrollsplit.git
cd scrollsplit
./build.sh
cp -R ScrollSplit.app /Applications/
open /Applications/ScrollSplit.app
```

## Setup

1. **Grant Accessibility access.** ScrollSplit asks on first launch. Turn it on in
   System Settings → Privacy & Security → Accessibility. The app starts working
   by itself within a couple of seconds.
2. **Pick your directions.** In the ScrollSplit window, choose **Natural** or
   **Standard** for the mouse wheel and for the trackpad. You can leave the
   Natural scrolling switch in System Settings as it is.

   <img src="docs/window.png" width="360" alt="ScrollSplit window: Mouse wheel set to Standard, Trackpad set to Natural">
3. **Optional:** add ScrollSplit to System Settings → General → Login Items.

Open the app again at any time to bring the settings window back. There is also
a menu bar icon (it may be hidden behind the notch on smaller screens).

## How it works

ScrollSplit installs a scroll-wheel event tap. Trackpad scrolls are marked as
"continuous" events and mouse wheel scrolls are not. ScrollSplit reads the
system Natural scrolling setting and flips each kind of scroll only when it
differs from the direction you picked.

## Limitations

- **Magic Mouse** sends continuous events like a trackpad, so it is treated as
  a trackpad. ScrollSplit is meant for regular wheel mice.
- The build is ad-hoc signed. **Every rebuild needs Accessibility access granted
  again**: turn ScrollSplit off and on in the Accessibility list, or reset it with
  `tccutil reset Accessibility local.scrollsplit`.

## License

MIT — see [LICENSE](LICENSE).
