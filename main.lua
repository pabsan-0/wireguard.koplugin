local WidgetContainer = require("ui/widget/container/widgetcontainer")
local InfoMessage = require("ui/widget/infomessage")
local UIManager = require("ui/uimanager")
local socket = require("socket")
local _ = require("gettext")
local lfs = require("libs/libkoreader-lfs")
local Dispatcher= require("dispatcher")
local Notification = require("ui/widget/notification")

local Wireproxy = WidgetContainer:extend{
    name = "wireproxy",
}

local PLUGIN_DIR = (debug.getinfo(1, "S").source):match("^@(.*)/[^/]+$") or "."
local BIN_DIR = PLUGIN_DIR .. "/bin"
local CONF = PLUGIN_DIR .. "/conf/wp.conf"
local wgparse = dofile(PLUGIN_DIR .. "/src/parse.lua")

Wireproxy.MENU_ORDER = {
    "wireproxy_toggle",
    "test_connection",
    "view_config",
}

function Wireproxy:_extendMenuOrder()
    local order_files = {
        "ui/elements/filemanager_menu_order",
        "ui/elements/reader_menu_order",
    }
    for _, path in ipairs(order_files) do
        local ok, order = pcall(require, path)
        if ok and type(order) == "table"
           and type(order["KOMenu:menu_buttons"]) == "table" then
            local present = false
            for _i, id in ipairs(order["KOMenu:menu_buttons"]) do
                if id == "wireproxy_tab" then present = true break end
            end
            if not present then
                local buttons = order["KOMenu:menu_buttons"]
                local pos = #buttons + 1
                local main_idx = nil
                for i, id in ipairs(buttons) do
                    if id == "main" then main_idx = i break end
                end
                if main_idx then pos = main_idx end
                table.insert(buttons, pos, "wireproxy_tab")
                order.wireproxy_tab = Wireproxy.MENU_ORDER
            end
        end
    end
end

function Wireproxy:_registerAction()
    Dispatcher:registerAction("wireproxy_toggle", {category="none", event="WireguardToggle", title=_("Toggle Wireproxy"), general=true,})
end

local _icon_installed = false

function Wireproxy:_installIcon()
    if _icon_installed then return end
    _icon_installed = true
    local ok_data, DataStorage = pcall(require, "datastorage")
    if not ok_data then return end
    local dir = DataStorage:getDataDir() .. "/icons"
    if lfs.attributes(dir, "mode") == nil then pcall(lfs.mkdir, dir, 493) end
    local src = PLUGIN_DIR .. "/icons/wireguard.svg"
    local dst = dir .. "/wireguard.svg"
    if lfs.attributes(dst, "mode") == nil and lfs.attributes(src, "mode") ~= nil then
        local fi = io.open(src, "rb"); if not fi then return end
        local data = fi:read("*a"); fi:close()
        local fo = io.open(dst, "wb"); if not fo then return end
        fo:write(data); fo:close()
    end
end

function Wireproxy:init()
    self:_installIcon()
    self:_extendMenuOrder()
    self:_registerAction()
    self.ui.menu:registerToMainMenu(self)
end

function Wireproxy:toggle(showNotification)

    if self:isProcessRunning() then
        self:stop()
    else
        self:start()
        socket.sleep(0.1)
    end

    if showNotification then
        Notification:notify(_("Wireproxy: " .. (self:isProcessRunning() and "Enabled" or "Disabled")))
    end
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
    menu_items.wireproxy_tab = { icon = "wireguard", text = _("Wireproxy VPN") }
    self:buildMenuItems(menu_items)
end

function Wireproxy:buildMenuItems(menu_items)
    menu_items.wireproxy_toggle = {
        text_func = function()
            if self:isProcessRunning() then
                return _("Toggle VPN client: running")
            else
                return _("Toggle VPN client: stopped")
            end
        end,
        keep_menu_open = true,
        callback = function(menu)
            self:toggle(false)
            menu:updateItems()
        end,
    }
    menu_items.test_connection = {
        text_func = function()
            local result = self:testConnection()
            if result.connected then
                return _("Test connection: connected")
            else
                return _("Test connection: failed")
            end
        end,
        keep_menu_open = true,
        callback = function(menu)
            local result = self:testConnection()
            menu:updateItems()
            UIManager:show(InfoMessage:new{ text = result.msg })
        end,
    }
    menu_items.view_config = {
        text = _("View configuration file"),
        keep_menu_open = false,
        callback = function()
            local file = io.open(CONF, "r")
            if not file then
                local InfoMessage = require("ui/widget/infomessage")
                UIManager:show(InfoMessage:new{ text = _("Could not read wp.conf") })
                return
            end

            local content = file:read("*a")
            file:close()

            local TextViewer = require("ui/widget/textviewer")
            UIManager:show(TextViewer:new{
                title = "wp.conf",
                text = content,
            })
        end,
    }
end

function Wireproxy:onWireguardToggle()
    self:toggle(true)
end


return Wireproxy
