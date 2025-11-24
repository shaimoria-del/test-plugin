local cjson = require "cjson.safe"
local http = require "resty.http"

local LudeoSessionsHandler = {
    VERSION = "0.9.9",
    PRIORITY = 1000
}

-- Utility function to split a string by a given delimiter
local function split(str, delim)
    local result = {}
    for match in (str..delim):gmatch("(.-)"..delim) do
        table.insert(result, match)
    end

    return result
end

-- Function to extract cookies into a key-value table
local function parse_cookies(cookie_str)
    local cookies_table = {}
    if cookie_str then
        local cookies = split(cookie_str, "; ")
            for _, cookie in ipairs(cookies) do
                local key, value = cookie:match("([^=]+)=([^=]*)")

                if key and value then
                    cookies_table[key] = value
                end
            end
    end
    return cookies_table
end

local function get_cookie_string(name, value, age)
    local cookie_attributes = "Path=/; Secure; SameSite=None; Domain=.ludeo.com; Max-Age=" .. (age * 60 * 60 * 24)
    local cookie = string.format("%s=%s; %s", name, value, cookie_attributes)

    return cookie
end

local function get_sessions(conf, browserSessionId, userSessionId, userId, token, headers, url, referrer)
    kong.log.info("sessions auth host: " .. conf.auth_host)
    local httpc = http.new()
    local res, err = httpc:request_uri(
        "http://".. conf.auth_host .."/api/v3/authentication/sessions-handler", {
        method = "POST",
        headers = headers,
        body = cjson.encode({ url = url, referrer = referrer, browserSessionId = browserSessionId, userSession = { token = token, userId = userId, userSessionId = userSessionId }}),
        }
    )

    if err or not res or res.status ~= 201 then
        kong.log.err("request failed: ", err)
        return
    end

    local sessions, err = cjson.decode(res.body)
    if sessions and err then
        kong.log.err("Failed to decode sessions-handler response body: ", err)
        return kong.response.exit(500, { message = "Internal Server Error" })
    end

    return {
        browserSessionId = sessions.browserSessionId,
        userSession = sessions.userSession,
        tabSessionId = sessions.tabSessionId
    }
end

function LudeoSessionsHandler:access(conf)
    kong.log.info("Im here!!")
    local cookies = parse_cookies(kong.request.get_header("Cookie"))
  
    local ip = kong.client.get_forwarded_ip()
    local headers = {
        ["user-agent"] = kong.request.get_header("User-Agent"),
        ["x-forwarded-for"] = ip,
        ["content-type"] = "application/json"
    }

    local browser_session_id = cookies[conf.browser_session_cookie_name]
    local user_session, err = cjson.decode(cookies[conf.user_session_cookie_name])

    if cookies[conf.user_session_cookie_name] and err then
        kong.log.err("Failed to decode user session cookie: ", err)
        return kong.response.exit(500, { message = "Internal Server Error" })
    end

    if not user_session then
        user_session = {
            userSessionId = nil,
            userId = nil,
            token = nil
        }
    end

    local host = kong.request.get_host()
    local scheme = kong.request.get_scheme()
    local url = scheme .. "://" .. host .. kong.request.get_path_with_query()
    local referrer = kong.request.get_header("referer")
    local sessions = get_sessions(conf, browser_session_id, user_session.userSessionId, user_session.userId, user_session.token, headers, url, referrer)

    if sessions.browserSessionId ~= browser_session_id then
        kong.response.add_header("Set-Cookie", get_cookie_string(conf.browser_session_cookie_name, sessions.browserSessionId, conf.browser_session_cookie_age))
    end

    kong.service.request.add_header("x-browser-session", cjson.encode(sessions.browserSessionId))

    if sessions.userSession.token ~= user_session.token or sessions.userSession.user.id ~= user_session.userId then
        kong.response.add_header("Set-Cookie", get_cookie_string(conf.user_session_cookie_name, cjson.encode({ userSessionId = sessions.userSession.userSessionId, userId = sessions.userSession.user.id, token = sessions.userSession.token}), conf.user_session_cookie_age))
    end

    kong.service.request.add_header("x-user-session", cjson.encode(sessions.userSession))
    kong.response.add_header("Set-Cookie", get_cookie_string(conf.tab_session_cookie_name, sessions.tabSessionId, conf.tab_session_cookie_age))
    kong.service.request.add_header("x-tab-session", sessions.tabSessionId)
    kong.response.set_header("x-session-data", cjson.encode(sessions.userSession))
end

return LudeoSessionsHandler