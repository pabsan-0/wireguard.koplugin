local conf = arg[1] or "wp.conf.sample"
local SRC = (debug.getinfo(1, "S").source):match("^@(.*)/[^/]+$")
local ROOT = SRC .. "/.."
local Parser = dofile(SRC .. "/parse.lua")
local proxies, err = Parser.parseProxies(conf:gsub("^([^/])", ROOT .. "/%1"))
assert(proxies, err)

local function expect(label, n)
    local p = Parser.parseProxies(SRC .. "/fixtures/" .. label .. ".conf")
    assert(p and #p == n, ("%s: expected %d, got %d"):format(label, n, p and #p or -1))
end

expect("tcp", 1)
expect("triple", 3)      -- tcp + socks5 + http

print(("parse OK: %s (%d entry)"):format(conf, #proxies))
