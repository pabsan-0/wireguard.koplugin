local WidgetContainer = require("ui/widget/container/widgetcontainer")
local InfoMessage = require("ui/widget/infomessage")
local UIManager = require("ui/uimanager")
local socket = require("socket")
local _ = require("gettext")

local Wireproxy = WidgetContainer:extend{
    name = "wireproxy",
}

local PLUGIN_DIR = (debug.getinfo(1, "S").source):match("^@(.*)/[^/]+$") or "."
local BIN_DIR = PLUGIN_DIR .. "/bin"
local CONF = PLUGIN_DIR .. "/conf/wp.conf"
local wgparse = dofile(PLUGIN_DIR .. "/src/parse.lua")

function Wireproxy:init()
    self.ui.menu:registerToMainMenu(self)
end

function Wireproxy:start()
    if not self:isProcessRunning() then
        os.execute("setsid " .. BIN_DIR
            .. "/wireproxy -c " .. CONF
            .. " > " .. PLUGIN_DIR .. "/wireproxy.log 2>&1 &"
        )
    end
end

function Wireproxy:stop()
    os.execute("killall wireproxy 2>&1")
end

function Wireproxy:isProcessRunning()
    local status = os.execute("pidof wireproxy > /dev/null 2>&1")
    return status == 0
end

function Wireproxy:getProxies()
    return wgparse.parseProxies(CONF)
end

function Wireproxy:testConnection()
    if not self:isProcessRunning() then
        return { connected = false, msg = _("Wireproxy is STOPPED.\nStart the proxy first.") }
    end

    local proxies, err = self:getProxies()
    if not proxies then
        return { connected = false, msg = err }
    end

    local entry_lines, all_ok = {}, true
    if #proxies == 0 then
        return { connected = false, msg = _("No TCP/SOCKS5/HTTP BindAddress found in wp.conf.") }
    end
    for _, p in ipairs(proxies) do
        local tcp = assert(socket.tcp())
        tcp:settimeout(3)
        local ok = tcp:connect(p.host, p.port)
        local status_str
        if ok then
            status_str = "OK"
        else
            status_str = "FAIL"
            all_ok = false
        end
        table.insert(entry_lines, string.format("%s %s:%s — %s", p.type, p.host, p.port, status_str))
        tcp:close()
    end

    local msg = table.concat(entry_lines, "\n")
    if all_ok then
        msg = msg .. "\n\nCONNECTED!\nAll tunnels/proxies reachable."
    else
        msg = msg .. "\n\nCONNECTION FAILED!\nAt least one entry could not be reached."
    end
    return { connected = all_ok, msg = msg }
end

function Wireproxy:addToMainMenu(menu_items)
    menu_items.wireproxy = {
        text = _("Wireproxy VPN"),
        sorting_hint = "network",
        sub_item_table = {
            {
                text_func = function()
                    if self:isProcessRunning() then
                        return _("Proxy Status: RUNNING (Tap to Stop)")
                    else
                        return _("Proxy Status: STOPPED (Tap to Start)")
                    end
                end,
                keep_menu_open = true,
                callback = function(menu)
                    if self:isProcessRunning() then
                        self:stop()
                    else
                        self:start()
                    end
                    menu:updateItems()
                end,
            },
            {
                text = _("Test Connection"),
                keep_menu_open = true,
                callback = function(menu)
                    local result = self:testConnection()
                    menu:updateItems()
                    UIManager:show(InfoMessage:new{ text = result.msg })
                end,
            },
        }
    }
end

return Wireproxy
