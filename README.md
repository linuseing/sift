<div align="center">

<h1><img src="docs/images/icon.png" width="48" align="absmiddle" alt=""> Sift</h1>

**A fast, minimal, keyboard-first launcher for macOS.**

[![Release](https://img.shields.io/github/v/release/vincenzoauricchio/sift)](https://github.com/vincenzoauricchio/sift/releases/latest)
[![macOS 14+](https://img.shields.io/badge/macOS-14%2B-blue)](#install)
[![License: MIT](https://img.shields.io/github/license/vincenzoauricchio/sift)](LICENSE)

[Install](#install) · [Usage](#usage) · [FAQ](#faq) · [How it works](#how-it-works) · [Roadmap](#roadmap)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/search-dark.png">
  <img src="docs/images/search-light.png" width="700" alt="Sift showing apps, files, and folders that match “cal”">
</picture>

</div>

## Highlights

- **Finds apps, files, and folders** as you type, and forgives typos.
- **Works with paths.** Browse a folder by typing `~/`, copy the path of a result, or show it in Finder.
- **Knows your Git repositories.** See which repository and worktree a file belongs to, and search by their names.
- **Opens System Settings** on the right page, in any language your Mac uses.
- **Keeps results tidy** in groups: apps first, then settings, folders, and files.
- **Calculates** right in the search bar and copies the result.
- **Searches the web** with the search engine of your choice if nothing on your Mac fits.
- **Answers questions.** Type one, press <kbd>⇥</kbd>, and Claude answers right there, through Claude Code or your own API key.
- **Remembers what you copy**, if you want it to: text and images, ready to search and paste.
- **Starts with your favorites** and what you opened last, so often you don't type at all.
- **Runs your own plugins**, if you allow it: small programs in any language that show lists, forms, and text, or what is going on right above your favorites.
- **Learns what you use.** What you open often and recently ranks higher, and what you keep picking for a search moves to the top of it.
- **Stays private.** No Sift account, no tracking. Sift itself goes online only when you ask Claude something, add a plugin from Git, or check for updates.
- **Feels at home on your Mac.** Native Swift interface, small Rust core, no Electron.

Sift is in early development.

## Install

Requires macOS 14 or later on Apple silicon. Run this in Terminal:

```sh
curl -fsSL https://raw.githubusercontent.com/vincenzoauricchio/sift/main/scripts/install.sh | bash
```

This puts the [latest release](https://github.com/vincenzoauricchio/sift/releases/latest) in `/Applications` and opens it. To update later, choose **Check for Updates** in Sift's settings, or run the command again.

<details>
<summary>Download it yourself</summary>

<br>

Get the zip from [Releases](https://github.com/vincenzoauricchio/sift/releases/latest), unzip it, and move Sift to `/Applications`. macOS blocks it the first time, because the app isn't notarized. To allow it, go to System Settings → Privacy & Security and choose **Open Anyway**.

</details>

<details>
<summary>Build from source</summary>

<br>

You need Rust 1.87+ and the Xcode Command Line Tools.

```sh
git clone https://github.com/vincenzoauricchio/sift.git
cd sift
./scripts/build.sh --install
```

This builds Sift, copies it to `/Applications`, and opens it. Without `--install` it only builds `build/Sift.app`.

macOS forgets the permissions you gave Sift with every new build. To keep them, sign with your own certificate: put `SIGN_IDENTITY="<name>"` in front of the command. `security find-identity -v -p codesigning` lists yours.

</details>

## Usage

Press <kbd>⌥</kbd> <kbd>Space</kbd>, type, and hit <kbd>↩</kbd>.

| Type | Get |
|---|---|
| `safa` or `sfaari` | Safari |
| `bluetooth` | That page of System Settings |
| `readme` | Files and folders with that in their name |
| `json package` or `pkgjsn` | `package.json` |
| `sift readme` | `README.md` in the Git repository or worktree called `sift` |
| `~/Developer/` or `/tmp/` | What is in that folder |
| `120 / 4` | 30 |
| `sqrt(9) + 2^3` | 11 |

| Press | To |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> | Move through the results |
| <kbd>↩</kbd> | Open the result, or copy a calculation |
| <kbd>⌘</kbd> <kbd>↩</kbd> | Show the app, file, or folder in Finder |
| <kbd>⌘</kbd> <kbd>Y</kbd> | Preview the file, folder, or app with Quick Look; <kbd>↑</kbd> <kbd>↓</kbd> go to the next one |
| <kbd>⌥</kbd> <kbd>⌘</kbd> <kbd>C</kbd> | Copy the path of the app, file, or folder |
| <kbd>⌘</kbd> <kbd>K</kbd> | Show everything you can do with the result |
| <kbd>⇧</kbd> <kbd>⌘</kbd> <kbd>F</kbd> | Make the result a favorite, or no longer one |
| <kbd>⇥</kbd> | Complete a path you're typing, or ask Claude anything else |
| <kbd>esc</kbd> | Close Sift |
| <kbd>⌘</kbd> <kbd>,</kbd> | Open the settings |

### Favorites and recent items

Before you type, Sift shows your favorites and the last three things you opened with it. You can turn that off in the settings.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/start-dark.png">
  <img src="docs/images/start-light.png" width="700" alt="Sift showing two favorites and three recent apps before anything is typed">
</picture>

### Web search

If nothing fits what you type, the first result searches for it on the web, and <kbd>↩</kbd> opens that in your browser. Otherwise the web search is further down, but always among the first five results.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/web-search-dark.png">
  <img src="docs/images/web-search-light.png" width="700" alt="Sift offering to search Google for “weather berlin”">
</picture>

Sift uses Google until you choose another search engine in the settings. For one that isn't listed, choose **Other** and enter its address with `%s` in place of the text, such as `https://en.wikipedia.org/w/index.php?search=%s`. You can also turn the web search off.

### Quick AI

Type a question and press <kbd>⇥</kbd>. The answer appears as Claude writes it.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/quick-ai-dark.png">
  <img src="docs/images/quick-ai-light.png" width="640" alt="Sift showing Claude's answers to a question and a follow-up">
</picture>

| Press | To |
|---|---|
| <kbd>↩</kbd> | Ask what you typed next, or copy the answer and close Sift |
| <kbd>↑</kbd> <kbd>↓</kbd> | Scroll |
| <kbd>esc</kbd> | Go back to searching |

Answers come through one of these, which you choose in the settings:

- **Claude Code**, with the account you're signed in to there. This is the default and needs the [`claude` command](https://code.claude.com/docs/en/setup).
- **Your own [Anthropic API key](https://platform.claude.com/settings/keys)**, which Sift keeps in your keychain.

You can also choose the model, or turn Quick AI off.

### Git repositories

Files and folders in a Git repository show its name, the worktree if they are in one, and where they are inside it. If two have the same name, such as two clones, you see the full path instead. Sift reads this from the `.git` folder and never runs Git.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/git-dark.png">
  <img src="docs/images/git-light.png" width="700" alt="Files with the same name, each with the repository and worktree it belongs to">
</picture>

Add the name of a repository or worktree to your search to find files there. This needs Sift's own file index, not Spotlight. If several checkouts have the same file, the one in the main checkout comes first.

### Clipboard history

Turn on **Keep clipboard history** in the settings, then press <kbd>⌥</kbd> <kbd>V</kbd> or search for `clipboard history` to see what you copied.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/clipboard-dark.png">
  <img src="docs/images/clipboard-light.png" width="700" alt="The clipboard history with a list of entries and a preview of the selected one">
</picture>

| Press | To |
|---|---|
| <kbd>↩</kbd> | Paste into the app you're using, or copy if Sift may not paste |
| <kbd>⌘</kbd> <kbd>↩</kbd> | Copy without pasting |
| <kbd>⌃</kbd> <kbd>X</kbd> | Remove the entry |

If macOS asks whether Sift may read the clipboard, allow it permanently in System Settings → Privacy & Security. Until then Sift can't record what you copy.

To paste, Sift needs Accessibility access, which you can allow at the bottom of the clipboard history or in the settings. If pasting stops working after an update, remove Sift from the list in System Settings → Privacy & Security → Accessibility, then allow it again. macOS may treat the update as a different app, because Sift isn't signed with an Apple developer certificate.

### Plugins

A plugin is a folder in `~/.config/sift/plugins` with a `plugin.json` and a program in any language. Turn on **Allow plugins** in the settings, then search for its commands by their name or the plugin's. [How to write one](docs/plugins.md).

To add one from a Git repository, paste its address under **Add from Git** in the settings. Sift shows what the plugin would run and adds it only if you agree. **Check for Updates** in the same place looks for new versions. You see every changed line first, and Sift updates to exactly what you saw. This needs Git, which comes with the Xcode Command Line Tools.

Some plugins also have widgets, such as the song that is playing. They stand above your favorites when you open Sift. You turn on each one in the settings, and it runs only while you can see it.

Plugins are programs like any other: they can read your files and go online. Only add those you trust. They don't get the access you gave Sift itself, such as Full Disk Access.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/plugin-dark.png">
  <img src="docs/images/plugin-light.png" width="640" alt="An example plugin that lists code reviews with their state">
</picture>

### Settings

In the settings you can change the shortcuts, launch Sift at login, choose what the search shows, set up the clipboard history, and clear what Sift remembers. They're also in the menu bar, under the magnifying glass. You can hide that icon in the settings; then quit Sift there too.

## FAQ

### Can I use ⌘Space instead?

Yes. First turn off Spotlight's shortcut in System Settings → Keyboard → Keyboard Shortcuts → Spotlight. Then click the shortcut in Sift's settings and press <kbd>⌘</kbd> <kbd>Space</kbd>. Any other combination with ⌘, ⌥, or ⌃ works too.

### Why doesn't Sift find a file?

Sift searches the names of files in your home folder, not their contents. It keeps its own list of names and follows changes as they happen. Reading your files for the first time can take a minute. Until then Spotlight fills in, which is slower, and it always covers folders macOS doesn't let Sift read. To use only Spotlight, set **File index** to **Spotlight** in the settings.

Sift leaves out hidden files, `~/Library`, `node_modules`, and, inside software projects, folders such as `vendor` and `build`. The words you type can be in any order. Typos and left-out letters work from four letters on, but only if nothing matches exactly.

### What does Sift store?

What you open, how often, what you typed to find it, and your favorites, in `~/Library/Application Support/Sift/usage.db`. It never leaves your Mac. You can clear the history in the settings, which keeps your favorites. Remove those with <kbd>⇧</kbd> <kbd>⌘</kbd> <kbd>F</kbd>.

If you turn on the clipboard history, Sift also stores the text and images you copy, in `clipboard.db` in the same folder. The file isn't encrypted. Sift deletes entries after 30 days, even if you turn the history off again, keeps at most 200 images, and leaves out what password managers mark as secret. Time Machine doesn't back the file up.

Sift also ignores everything you copy in the apps under **Ignored apps** in the settings. Common password managers are there from the start. Add others you copy secrets in, such as your terminal. Secrets you copy anywhere else, such as in a browser, are stored like any other text.

Sift also keeps the names of your files and folders, but not their contents, in `files.index` in the same folder, so that searching is fast right after it starts. Only your user account can read the file, and Time Machine doesn't back it up. Sift deletes it when you turn off file search or set **File index** to **Spotlight**.

Plugins can keep data in `plugins` in the same folder. What they store there is up to them.

### What does Quick AI send?

Your question, the earlier ones in the same conversation with their answers, and today's date, to Anthropic, when you press <kbd>⇥</kbd> or <kbd>↩</kbd>. Nothing is sent as you type, but Sift may already start Claude Code in the background once you've typed two words, so that the answer comes sooner. That can contact Anthropic, without your question. Claude can't see or change your files, and Claude Code doesn't get the access you gave Sift, such as Full Disk Access. Sift forgets a conversation when you close it, or three minutes after you click away.

If you added an API key, it stays in your keychain until you remove it in the settings, so do that before you uninstall Sift. After an update, macOS may ask whether Sift may still use it.

### How do I uninstall it?

Turn off **Launch at login** in the settings, quit Sift from the menu bar or its settings, and move it to the Trash. To remove your history too, delete `~/Library/Application Support/Sift`.

## How it works

| Folder | Language | What it does |
|---|---|---|
| [`macos/`](macos) | Swift | The interface and every macOS API: shortcut, app discovery, Spotlight, launching |
| [`crates/sift-core`](crates/sift-core) | Rust | Matching, ranking, the file index, usage and clipboard history, and the calculator, without any macOS APIs |
| [`crates/sift-bridge`](crates/sift-bridge) | Rust | Connects the two through [UniFFI](https://github.com/mozilla/uniffi-rs) |

Results come in groups: apps, settings, folders, then files. Apps move below the others only if their name is a rough match and something else fits better, or if you type the full name of a settings page.

Within a group, exact matches rank first, then prefixes, word prefixes, fuzzy matches, and typos. Usage adds a boost that halves every two weeks without use. Once you pick the same result twice for a search, it leads for that search until your habit changes.

The web search leads unless something is likely to be meant: a calculation, a command, a settings page, a habit, an app with a matching name, short form, or small typo, or a file whose name starts with the text or contains all of several words.

App search should stay under 10 ms, and the first results should appear within 50 ms. Files are searched in the background, so typing never waits for them.

## Development

```sh
cargo test          # Test the core
./scripts/build.sh  # Build build/Sift.app

# Print results and timings without the interface. Only --dev builds can.
./scripts/build.sh --dev
build/Sift.app/Contents/MacOS/Sift --query "safari"
build/Sift.app/Contents/MacOS/Sift --ask "What is the capital of Australia?"
```

Found a bug or missing something? [Open an issue](https://github.com/vincenzoauricchio/sift/issues).

## Roadmap

- [x] App search, calculator, and keyboard navigation
- [x] Ranking by how often and how recently you use something
- [x] File search through Spotlight
- [x] Launch at login
- [x] Settings window and updates
- [x] Detecting newly installed and removed apps
- [x] Pages of System Settings
- [x] Sift's own file index
- [x] Show in Finder
- [x] Copy path
- [x] Quick Look
- [x] Typed paths like `~/Developer`
- [x] Clipboard history
- [x] Favorites and recent items
- [x] Fuzzy file search
- [x] Quick answers from Claude
- [x] Web search
- [x] Git repositories and worktrees of files
- [x] Plugins
- [x] Plugins from Git repositories
- [x] Widgets from plugins
- [ ] Notarized download

Not planned: snippets, sync, or other platforms.

## License

[MIT](LICENSE)
