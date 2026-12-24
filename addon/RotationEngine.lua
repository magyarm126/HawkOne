
-- HawkOne RotationEngine.lua
-- Secure cyclic rotation for WoW Forever 1.60.1

HawkOneRotationEngine = {}

local engine = HawkOneRotationEngine

local rotation = {
    {
        name = "Hunter's Mark",
        type = "macro",
        ids = {1130, 14323, 14324, 14325},
        macrotext = "/castsequence reset=target/5 Hunter's Mark, nil"
    },
    {
        name = "Raptor Strike",
        ids = {2973, 14260, 14261, 14262, 14263, 14264, 14265, 14266}
    },
    {
        name = "Strider Kick / Wing Clip",
        type = "macro",
        ids = {1317257, 2974, 14267, 14268},
        macrotext = "/castsequence Strider Kick, Wing Clip"
    },
    {
        name = "Mongoose Bite",
        ids = {1495, 14269, 14270, 14271}
    },
    {
        name = "Explosive Trap",
        ids = {13813, 14316, 14317}
    },
    {
        name = "Summon Hawk",
        ids = {1293241, 1293525, 1293526, 1293527}
    },
}

local header
local spells = {}
local attachedButton
local monitor
local attemptedIcon
local attemptedText
local castIcon
local castText
local trackedSpellIDs = {}

function engine.SetMonitorEnabled(enabled)

    if not monitor then
        if enabled then
            CreateMonitor()
        end
        return
    end

    if enabled then
        monitor:Show()
    else
        monitor:Hide()
    end
end

local function GetSpellIcon(spell)
    if not spell then return nil end

    -- Modern spell API
    if C_Spell and C_Spell.GetSpellInfo then
        local info = C_Spell.GetSpellInfo(spell)

        if info then
            return info.iconID or info.icon
        end
    end

    -- Legacy API fallback
    if GetSpellInfo then
        local _, _, icon = GetSpellInfo(spell)
        return icon
    end

    return nil
end

local function AttachSpellTooltip(frame)

    frame:EnableMouse(true)

    frame:SetScript("OnEnter", function(self)

        if not self.spellID then
            return
        end

        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")

        GameTooltip:SetSpellByID(self.spellID)

        GameTooltip:Show()

    end)

    frame:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

end

local function UpdateLogButton()
    if not monitor or not monitor.logButton then return end

    if HawkOneDB.castLogging then
        monitor.logButton:SetText("|cff44ff44LOG|r")
    else
        monitor.logButton:SetText("|cffff4444LOG|r")
    end
end

function engine.SetLoggingEnabled(enabled)
    UpdateLogButton()
