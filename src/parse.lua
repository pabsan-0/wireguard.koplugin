local M = {}

function M.parseProxies(conf_path)
    local f = io.open(conf_path, "r")
    if not f then return nil, "Could not read " .. conf_path end

    local proxies, section = {}, nil
    for line in f:lines() do
        line = line:match("^%s*(.-)%s*$")
        if line ~= "" and not line:match("^[#;]") then
            local sec = line:match("^%[([^]]+)%]$")
            if sec then
                section = sec
            else
                local k, v = line:match("^(%S+)%s*=%s*(.*)$")
                if k == "BindAddress" and section
                    and (section == "TCPClientTunnel" or section == "Socks5" or section == "http") then
                    local host, port = v:match("^%s*(.-):(%d+)%s*$")
                    if host and port then
                        table.insert(proxies, { type = section, host = host, port = port })
                    end
                end
            end
        end
    end
    f:close()
    return proxies
end

return M
