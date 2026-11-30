<img src="icon/icon.png" width="128" alt="ScrollSplit icon">

# ScrollSplit

macOS has one "Natural scrolling" switch for both the trackpad and the mouse.
ScrollSplit lets you set them separately — for example, natural scrolling on
the trackpad and normal scrolling on the mouse wheel.

It's a tiny menu bar app (~150 lines of Swift, no dependencies).

## Install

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
2. **Pick your directions.** In the ScrollSplit window, tick
   **Reverse mouse wheel** and/or **Reverse trackpad**. "Reverse" means the
   opposite of the system Natural scrolling setting.
3. **Optional:** add ScrollSplit to System Settings → General → Login Items.

Open the app again at any time to bring the settings window back. There is also
a menu bar icon (it may be hidden behind the notch on smaller screens).

## How it works

ScrollSplit installs a scroll-wheel event tap. Trackpad scrolls are marked as
"continuous" events and mouse wheel scrolls are not, so each kind can be flipped
on its own.

## Limitations

- **Magic Mouse** sends continuous events like a trackpad, so it is treated as
  a trackpad. ScrollSplit is meant for regular wheel mice.
- The build is ad-hoc signed. **Every rebuild needs Accessibility access granted
  again**: turn ScrollSplit off and on in the Accessibility list, or reset it with
  `tccutil reset Accessibility local.scrollsplit`.

## License

MIT — see [LICENSE](LICENSE).
