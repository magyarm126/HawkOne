
-- HawkOne 1.0.0
-- WoW Forever 1.60.1

BINDING_HEADER_HAWKONE = "HawkOne"

_G["BINDING_NAME_CLICK HawkOneQueueButton:LeftButton"] =
"HawkOne Rotation"

local ADDON = "HawkOne"

local defaults = {
    enabled = true,
    castLogging = false,
}

local db
local main
local alert
local queueButton
local optionsPanel
local minimapButton

local function CopyDefaults(src, dst)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then
                dst[k] = {}
            end
            CopyDefaults(v, dst[k])
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end

local function Safe(value)
    if issecretvalue and issecretvalue(value) then
        return nil
    end
    return value
end
local function Alert(message)
    if db.visual and alert then
        alert.text:SetText(message)
        alert:Show()
        alert:SetAlpha(1)

        C_Timer.After(2.0, function()
            if alert then alert:Hide() end
        end)
    end

    if db.audio then
        PlaySound(SOUNDKIT.RAID_WARNING)
    end
end

local function SetEnabled(value)
    db.enabled = value and true or false

    if HawkOneRotationEngine then
        HawkOneRotationEngine.SetMonitorEnabled(db.enabled)
    end

    print("|cffD580FFHawkOne: Monitor "
    .. (db.enabled and "|cff44ff44ENABLED|r" or "|cffff4444DISABLED|r"))
end

function SetLog(value)
    db.castLogging = value and true or false

    if HawkOneRotationEngine then
        HawkOneRotationEngine.SetLoggingEnabled(db.castLogging)
    end

    print("|cffD580FFHawkOne: LOGGING "
    .. (db.castLogging and "|cff44ff44ENABLED|r" or "|cffff4444DISABLED|r"))
end

local function CreateAlert()
    alert = CreateFrame("Frame", nil, UIParent)
    alert:SetSize(340, 65)
    alert:SetPoint("CENTER", UIParent, "CENTER", 0, 180)
    alert:SetFrameStrata("HIGH")
    alert:Hide()

    alert.bg = alert:CreateTexture(nil, "BACKGROUND")
    alert.bg:SetAllPoints()
    alert.bg:SetColorTexture(0.08, 0.02, 0.02, 0.92)

    alert.text = alert:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    alert.text:SetPoint("CENTER")
    alert.text:SetTextColor(1, 0.8, 0.1)
end

local function CreateMain()
    main = CreateFrame("Frame", "HawkOneMain", UIParent, "BackdropTemplate")
    main:SetSize(300, 180)
    main:SetPoint("CENTER", UIParent, "CENTER", 0, -100)
    main:SetMovable(true)
    main:EnableMouse(true)
    main:RegisterForDrag("LeftButton")
    main:SetScript("OnDragStart", main.StartMoving)
    main:SetScript("OnDragStop", main.StopMovingOrSizing)
    main:SetClampedToScreen(true)

    main:SetBackdrop({
        bgFile = "Interface/Tooltips/UI-Tooltip-Background",
        edgeFile = "Interface/Tooltips/UI-Tooltip-Border",
        tile = true,
        tileSize = 16,
        edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 }
    })
    main:SetBackdropColor(0.02, 0.04, 0.02, 0.94)

    main.title = main:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    main.title:SetPoint("TOP", 0, -12)
    main.title:SetText("|cff80ff40HAWK ONE|r")

    main.status = main:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    main.status:SetPoint("TOP", main.title, "BOTTOM", 0, -12)
    main.status:SetText("MELEE SURVIVAL")

    main.queue = CreateFrame(
        "Button",
        "HawkOneQueueButton",
        main,
        "SecureActionButtonTemplate, UIPanelButtonTemplate"
    )
    main.queue:SetSize(190, 42)
    main.queue:SetPoint("CENTER", 0, -10)
    main.queue:SetText("HAWKONE ROTATION")

    queueButton = main.queue

    HawkOneRotationEngine.Attach(queueButton)

    queueButton = main.queue

    main.hint = main:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    main.hint:SetPoint("BOTTOM", 0, 12)
    main.hint:SetText("/hawk | /hawk monitor")

    main:Hide()
end

local function UpdateQueue()
    if InCombatLockdown() then return end

    if HawkOneRotationEngine then
        HawkOneRotationEngine.Reset()
    end
end

local function CreateCheck(parent, label, key, y)
    local check = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    check:SetPoint("TOPLEFT", 18, y)

    check.text = check:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    check.text:SetPoint("LEFT", check, "RIGHT", 3, 0)
    check.text:SetText(label)

    check:SetChecked(db[key])

    check:SetScript("OnClick", function(self)
        db[key] = self:GetChecked()
    end)

    return check
end

