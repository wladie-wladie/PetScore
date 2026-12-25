local _, ns = ...
local L = ns.L
local ROWS, ROW_H, WIDTH = 16, 20, 720
local win, report
local role, offset, all, list = 1, 0, false, {}

local COLS = { { "COL_SCORE", 8, 55 }, { "COL_BEAST", 68, 210 }, { "COL_FAMILY", 283, 115 },
    { "COL_LEVEL", 403, 65 }, { "COL_SPEED", 473, 75 }, { "COL_ZONE", 553, 145 } }

function ns.BeastName(id, beast)
    ns.names = ns.names or {}
    if ns.names[id] then return ns.names[id] end
    -- The client knows the localized name of a creature once it has been asked for it.
    local tip = C_TooltipInfo and ns.read(C_TooltipInfo.GetHyperlink, ("unit:Creature-0-0-0-0-%d-0000000000"):format(id))
    local line = type(tip) == "table" and type(tip.lines) == "table" and tip.lines[1]
    local text = line and line.leftText
    if text and not (issecretvalue and issecretvalue(text)) and type(text) == "string" and text ~= "" then
        ns.names[id] = text
        return text
    end
    return beast[1]
end

function ns.BeastZone(beast)
    local map = ns.BeastMap(beast)
    local info = map and C_Map and ns.read(C_Map.GetMapInfo, map)
    return type(info) == "table" and info.name or "-"
end

local function levels(b) return b[3] == b[4] and tostring(b[3]) or b[3] .. "-" .. b[4] end

function ns.RefreshWindow()
    if not (win and win:IsShown()) then return end
    local level = ns.PlayerLevel()
    list = ns.List(role, level, all)
    offset = math.max(0, math.min(offset, #list - ROWS))
    for i, tab in ipairs(win.tabs) do tab:SetEnabled(i ~= role) end
    local total = 0
    for _ in pairs(ns.beasts) do total = total + 1 end
    win.footer:SetText(L.FOOTER:format(ns.VERSION, ns.DATA_DATE, total, ns.SeenCount()))
    win.empty:SetShown(#list == 0)
    for i, row in ipairs(win.rows) do
        local e = list[offset + i]
        row.entry = e
        row:SetShown(e ~= nil)
        if e then
            local b = e.beast
            local tag = b[6] >= 2 and " |cffc0c0ff(" .. L.RARE .. ")|r" or (b[6] == 1 and " |cffffd100(" .. L.ELITE .. ")|r" or "")
            row.cells[1]:SetText(tostring(e.score))
            local rgb = ns.ScoreColor(e.score)
            row.cells[1]:SetTextColor(rgb[1], rgb[2], rgb[3])
            row.cells[2]:SetText(ns.BeastName(e.id, b) .. tag)
            row.cells[3]:SetText(ns.FamilyName(b[2]))
            row.cells[4]:SetText(levels(b))
            row.cells[5]:SetText(b[5] and L.SEC:format(b[5]) or "?")
            row.cells[6]:SetText(ns.BeastZone(b))
        end
    end
end

local function closeOnEscape(name) tinsert(UISpecialFrames, name) end

local function base(name, width, height, title)
    local f = CreateFrame("Frame", name, UIParent, "BasicFrameTemplateWithInset")
    f:SetSize(width, height)
    f:SetPoint("CENTER")
    f:SetFrameStrata("HIGH")
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    local t = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    t:SetPoint("TOP", 0, -5)
    t:SetText(title)
    closeOnEscape(name)
    f:Hide()
    return f
end

local function text(parent, x, width, font)
    local s = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    s:SetPoint("LEFT", parent, "LEFT", x, 0)
    s:SetWidth(width)
    s:SetJustifyH("LEFT")
    s:SetWordWrap(false)
    return s
end

local function build()
    win = base("PetScoreWindow", WIDTH, 474, L.TITLE)
    win.tabs, win.rows = {}, {}
    for i, key in ipairs(ns.ROLES) do
        local b = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
        b:SetSize(100, 24)
        b:SetPoint("TOPLEFT", 14 + (i - 1) * 106, -34)
        b:SetText(L[key])
        b:SetScript("OnClick", function() role, offset = i, 0; ns.RefreshWindow() end)
        win.tabs[i] = b
    end
    local check = CreateFrame("CheckButton", nil, win, "UICheckButtonTemplate")
    check:SetSize(24, 24)
    check:SetPoint("TOPLEFT", 460, -34)
    check:SetScript("OnClick", function(self) all, offset = self:GetChecked() and true or false, 0; ns.RefreshWindow() end)
    local label = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("LEFT", check, "RIGHT", 4, 0)
    label:SetText(L.ALL_LEVELS)

    local head = CreateFrame("Frame", nil, win)
    head:SetPoint("TOPLEFT", 10, -64)
    head:SetSize(WIDTH - 20, ROW_H)
    for _, c in ipairs(COLS) do text(head, c[2], c[3], "GameFontNormalSmall"):SetText(L[c[1]]) end

    for i = 1, ROWS do
        local row = CreateFrame("Button", nil, win)
        row:SetPoint("TOPLEFT", 10, -64 - i * ROW_H)
        row:SetSize(WIDTH - 20, ROW_H)
        local hl = row:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 1, 1, 0.12)
        row.cells = {}
        for n, c in ipairs(COLS) do row.cells[n] = text(row, c[2], c[3]) end
        row:SetScript("OnEnter", function(self)
            local e = self.entry
            if not e then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(ns.BeastName(e.id, e.beast))
            GameTooltip:AddLine(ns.FamilyName(e.beast[2]) .. ", " .. L.LEVEL:format(levels(e.beast)), 1, 1, 1)
            GameTooltip:Show()
            ns.ShowCard(e.beast[2], e.beast[5], e.beast)
        end)
        row:SetScript("OnLeave", function() ns.HideCard(); GameTooltip:Hide() end)
        win.rows[i] = row
    end
    win.empty = win:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    win.empty:SetPoint("CENTER")
    win.empty:SetText(L.EMPTY)
    local hint = win:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("BOTTOM", 0, 26)
    hint:SetWidth(WIDTH - 40)
    hint:SetText(L.HINT)
    win.footer = win:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    win.footer:SetPoint("BOTTOM", 0, 12)
    win:EnableMouseWheel(true)
    win:SetScript("OnMouseWheel", function(_, d) offset = offset - d * 3; ns.RefreshWindow() end)
    win:SetScript("OnShow", function() ns.RefreshWindow() end)
end

function ns.ToggleWindow()
    if not win then build() end
    win:SetShown(not win:IsShown())
end

function ns.ShowReport(textValue)
    if not report then
        report = base("PetScoreReport", 560, 420, L.DEBUG_TITLE)
        local scroll = CreateFrame("ScrollFrame", nil, report, "UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT", 14, -34)
        scroll:SetPoint("BOTTOMRIGHT", -34, 14)
        local box = CreateFrame("EditBox", nil, scroll)
        box:SetMultiLine(true)
        box:SetAutoFocus(false)
        box:SetFontObject(ChatFontNormal)
        box:SetWidth(500)
        box:SetScript("OnEscapePressed", function() report:Hide() end)
        scroll:SetScrollChild(box)
        report.box = box
    end
    report.box:SetText(textValue)
    report:Show()
    report.box:SetFocus()
    report.box:HighlightText()
end
