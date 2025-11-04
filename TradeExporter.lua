-- TradeExporter.toc
-- ## Interface: 30300
-- ## Title: Trade Exporter
-- ## Notes: Export profession recipes to shareable format
-- ## Author: YourName
-- ## Version: 1.0
-- ## SavedVariables: TradeExporterDB
-- TradeExporter.lua

-- TradeExporter.lua
local addonName = "TradeExporter"
local TE = {}
_G[addonName] = TE

-- Saved variables
TradeExporterDB = TradeExporterDB or { customRecipes = {} }

-- Profession mappings
local professions = {
    ["Alchemy"] = true,
    ["Blacksmithing"] = true,
    ["Enchanting"] = true,
    ["Engineering"] = true,
    ["Inscription"] = true,
    ["Jewelcrafting"] = true,
    ["Leatherworking"] = true,
    ["Tailoring"] = true,
    ["Cooking"] = true,
    ["First Aid"] = true
}

-- Frame creation
local frame = CreateFrame("Frame", "TradeExporterFrame", UIParent)
frame:SetSize(500, 600)
frame:SetPoint("CENTER")
frame:SetBackdrop({
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
    tile = true, tileSize = 32, edgeSize = 32,
    insets = { left = 11, right = 12, top = 12, bottom = 11 }
})
frame:SetMovable(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")
frame:SetScript("OnDragStart", frame.StartMoving)
frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
frame:Hide()

-- Title
local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOP", 0, -15)
title:SetText("Trade Exporter")

-- Close button
local closeBtn = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
closeBtn:SetPoint("TOPRIGHT", -5, -5)

-- Profession dropdown
local profDropdown = CreateFrame("Frame", "TEProfessionDropdown", frame, "UIDropDownMenuTemplate")
profDropdown:SetPoint("TOPLEFT", 20, -40)
UIDropDownMenu_SetWidth(profDropdown, 150)
UIDropDownMenu_SetText(profDropdown, "Select Profession")

-- Export button
local exportBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
exportBtn:SetSize(120, 25)
exportBtn:SetPoint("TOPLEFT", profDropdown, "TOPRIGHT", 0, 2)
exportBtn:SetText("Export Recipes")

-- Add custom recipe button
local addCustomBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
addCustomBtn:SetSize(120, 25)
addCustomBtn:SetPoint("LEFT", exportBtn, "RIGHT", 5, 0)
addCustomBtn:SetText("Add Custom")

-- ScrollFrame for output
local scrollFrame = CreateFrame("ScrollFrame", "TEScrollFrame", frame, "UIPanelScrollFrameTemplate")
scrollFrame:SetPoint("TOPLEFT", 20, -80)
scrollFrame:SetPoint("BOTTOMRIGHT", -35, 45)

local editBox = CreateFrame("EditBox", nil, scrollFrame)
editBox:SetMultiLine(true)
editBox:SetAutoFocus(false)
editBox:SetFontObject(GameFontHighlight)
editBox:SetWidth(430)
editBox:SetHeight(450)
editBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
scrollFrame:SetScrollChild(editBox)

-- Copy button
local copyBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
copyBtn:SetSize(100, 25)
copyBtn:SetPoint("BOTTOM", 0, 15)
copyBtn:SetText("Select All")
copyBtn:SetScript("OnClick", function()
    editBox:SetFocus()
    editBox:HighlightText()
end)

-- Functions
local function GetKnownRecipes(prof)
    local recipes = {}
    local numSkills = GetNumTradeSkills()
    
    for i = 1, numSkills do
        local name, skillType, _, _, _, _ = GetTradeSkillInfo(i)
        if skillType ~= "header" then
            table.insert(recipes, {
                name = name,
                type = skillType
            })
        end
    end
    
    return recipes
end

local function ExportRecipes(prof)
    local output = "=== " .. prof .. " Recipes ===\n"
    output = output .. "Character: " .. UnitName("player") .. " - " .. GetRealmName() .. "\n"
    output = output .. "Date: " .. date("%Y-%m-%d %H:%M") .. "\n\n"
    
    -- Get learned recipes
    local recipes = GetKnownRecipes(prof)
    
    -- Sort recipes alphabetically
    table.sort(recipes, function(a, b) return a.name < b.name end)
    
    if #recipes > 0 then
        output = output .. "Learned Recipes (" .. #recipes .. "):\n"
        output = output .. string.rep("-", 50) .. "\n"
        for _, recipe in ipairs(recipes) do
            output = output .. recipe.name .. "\n"
        end
    else
        output = output .. "No recipes found. Make sure " .. prof .. " is open.\n"
    end
    
    -- Add custom recipes
    if TradeExporterDB.customRecipes[prof] and #TradeExporterDB.customRecipes[prof] > 0 then
        -- Sort custom recipes alphabetically
        local customSorted = {}
        for _, recipe in ipairs(TradeExporterDB.customRecipes[prof]) do
            table.insert(customSorted, recipe)
        end
        table.sort(customSorted)
        
        output = output .. "\n" .. string.rep("=", 50) .. "\n"
        output = output .. "Custom Recipes (" .. #customSorted .. "):\n"
        output = output .. string.rep("-", 50) .. "\n"
        for _, recipe in ipairs(customSorted) do
            output = output .. recipe .. "\n"
        end
    end
    
    output = output .. "\n" .. string.rep("=", 50) .. "\n"
    output = output .. "Total: " .. #recipes .. " learned"
    if TradeExporterDB.customRecipes[prof] then
        output = output .. " + " .. #TradeExporterDB.customRecipes[prof] .. " custom"
    end
    
    editBox:SetText(output)
    editBox:SetCursorPosition(0)
end

-- Dropdown initialization
local function InitializeDropdown(self, level)
    local info = UIDropDownMenu_CreateInfo()
    for prof in pairs(professions) do
        info.text = prof
        info.func = function()
            UIDropDownMenu_SetText(profDropdown, prof)
            TE.selectedProfession = prof
        end
        UIDropDownMenu_AddButton(info)
    end
end

UIDropDownMenu_Initialize(profDropdown, InitializeDropdown)

-- Export button handler
exportBtn:SetScript("OnClick", function()
    if not TE.selectedProfession then
        print("|cFFFF0000TradeExporter:|r Please select a profession first.")
        return
    end
    
    ExportRecipes(TE.selectedProfession)
end)

-- Add custom recipe dialog
local customDialog = CreateFrame("Frame", "TECustomDialog", UIParent)
customDialog:SetSize(350, 150)
customDialog:SetPoint("CENTER")
customDialog:SetBackdrop({
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
    tile = true, tileSize = 32, edgeSize = 32,
    insets = { left = 11, right = 12, top = 12, bottom = 11 }
})
customDialog:SetMovable(true)
customDialog:EnableMouse(true)
customDialog:RegisterForDrag("LeftButton")
customDialog:SetScript("OnDragStart", customDialog.StartMoving)
customDialog:SetScript("OnDragStop", customDialog.StopMovingOrSizing)
customDialog:Hide()

local customTitle = customDialog:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
customTitle:SetPoint("TOP", 0, -15)
customTitle:SetText("Add Custom Recipe")

local customInput = CreateFrame("EditBox", nil, customDialog, "InputBoxTemplate")
customInput:SetSize(300, 25)
customInput:SetPoint("CENTER", 0, 10)
customInput:SetAutoFocus(true)

local customOk = CreateFrame("Button", nil, customDialog, "UIPanelButtonTemplate")
customOk:SetSize(80, 25)
customOk:SetPoint("BOTTOM", -45, 15)
customOk:SetText("Add")

local customCancel = CreateFrame("Button", nil, customDialog, "UIPanelButtonTemplate")
customCancel:SetSize(80, 25)
customCancel:SetPoint("BOTTOM", 45, 15)
customCancel:SetText("Cancel")

customOk:SetScript("OnClick", function()
    local text = customInput:GetText()
    if text and text ~= "" and TE.selectedProfession then
        TradeExporterDB.customRecipes[TE.selectedProfession] = TradeExporterDB.customRecipes[TE.selectedProfession] or {}
        table.insert(TradeExporterDB.customRecipes[TE.selectedProfession], text)
        print("|cFF00FF00TradeExporter:|r Added custom recipe: " .. text)
        customInput:SetText("")
        customDialog:Hide()
    end
end)

customCancel:SetScript("OnClick", function()
    customInput:SetText("")
    customDialog:Hide()
end)

customInput:SetScript("OnEnterPressed", function()
    customOk:Click()
end)

customInput:SetScript("OnEscapePressed", function()
    customCancel:Click()
end)

addCustomBtn:SetScript("OnClick", function()
    if not TE.selectedProfession then
        print("|cFFFF0000TradeExporter:|r Please select a profession first.")
        return
    end
    customDialog:Show()
    customInput:SetFocus()
end)

-- Slash commands
SLASH_TRADEEXPORTER1 = "/tex"
SLASH_TRADEEXPORTER2 = "/tradeexporter"
SlashCmdList["TRADEEXPORTER"] = function(msg)
    if frame:IsShown() then
        frame:Hide()
    else
        frame:Show()
    end
end

-- Event handling
frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(self, event, addon)
    if addon == addonName then
        print("|cFF00FF00TradeExporter|r loaded. Type /tex to open.")
    end
end)