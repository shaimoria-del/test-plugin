local PLUGIN_NAME = "kong-ludeo-sessions-plugin"

local schema = {
    name = PLUGIN_NAME,
    fields = {
        {
            config = {
                type = "record",
                fields = {
                    { auth_host = { type = "string", default = "192.168.1.222:8888" }, },
                    { tab_session_cookie_name = { type = "string", default = "ludeo-tab-session-development" }, },
                    { tab_session_cookie_age = { type = "number", default = 365 }, },
                    { browser_session_cookie_name = { type = "string", default = "ludeo-browser-session-development" }, },
                    { browser_session_cookie_age = { type = "number", default = 365 }, },
                    { user_session_cookie_name = { type = "string", default = "ludeo-user-session-development" }, },
                    { user_session_cookie_age = { type = "number", default = 365 }, },
                },
            },
        },
    },
}

return schema