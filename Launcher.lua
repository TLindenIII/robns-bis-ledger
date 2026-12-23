local _, Ledger = ...
local registered

local function click(_, mouseButton)
    if not mouseButton and GetMouseButtonClicked then mouseButton = GetMouseButtonClicked() end
    if mouseButton == "RightButton" then Ledger.toggleRewardPanel() else Ledger.toggleUI() end
end

local function addInstructions(tip)
    tip:AddLine("Left-click: Gear progress", 1, 1, 1)
    local instance = Ledger.currentBossInstance()
    tip:AddLine(instance and (instance.kind == "pvp" and "Right-click: PvP Rewards" or "Right-click: Boss Loot") or "Right-click: Boss Loot / PvP Rewards", 1, 1, 1)
end

local function tooltip(owner)
    if not GameTooltip then return end
    GameTooltip:SetOwner(owner, "ANCHOR_LEFT")
    GameTooltip:AddLine(Ledger.title, 0.89, 0.74, 0.47)
    addInstructions(GameTooltip)
    GameTooltip:Show()
end

local function library(name)
    return LibStub and LibStub.GetLibrary and LibStub:GetLibrary(name, true)
end

local function registerLauncher()
    if registered then return end
    if not Ledger.db then Ledger.initialize() end
    registered = true
    local broker, icons = library("LibDataBroker-1.1"), library("LibDBIcon-1.0")
    local launcher
    if broker then
        launcher = broker:NewDataObject("BiSLedger", {
            type = "launcher", text = Ledger.title, icon = Ledger.logo,
            OnClick = click,
            OnTooltipShow = function(tip) tip:AddLine(Ledger.title); addInstructions(tip) end,
        })
    end
    if launcher and icons then
        Ledger.db.settings.minimap = Ledger.db.settings.minimap or { hide = false }
        icons:Register("BiSLedger", launcher, Ledger.db.settings.minimap)
    elseif Minimap then
        -- Named, minimap-parented buttons are also discoverable by ordinary
        -- minimap button collectors when no broker library is installed.
        local button = CreateFrame("Button", "BiSLedgerMinimapButton", Minimap)
        button:SetSize(32, 32)
        button:SetPoint("TOPLEFT", Minimap, "TOPLEFT", -1, 1)
        button:SetNormalTexture(Ledger.logo)
        button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight", "ADD")
        button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        button:SetScript("OnClick", click)
        button:SetScript("OnEnter", tooltip)
        button:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    end
    if AddonCompartmentFrame and AddonCompartmentFrame.RegisterAddon then
        AddonCompartmentFrame:RegisterAddon({
            text = Ledger.title, icon = Ledger.logo, notCheckable = true, registerForAnyClick = true,
            func = function(_, input)
                click(nil, type(input) == "table" and input.buttonName or type(input) == "string" and input or nil)
            end,
        })
    end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", registerLauncher)
