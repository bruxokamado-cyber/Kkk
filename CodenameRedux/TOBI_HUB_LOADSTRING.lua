-- TOBI HUB V3.9.5 | LOADER PRINCIPAL
-- Carrega quatro partes em ambientes compartilhados, uma por vez.
local BASE = "https://raw.githubusercontent.com/bruxokamado-cyber/Kkk/c6e422d3e757f969056b7275d53cd85f5f542eef/CodenameRedux/"
local PARTS = {
    "TOBI_HUB_PART_1.lua",
    "TOBI_HUB_PART_2.lua",
    "TOBI_HUB_PART_3.lua",
    "TOBI_HUB_PART_4.lua",
}
local getgenvFn = getgenv
local baseEnv = (type(getgenvFn) == "function" and getgenvFn()) or _G
local env = setmetatable({}, {__index = baseEnv})
env._G = env
env.shared = baseEnv.shared or baseEnv
local compileEnv = setfenv
if type(loadstring) ~= "function" then
    warn("[TOBI HUB] Este executor não disponibiliza loadstring.")
    return
end
if type(compileEnv) ~= "function" then
    warn("[TOBI HUB] Este executor não disponibiliza setfenv; não é possível compartilhar o estado entre as quatro partes.")
    return
end
for index, name in ipairs(PARTS) do
    local okDownload, source = pcall(function()
        return game:HttpGet(BASE .. name)
    end)
    if not okDownload or type(source) ~= "string" or #source == 0 then
        warn("[TOBI HUB] Falha ao baixar a parte " .. index .. ": " .. tostring(source))
        return
    end
    local fn, compileError = loadstring(source, "@TOBI_HUB_PART_" .. index)
    if not fn then
        warn("[TOBI HUB] Erro de compilação na parte " .. index .. ": " .. tostring(compileError))
        return
    end
    local envOK, envError = pcall(compileEnv, fn, env)
    if not envOK then
        warn("[TOBI HUB] Falha ao preparar ambiente da parte " .. index .. ": " .. tostring(envError))
        return
    end
    local ran, runtimeError = pcall(fn)
    if not ran then
        warn("[TOBI HUB] Erro de execução na parte " .. index .. ": " .. tostring(runtimeError))
        return
    end
end
