package = "kong-ludeo-sessions-plugin"
version = "1.0-0"
source = {
    url = "git://github.com/your-repo/kong-plugin-my-plugin.git",
    branch = "main"
}
description = {
    summary = "A custom Kong plugin for demonstration.",
    homepage = "https://github.com/your-repo/kong-plugin-my-plugin",
    license = "MIT"
}
dependencies = {
    "lua >= 5.1",
}
build = {
    type = "builtin",
    modules = {
        ["kong.plugins.kong-ludeo-sessions-plugin.handler"] = "kong/plugins/kong-ludeo-sessions-plugin/handler.lua",
        ["kong.plugins.kong-ludeo-sessions-plugin.schema"] = "kong/plugins/kong-ludeo-sessions-plugin/schema.lua",
    }
}