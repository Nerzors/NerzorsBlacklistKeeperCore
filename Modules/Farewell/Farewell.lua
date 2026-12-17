local _, NBK = ...
local NUL = LibStub("NerzorsUILib-1.0")

local Farewell = NBK:RegisterModule("Farewell")

local URLS = {
    de = "https://blacklistkeeper.com/de/download",
    en = "https://blacklistkeeper.com/en/download",
}
local CHROME = 28 + 1 + 12 * 2
local DELAY  = 5
local BEFORE = { "NBKLegacyModulesWindow", "NBKForeverNamesWindow", "NBKReofferWindow" }

local initialLogin
NBK:RegisterEvent("PLAYER_ENTERING_WORLD", function(_, isInitialLogin, isReloadingUi)
    if initialLogin ~= nil then return end
    if isInitialLogin == nil and isReloadingUi == nil then
        initialLogin = true
    else
        initialLogin = isInitialLogin == true
    end
end)

function Farewell:URL()
    return (NBK.currentLocale == "deDE") and URLS.de or URLS.en
end

local function settings()
    local s = NBK.db and NBK.db.settings
    return type(s) == "table" and s or nil
end

local ui = {}

local function fitHeight()
    local h = 0
    for _, fs in ipairs({ ui.ends, ui.next, ui.how, ui.url }) do
        h = h + math.max(14, fs:GetStringHeight() or 0)
    end
    ui.f:SetHeight(math.ceil(h + 3 * 10 + 16 + 26 + CHROME))
end

local function build()
    if ui.f then return ui.f end
    local L, theme = NBK.L, NUL:GetTheme()

    local f = NUL:Window({
        name   = "NBKFarewellWindow",
        title  = L["NBK Core-Only ends"],
        width  = 500, height = 260,
        strata = "DIALOG",
    })
    ui.f = f

    local function label(anchor, opts)
        local fs = NUL:CreateLabel(f.content, opts)
        fs:SetJustifyH("LEFT")
        if anchor then
            fs:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -10)
            fs:SetPoint("TOPRIGHT", anchor, "BOTTOMRIGHT", 0, -10)
        else
            fs:SetPoint("TOPLEFT", 0, 0)
            fs:SetPoint("TOPRIGHT", 0, 0)
        end
        return fs
    end

    ui.ends = label(nil, { text = L["This is the last version of NBK Core-Only. It gets no more updates."],
                           color = theme.colors.text.primary })
    ui.next = label(ui.ends, { text = L["NBK 3.0 is here: one download with all modules, and you can turn off every module you don't need. Your blacklist and settings come along."],
                               color = theme.colors.text.primary })
    ui.how  = label(ui.next, { text = L["To switch, remove NBK Core-Only in the CurseForge app (or on Wago) and install Nerzors Blacklist Keeper. All steps:"],
                               size = "sm", color = theme.colors.text.muted })
    ui.url  = label(ui.how, { text = "", color = theme.colors.text.primary })

    ui.copy = NUL:Button(f.content, {
        label = L["Copy address"], width = 150, height = 26, style = "primary",
        onClick = function() Farewell:ShowCopy() end,
    })
    ui.copy:SetPoint("BOTTOMRIGHT", 0, 0)

    local close = NUL:Button(f.content, {
        label = L["Got it"], width = 110, height = 26,
        onClick = function() f:Hide() end,
    })
    close:SetPoint("RIGHT", ui.copy, "LEFT", -6, 0)

    f:HookScript("OnShow", function()
        if C_Timer and C_Timer.After then C_Timer.After(0, fitHeight) end
    end)
    return f
end

function Farewell:ShowCopy()
    local L = NBK.L
    NUL:ShowCopyBox({
        title = L["NBK Core-Only ends"],
        text  = self:URL(),
        hint  = L["Press Ctrl+C to copy, Esc to close."],
    })
end

function Farewell:ShowWindow()
    local s = settings()
    if s then s.farewell = "shown" end
    local f = build()
    local accent = NUL.ToHex(NUL:GetTheme().colors.accent.primary)
    ui.url:SetText(("|cff%s%s|r"):format(accent, self:URL()))
    fitHeight()
    f:Show()
end

function Farewell:PrintLine()
    NBK:Print(NBK.L["NBK Core-Only gets no more updates. Switch to NBK 3.0, your list comes along: %s"]
        :format(self:URL()))
end

function Farewell:Decide()
    local s = settings()
    if not s then return nil end
    if s.farewell ~= "shown" then return "window" end
    if initialLogin ~= false then return "line" end
    return nil
end

local function waitAndRetry(self, frame, script)
    self._hooked = self._hooked or {}
    if self._hooked[frame] then return end
    self._hooked[frame] = true
    frame:HookScript(script, function()
        if not self._waiting then return end
        if C_Timer and C_Timer.After then
            C_Timer.After(0.5, function() self:_Try() end)
        else
            self:_Try()
        end
    end)
end

function Farewell:_Try()
    local what = self:Decide()
    if what == "line" then
        self._waiting = nil
        self:PrintLine()
        return
    end
    if what ~= "window" then self._waiting = nil; return end

    self._waiting = true
    if InCombatLockdown and InCombatLockdown() then
        if not self._combatHooked then
            self._combatHooked = true
            NBK:RegisterEvent("PLAYER_REGEN_ENABLED", function()
                if self._waiting then self:_Try() end
            end)
        end
        return
    end
    for _, name in ipairs(BEFORE) do
        local w = _G[name]
        if w and w:IsShown() then
            waitAndRetry(self, w, "OnHide")
            return
        end
    end
    self._waiting = nil
    self:ShowWindow()
end

function Farewell:OnEnable()
    if C_Timer and C_Timer.After then
        C_Timer.After(DELAY, function() Farewell:_Try() end)
    else
        self:_Try()
    end
end