local function CreateOptions()
    optionsPanel = CreateFrame("Frame")
    optionsPanel.name = "HawkOne"

    local title = optionsPanel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("HawkOne - Survival Hunter")

    local desc = optionsPanel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    desc:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    desc:SetText("Rotation helpers and combat proc alerts.")

    local printRotation = CreateFrame(
    "Button",
    nil,
    optionsPanel,
    "UIPanelButtonTemplate"
    )

    printRotation:SetSize(150, 26)
    printRotation:SetPoint("TOPLEFT", 360, -16)
    printRotation:SetText("Print Rotation")
    printRotation:SetScript("OnClick", function()
        HawkOneRotationEngine.Share()
    end)

    local enabledCheck = CreateCheck(optionsPanel, "Monitor", "enabled", -65)
    enabledCheck:SetScript("OnClick", function(self)
        SetEnabled(self:GetChecked())
    end)

    local loggingCheck = CreateCheck(optionsPanel, "Cast Logging", "castLogging", -95)
    loggingCheck:SetScript("OnClick", function(self)
        SetLog(self:GetChecked())
    end)

    optionsPanel:SetScript("OnShow", function()
    -- Refresh the checkbox from the database
        for _, child in ipairs({optionsPanel:GetChildren()}) do
            if child.text and child.text:GetText() == "Enabled" then
                child:SetChecked(db.enabled)
            end
            if child.text and child.text:GetText() == "Cast Logging" then
                child:SetChecked(db.castLogging)
            end
        end
    end)

    local bindingInfo = optionsPanel:CreateFontString(
    nil,
    "ARTWORK",
    "GameFontHighlightSmall"
    )

    bindingInfo:SetPoint("TOPLEFT", 18, -135)
    bindingInfo:SetText(
    "To configure your rotation keybind, open Game Settings > Keybindings and search for HawkOne."
    )

    optionsPanel.category = Settings.RegisterCanvasLayoutCategory(
    optionsPanel,
    "HawkOne"
    )

    Settings.RegisterAddOnCategory(optionsPanel.category)
end


local function CreateMinimapButton()
    if minimapButton then
        minimapButton:Show()
        return
    end

    local button = CreateFrame("Button", "HawkOneMinimapButton", Minimap)
    button:SetSize(32, 32)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(Minimap:GetFrameLevel() + 20)
    button:SetMovable(true)
    button:EnableMouse(true)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")

    -- Standard minimap button artwork
    button:SetSize(31, 31)

    local icon = button:CreateTexture(nil, "BACKGROUND")
    icon:SetTexture("Interface\\Icons\\Ability_Hunter_SwiftStrike")
    icon:SetSize(20, 20)
    icon:SetPoint("CENTER", button, "CENTER", 0, 0)
    button.icon = icon

-- Standard tracking border
    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(56, 56)
    border:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
    button.border = border

-- Make sure artwork is visible
    icon:SetDrawLayer("ARTWORK", 7)
    border:SetDrawLayer("OVERLAY", 7)

    icon:Show()
    border:Show()

    -- Highlight
    button:SetHighlightTexture(
    "Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight"
    )

    -- Position around minimap using an angle
    local angle = 0
    local radius = 105

    local function UpdatePosition()
        button:ClearAllPoints()

        local x = math.cos(angle) * radius
        local y = math.sin(angle) * radius

        button:SetPoint("CENTER", Minimap, "CENTER", x, y)
    end

    UpdatePosition()

    button:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function(self)
            local mx, my = Minimap:GetCenter()
            local scale = UIParent:GetEffectiveScale()

            local x, y = GetCursorPosition()
            x = x / scale
            y = y / scale

            angle = math.atan2(y - my, x - mx)

            UpdatePosition()
        end)
    end)

    button:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
    end)

    button:SetScript("OnClick", function(self, mouseButton)
        if mouseButton == "LeftButton" then
            if main:IsShown() then
                main:Hide()
            else
                main:Show()
            end
        elseif mouseButton == "RightButton" then
            Settings.OpenToCategory(optionsPanel.category:GetID())
        end
    end)

    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("HawkOne")
        GameTooltip:AddLine("Left-click: Toggle window", 1, 1, 1)
        GameTooltip:AddLine("Right-click: Settings", 1, 1, 1)
        GameTooltip:Show()
    end)

    button:SetScript("OnLeave", GameTooltip_Hide)

    minimapButton = button
end

local function CreateCommands()
    SLASH_HAWKONE1 = "/hawkone"
    SLASH_HAWKONE2 = "/hawk"

    SlashCmdList.HAWKONE = function(msg)
        msg = (msg or ""):lower()

        if msg == "options" or msg == "config" then
            Settings.OpenToCategory("HawkOne")
            return
        end

        if msg == "monitor" then
            SetEnabled(not db.enabled)
            return
        end

        if main:IsShown() then
            main:Hide()
        else
            main:Show()
        end
    end
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
eventFrame:RegisterEvent("PLAYER_REGEN_DISABLED")

eventFrame:SetScript("OnEvent", function(self, event, ...)
    if event == "ADDON_LOADED" then
        local addon = ...
        if addon ~= ADDON then return end

        HawkOneDB = HawkOneDB or {}
        CopyDefaults(defaults, HawkOneDB)
        db = HawkOneDB

        CreateAlert()
        CreateMain()
        CreateOptions()
        CreateMinimapButton()
        CreateCommands()
        HawkOneRotationEngine.SetMonitorEnabled(db.enabled)
        UpdateQueue()

    elseif event == "PLAYER_REGEN_ENABLED" then
        HawkOneRotationEngine.Reset()

    elseif event == "PLAYER_REGEN_DISABLED" then
        -- Secure attributes are intentionally not changed in combat.
    end
end)