end
local function CreateMonitor()
    if monitor then return end

    monitor = CreateFrame("Frame", "HawkOneCastMonitor",
    UIParent, "BackdropTemplate")

    monitor:SetSize(310, 95)
    --monitor:SetPoint("CENTER", UIParent, "CENTER", 0, 250)
    monitor:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 441, 276)
    monitor:SetMovable(true)
    monitor:EnableMouse(true)
    monitor:RegisterForDrag("LeftButton")
    monitor:SetScript("OnDragStart", monitor.StartMoving)
    monitor:SetScript("OnDragStop", monitor.StopMovingOrSizing)
    monitor:SetClampedToScreen(true)

    monitor:SetBackdrop({
        bgFile = "Interface/Tooltips/UI-Tooltip-Background",
        edgeFile = "Interface/Tooltips/UI-Tooltip-Border",
        tile = true,
        tileSize = 16,
        edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 }
    })

    monitor:SetBackdropColor(0.02, 0.02, 0.02, 0.92)

    -- Small HawkOne branding, bottom-right
    local title = monitor:CreateFontString(nil, "OVERLAY",
    "GameFontNormalSmall")

    title:SetPoint("BOTTOMRIGHT", monitor, "BOTTOMRIGHT", -7, 5)
    title:SetText("|cffD580FFOne Button Hunter by Rayd Lead|r")

    local logButton = CreateFrame(
    "Button",
    nil,
    monitor,
    "UIPanelButtonTemplate"
    )

    logButton:SetSize(48, 20)
    logButton:SetPoint("BOTTOMLEFT", monitor, "BOTTOMLEFT", 7, 3)
    logButton:SetScript("OnClick", function()
        SetLog(not HawkOneDB.castLogging)
        --HawkOneDB.castLogging = not HawkOneDB.castLogging
        --UpdateLogButton()
    end)

    monitor.logButton = logButton

    UpdateLogButton()

    local function CreateSpellDisplay(label, x)

        local heading = monitor:CreateFontString(nil, "OVERLAY",
        "GameFontNormalSmall")

        heading:SetPoint("TOPLEFT", x, -7)
        heading:SetText(label)

        local icon = monitor:CreateTexture(nil, "ARTWORK")
        icon:SetSize(40, 40)
        icon:SetPoint("TOPLEFT", x, -22)
        icon:SetTexture("Interface/Icons/INV_Misc_QuestionMark")

        local text = monitor:CreateFontString(nil, "OVERLAY",
        "GameFontHighlight")

        text:SetPoint("LEFT", icon, "RIGHT", 7, 0)
        text:SetWidth(90)
        text:SetJustifyH("LEFT")
        text:SetText("Waiting...")

        return icon, text
    end

    attemptedIcon, attemptedText =
    CreateSpellDisplay("ATTEMPTED", 12)

    castIcon, castText =
    CreateSpellDisplay("SUCCESSFUL CAST", 162)

    AttachSpellTooltip(attemptedIcon)
    AttachSpellTooltip(attemptedText)

    AttachSpellTooltip(castIcon)
    AttachSpellTooltip(castText)

    monitor:Show()
end
local function UpdateAttempt(name, iconSpell)

    if HawkOneDB and not HawkOneDB.enabled then
        return
    end

    if not monitor then
        CreateMonitor()
    end

    local spellID = tonumber(iconSpell)

    local spellName = name or "Unknown"
    local rank
    local icon

    if spellID then
        spellName = C_Spell.GetSpellName(spellID) or spellName
        rank = C_Spell.GetSpellSubtext(spellID)
        icon = C_Spell.GetSpellTexture(spellID)
    end

    if rank and rank ~= "" then
        attemptedText:SetText(
        spellName .. "\n|cffaaaaaa" .. rank .. "|r"
        )
    else
        attemptedText:SetText(spellName)
    end

    attemptedIcon:SetTexture(
    icon or "Interface/Icons/INV_Misc_QuestionMark"
    )

    attemptedIcon.spellID = spellID
    attemptedText.spellID = spellID

end

local function UpdateCast(spellID, fallbackName)

    if HawkOneDB and not HawkOneDB.enabled then
        return
    end

    if not monitor then
        CreateMonitor()
    end

    local name = C_Spell.GetSpellName(spellID)
    local rank = C_Spell.GetSpellSubtext(spellID)
    local icon = C_Spell.GetSpellTexture(spellID)

    name = name or fallbackName or ("Spell " .. spellID)

    -- Clean spell name.
    castText:SetText(name)

    -- Show rank separately.
    if rank and rank ~= "" then
        castText:SetText(name .. "\n|cffaaaaaa" .. rank .. "|r")
    end

    castIcon:SetTexture(
    icon or "Interface/Icons/INV_Misc_QuestionMark"
    )

    -- Store spell ID for tooltip handlers.
    castIcon.spellID = spellID
    castText.spellID = spellID
end

local function ResolveSpellName(id, fallback)
    if C_Spell and C_Spell.GetSpellInfo then
        local info = C_Spell.GetSpellInfo(id)
        if info and info.name then
            return info.name
        end
    end

    if GetSpellInfo then
        local name = GetSpellInfo(id)
        if name then
            return name
        end
    end

    return fallback
end

function engine.GetRotation()
    return rotation
end

function engine.GetSpells()
    return spells
end

function engine.GetCurrentIndex()
    if not header then return 1 end
    return header:GetAttribute("index") or 1
end

