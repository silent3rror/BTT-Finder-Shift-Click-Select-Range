# Better Touch Tool Finder Shift-Click to Select Range

Shift-click range selection for **Finder's Icon view** on macOS.

In List and Column view, Shift-click selects everything between two files. In Icon view it doesn't:
it only adds the one file you clicked. This project adds real range selection to Icon view:
click a file, Shift-click another, and everything in between is selected.

It follows the order Finder shows on screen, so it works with any **Sort By** setting and with
**Use Groups** (for example Today / Last 7 Days / Earlier sections), including ranges that span groups.

## Install

```bash
git clone https://github.com/silent3rror/BTT-Finder-Shift-Click-Select-Range.git
cd BTT-Finder-Shift-Click-Select-Range
./install.sh
```

The installer sets up everything it needs, and skips what you already have:

| Prerequisite | Why | How it's installed |
|---|---|---|
| Xcode Command Line Tools | `swiftc`, to build the helper | `xcode-select --install` (then run `./install.sh` again) |
| [Homebrew](https://brew.sh) | to install BetterTouchTool | official Homebrew installer |
| [BetterTouchTool](https://folivora.ai) | catches the Shift-click in Finder | `brew install --cask bettertouchtool` |

There are no Python packages, so there's no `requirements.txt`.

BetterTouchTool is paid software with a free trial.

### One manual step

macOS doesn't let a script grant this, so do it once:

**System Settings → Privacy & Security → Accessibility → turn on BetterTouchTool.**

The first time a Shift-click is passed through in List or Column view, macOS may ask whether
BetterTouchTool may control BetterTouchTool. Click **Allow**.

## How it works

- A BetterTouchTool trigger, in its own preset (**Finder Range Select**) and only active in Finder,
  catches **Shift + Left Click**.
- It runs a small compiled helper, `~/Library/Scripts/finder-range-select`
  (source: [`src/finder-range-select.swift`](src/finder-range-select.swift)).
- The helper reads the front Finder window through the Accessibility API: the icons in on-screen
  order, which are selected, and which one is under the pointer. It then selects every icon from the
  first to the last of those.
- If the window isn't in Icon view, or you clicked empty space, the helper steps aside and
  BetterTouchTool sends Finder a normal Shift-click instead, so List and Column view work as usual.

## Limitations

- While the trigger is on, Shift-dragging a selection box in Icon view doesn't work, because
  BetterTouchTool takes over the Shift-click.
- The range runs from the first selected icon to the last, so with a scattered selection everything
  between its outermost icons is selected.

## Uninstall

```bash
./uninstall.sh
```

This removes the helper and the BetterTouchTool trigger. Homebrew, BetterTouchTool and the Xcode
tools stay installed. You can delete the empty **Finder Range Select** preset in BetterTouchTool.

## License

MIT
