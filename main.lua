local WidgetContainer = require("ui/widget/container/widgetcontainer")
local InfoMessage = require("ui/widget/infomessage")
local UIManager = require("ui/uimanager")
local NetworkMgr = require("ui/network/manager")
local _ = require("gettext")

local Wireproxy = WidgetContainer:extend{
    name = "wireproxy",
}

function Wireproxy:init()
    self.ui.menu:registerToMainMenu(self)
end

function Wireproxy:isProcessRunning()
    local status = os.execute("pidof wireproxy > /dev/null 2>&1")
    return status == 0
end

function Wireproxy:testConnection()
    if not self:isProcessRunning() then
        return false, "Wireproxy is STOPPED.\nStart the proxy first."
    end

    local curl_cmd = "curl --max-time 3 -s -o /dev/null -w '%{http_code}' -x sock5://127.0.0.1:1055 http://10.8.0.3"
    local handle = io.popen(curl_cmd)
    local http_code = handle:read("*a")
    handle:close()

    if http_code and http_code ~= "" and http_code ~= "000" then
        return true, "CONNECTED!\nTome server reached at 10.8.0.3 (HTTP " .. http_code .. ")."
    else
        return false, "CONNECTION FAILED!\nCould not reach 10.8.0.3.\nCheck Wi-Fi or server status."
    end
end

function Wireproxy:setKOReaderProxy(enabled)
    NetworkMgr:setHTTPProxy(enabled and "socks5h://127.0.0.1:1055" or nil)
end

function Wireproxy:addToMainMenu(menu_items)
    menu_items.wireproxy = {
        text = _("Wireproxy VPN"),
        sorting_hint = "tools",
        sub_item_table = {
            {
                text_func = function()
                    if self:isProcessRunning() then
                        return _("Proxy Status: RUNNING (Tap to Stop)")
                    else
                        return _("Proxy Status: STOPPED (Tap to Start)")
                    end
                end,
                callback = function()
                    if self:isProcessRunning() then
                        os.execute("~/.config/koreader/plugins/wireguard.koplugin/stop.sh")
                        self:setKOReaderProxy(false)
                        UIManager:show(InfoMessage:new{ text = _("Wireproxy stopped.") })
                    else
                        os.execute("~/.config/koreader/plugins/wireguard.koplugin/start.sh")
                        self:setKOReaderProxy(true)
                        UIManager:show(InfoMessage:new{ text = _("Wireproxy started.") })
                    end
                end,
            },
            {
                text = _("Test Connection to server (10.8.0.3)"),
                callback = function()
                    local ok, msg = self:testConnection()
                    UIManager:show(InfoMessage:new{ text = _(msg) })
                end,
            },
        }
    }
end

return Wireproxy