function engine.Attach(button)

    if not button then
        print("|cffff4444HawkOne: Missing rotation button.|r")
        return false
    end

    if attachedButton == button and header then
        return true
    end

    if InCombatLockdown() then
        print("|cffff4444HawkOne: Cannot initialize in combat.|r")
        return false
    end

    spells = {}

    for i, entry in ipairs(rotation) do

        if not entry.ids or not entry.ids[1] then
            print("|cffff4444HawkOne: Missing spell ID: "
            .. entry.name .. "|r")
            return false
        end

        local actionType = entry.type or "spell"

        if actionType ~= "spell" and actionType ~= "macro" then
            print("|cffff4444HawkOne: Invalid action type: "
            .. tostring(actionType) .. "|r")
            return false
        end

        if actionType == "macro" and not entry.macrotext then
            print("|cffff4444HawkOne: Missing macrotext: "
            .. entry.name .. "|r")
            return false
        end

        spells[i] = entry.name

        for _, spellID in ipairs(entry.ids) do
            trackedSpellIDs[spellID] = entry.name
        end

        if actionType == "spell" then
            entry.resolvedSpell = ResolveSpellName(
            entry.ids[1],
            entry.name
            )
        else
            entry.resolvedSpell = nil
        end
    end

    -- Protected secure controller.
    -- This follows the protected-frame construction used by GSE.
    header = CreateFrame(
    "Frame",
    "HawkOneRotationController",
    nil,
    "SecureHandlerBaseTemplate,SecureHandlerStateTemplate,SecureHandlerAttributeTemplate"
    )
    header:SetFrameRef("rotationButton", button)

    -- Initialize all secure attributes inside the secure environment.
    local setup = ""

    setup = setup .. "self:SetAttribute('index', 1)\n"
    setup = setup .. "self:SetAttribute('rotationLength', "
    .. #rotation .. ")\n"

    for i, entry in ipairs(rotation) do

        local actionType = entry.type or "spell"

        setup = setup ..
        "self:SetAttribute('actionType" .. i .. "', " ..
        string.format("%q", actionType) .. ")\n"

        setup = setup ..
        "self:SetAttribute('actionName" .. i .. "', " ..
        string.format("%q", entry.name) .. ")\n"

        -- Use the highest listed rank for the attempted display.
        local displaySpellID = entry.ids[#entry.ids]

        setup = setup ..
        "self:SetAttribute('actionIcon" .. i .. "', " ..
        string.format("%q", tostring(displaySpellID)) .. ")\n"

        if actionType == "spell" then

            setup = setup ..
            "self:SetAttribute('actionSpell" .. i .. "', " ..
            string.format("%q", entry.resolvedSpell) .. ")\n"

        elseif actionType == "macro" then

            setup = setup ..
            "self:SetAttribute('actionMacro" .. i .. "', " ..
            string.format("%q", entry.macrotext) .. ")\n"

        end
    end

    setup = setup .. [[
    local b = self:GetFrameRef("rotationButton")

    local actionType = self:GetAttribute("actionType1")

    b:SetAttribute("type", actionType)

    if actionType == "macro" then
        b:SetAttribute(
            "macrotext",
            self:GetAttribute("actionMacro1")
        )
    else
        b:SetAttribute(
            "spell",
            self:GetAttribute("actionSpell1")
        )
    end

    b:SetAttribute(
        "hawkOneActionName",
        self:GetAttribute("actionName1")
    )

    b:SetAttribute(
        "hawkOneIconSpell",
        self:GetAttribute("actionIcon1")
    )
]]

    header:Execute(setup)

    -- Reset securely when combat ends.
    header:SetAttribute("_onstate-combat", [[
        if newstate == "nocombat" then
            self:SetAttribute("index", 1)
        end
    ]])

    RegisterStateDriver(
    header,
    "combat",
    "[combat] combat; nocombat"
    )

    -- Select the current spell BEFORE the secure action executes.
    SecureHandlerWrapScript(
    button,
    "PreClick",
    header,
    [[
        if button ~= "LeftButton" or not down then
            return
        end

        local index = control:GetAttribute("index") or 1

        local actionType =
            control:GetAttribute("actionType" .. index)

        local actionName =
            control:GetAttribute("actionName" .. index)

        local actionIcon =
            control:GetAttribute("actionIcon" .. index)

        if actionType then

            self:SetAttribute("type", actionType)

            if actionType == "macro" then

                local macro =
                    control:GetAttribute("actionMacro" .. index)

                self:SetAttribute("macrotext", macro)

            else

                local spell =
                    control:GetAttribute("actionSpell" .. index)

                self:SetAttribute("spell", spell)

            end

            self:SetAttribute(
                "hawkOneIconSpell",
                actionIcon
            )

            self:SetAttribute(
                "hawkOneActionName",
                actionName
            )

        end

        index = index + 1

        local maxIndex =
            control:GetAttribute("rotationLength") or 1

        if index > maxIndex then
            index = 1
        end

        control:SetAttribute("index", index)
    ]]
    )

    button:HookScript("PostClick", function(self)

        local actionName = self:GetAttribute("hawkOneActionName")
        local iconSpell = tonumber(
        self:GetAttribute("hawkOneIconSpell")
        )

        if actionName then
            UpdateAttempt(actionName, iconSpell)
        end

    end)

    if HawkOneDB and HawkOneDB.enabled then
        CreateMonitor()
    end

    local debugFrame = CreateFrame("Frame")

    debugFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
    debugFrame:RegisterEvent("PLAYER_REGEN_ENABLED")

    debugFrame:SetScript("OnEvent", function(self, event)
        --print("HAWKONE:", event)
    end)

    button:RegisterForClicks("AnyDown")
    button:SetText("HAWKONE ROTATION")

    attachedButton = button

    print("|cffA335EE===== |r|cffD580FFHAWKONE|r |cffA335EE=====|r")
    print("|cffC77DFFSecure Rotation Initialized.|r")

    return true
end

local castWatcher = CreateFrame("Frame")

castWatcher:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")

castWatcher:SetScript("OnEvent", function(self, event, unit, castGUID, spellID)

    if unit ~= "player" then
        return
    end

    local spellName = trackedSpellIDs[spellID]

    if not spellName then
        return
    end

    -- Update successful cast monitor.
    UpdateCast(spellID, spellName)

    -- Get actual spell hyperlink including rank.
    local spellLink = C_Spell.GetSpellLink(spellID)

    if not spellLink then
        spellLink = spellName
    end


    if not HawkOneDB or not HawkOneDB.castLogging then
        return
    end

    print(
    "|cff44ff44HawkOne Cast:|r "
    .. spellLink
    .. " |cff888888[ID: "
    .. spellID
    .. "]|r"
    )

end)

function engine.Reset()
    if not header then return end
    if InCombatLockdown() then return end

    header:Execute([[
        self:SetAttribute("index", 1)
    ]])

    --print("|cff80ff40HawkOne: Rotation reset.|r")
end

function engine.Print()
    print("|cff80ff40====== HAWKONE ROTATION ======|r")

    for i, entry in ipairs(rotation) do
        print(i .. ". " .. (spells[i] or entry.name))
    end

    print("|cff80ff40================================|r")
end

function engine.Share()

    local names = {}

    for i, entry in ipairs(rotation) do
        local spellName = spells[i] or entry.name

        spellName = spellName:gsub("|", "")
        spellName = spellName:gsub("%[", "(")
        spellName = spellName:gsub("%]", ")")

        table.insert(names, spellName)
    end

    local channel = "SAY"

    if IsInRaid and IsInRaid() then
        channel = "RAID"
    elseif IsInGroup and IsInGroup() then
        channel = "PARTY"
    end

    print("Selected channel:", channel)

    local line1 =
    ">> OneButtonHunter - by Rayd Lead <<"

    local line2 =
    "Rotation: " ..
    table.concat(names, " > ") ..
    " > LOOP"

    SendChatMessage(line1, channel)
    SendChatMessage(line2, channel)

    print("|cff80ff40OnButtonHunter: Shared rotation to "
    .. channel .. ".|r")
end