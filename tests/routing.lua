-- Run with Lua 5.4: lua Spoons/URLDispatcher.spoon/tests/routing.lua
local testDir = assert(arg[0]:match("^(.*[/\\])"), "run with a path to the script")
local path = os.tmpname()
local cleanup <close> = setmetatable({}, { __close = function() os.remove(path) end })
do
   local file <close> = assert(io.open(path, "w"))
   assert(file:write("^https://legacy%.example%.invalid/")) -- no trailing newline
end

local function noop() end
local safari = "com.apple.Safari"
local opened, copied, alerts = {}, {}, {}
local visible, timer, shift
hs = {
   logger = { new = function() return { df = noop, ef = noop } end },
   inspect = tostring,
   fs = { attributes = function(name) if name == path then return { mode = "file" } end end },
   fnutils = { partial = function() return noop end },
   pathwatcher = { new = function() return { start = function(self) return self end } end },
   application = { launchOrFocusByBundleID = noop },
   urlevent = {
      openURLWithBundle = function(url, bundle) opened[#opened + 1] = { url, bundle } end,
   },
   http = { urlParts = function(url)
      local scheme, host = url:match("^([%a]+)://([^/:?#]+)")
      return { scheme = scheme, host = host }
   end },
   chooser = { new = function(callback)
      return {
         choices = function(self, options) self.options = options end,
         complete = callback,
         show = function(self) assert(not visible); visible = self end,
         rows = noop, searchSubText = noop, placeholderText = noop,
      }
   end },
   image = { imageFromName = noop, imageFromAppBundle = noop },
   eventtap = { checkKeyboardModifiers = function() return { shift = shift } end },
   timer = { doAfter = function(_, callback) assert(not timer); timer = callback end },
   pasteboard = { setContents = function(url) copied[#copied + 1] = url end },
   alert = { show = function(message) alerts[#alerts + 1] = message end },
}

local dispatcher = dofile(testDir .. "../init.lua")
dispatcher.set_system_handler = false
dispatcher.url_patterns = { { path, safari } }
dispatcher.browser_chooser = {
   { name = "Safari", bundleId = safari, patternFile = path },
   { name = "Unwritable", bundleId = safari, patternFile = path .. "/not-a-file" },
}
dispatcher:start()

local function dispatch(url)
   hs.urlevent.httpCallback("https", nil, {}, url, -1)
end

local function choose(label, withShift)
   local chooser = assert(visible, "expected an open chooser")
   local choice
   if label then
      for _, option in ipairs(chooser.options) do
         if option.text == label then choice = option; break end
      end
      assert(choice, "missing chooser entry: " .. label)
   end
   visible, shift = nil, withShift
   chooser.complete(choice)
end

local function advanceTimer()
   local callback = assert(timer, "expected a delayed chooser")
   timer = nil
   callback()
end

local first = "https://Team.example.invalid:8443/one"
local second = "https://other.example.invalid/two"
local third = "https://other.example.invalid/three"
dispatch(first)
choose("Safari", true)
dispatch(second) -- while waiting for the pattern chooser
assert(not visible)
advanceTimer()
dispatch(third) -- while the pattern chooser is visible
choose("Host and Subdomains")
assert(#opened == 1 and opened[1][1] == first and opened[1][2] == safari)
choose("Copy to clipboard")
assert(#copied == 1 and copied[1] == second)
choose("Unwritable", true)
advanceTimer()
choose("Full URL")
assert(#alerts == 1 and #opened == 2 and opened[2][1] == third and not visible)

local legacy = "https://legacy.example.invalid/page"
local hostMatch = "https://TEAM.example.invalid/new"
local descendant = "https://deep.team.example.invalid/new"
for _, url in ipairs({ legacy, hostMatch, descendant }) do
   dispatch(url)
   assert(not visible and opened[#opened][1] == url and opened[#opened][2] == safari)
end
for _, url in ipairs({
   "https://other.example.invalid/team.example.invalid",
   "https://other.example.invalid/?target=team.example.invalid",
   "https://not-team.example.invalid/",
   "https://team.example.invalid.other.example.invalid/",
}) do
   dispatch(url)
   choose(nil)
   assert(not visible and #opened == 5)
end
