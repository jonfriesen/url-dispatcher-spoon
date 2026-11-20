# URLDispatcher

Route HTTP and HTTPS links to different browsers or Lua functions in [Hammerspoon](https://www.hammerspoon.org/). Unmatched links can use a named browser picker or a default handler (Safari by default).

## Install and configure

Copy `URLDispatcher.spoon` into `~/.hammerspoon/Spoons/` (or the `Spoons/` directory under your Hammerspoon configuration directory). Add this to your Hammerspoon `init.lua` and reload the configuration:

```lua
hs.loadSpoon("URLDispatcher")
local dispatcher = spoon.URLDispatcher
local safari = "com.apple.Safari"

-- Use a writable absolute path outside the Spoon, in an existing directory.
local rulesFile = os.getenv("HOME") .. "/.hammerspoon/URLDispatcher-rules.txt"
local file = assert(io.open(rulesFile, "a"))
assert(file:close())

dispatcher.set_system_handler = false
dispatcher.url_patterns = {
    { "^https://docs%.example%.invalid/", safari },
    { rulesFile, safari },
}
dispatcher.browser_chooser = {
    { name = "Safari", bundleId = safari, patternFile = rulesFile },
}
dispatcher:start()
```

The example leaves your system browser unchanged. Set `set_system_handler = true` (also the Spoon default if omitted) to ask macOS to make Hammerspoon the default handler for both HTTP and HTTPS. Either way, `start()` replaces any existing `hs.urlevent.httpCallback`, and URLDispatcher can only route links delivered to Hammerspoon. To try the picker without changing browsers, run this in the Hammerspoon Console (the `.invalid` address is deliberately not a live site):

```lua
hs.urlevent.httpCallback("https", "demo.example.invalid", {}, "https://demo.example.invalid/", -1)
```

## Rules and the browser picker

Rules are tried in order. A rule can use a Lua pattern or a list of Lua patterns, or point to a file with one rule per line. Existing untagged file rules remain Lua patterns, not regular expressions. Blank lines and lines starting with `#` are ignored. Use the same file path in `url_patterns` and a browser's `patternFile` so rules saved for that browser are used for future links.

For an unmatched link, select a browser to open it once, choose **Copy to clipboard**, or dismiss the picker without opening it. Hold **Shift** while selecting a browser with a `patternFile` to open the rule picker:

| Choice | What it saves |
| --- | --- |
| **Exact Host** (`@host`) | The parsed HTTP(S) hostname, ignoring case and port, not its subdomains. |
| **Host and Subdomains** (`@domain`) | That hostname and its dot-separated descendants, not a guessed parent domain. |
| **Full URL** (`@url`) | The exact URL, including its path, query, and fragment if present. |

Selecting a scope appends a tagged rule and opens the link. If saving fails, an alert appears and the link still opens. Dismissing the rule picker neither saves nor opens the link. Unmatched links arriving while a picker is active are handled one at a time.

**Privacy:** Full URL rules store the entire URL locally in plain text. Avoid saving links that contain secrets such as sign-in tokens.

## Development

Run the routing test with Lua 5.4: `lua tests/routing.lua`.

Build the install ZIP from the repository root:

```sh
git archive --format=zip --prefix=URLDispatcher.spoon/ \
  -o ../URLDispatcher.spoon.zip HEAD init.lua README.md LICENSE LICENSE-MIT
```

## License

Based on Diego Zamboni and contributors' URLDispatcher from [Hammerspoon Spoons](https://github.com/Hammerspoon/Spoons/tree/master/Source/URLDispatcher.spoon), licensed under [MIT](LICENSE-MIT). Jon Friesen's 2025–2026 modifications, including the browser and saved-rule choosers, are licensed under [Apache-2.0](LICENSE).
