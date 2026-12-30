--=====================================================================
--  ADMIN CONTROL  |  Roblox (executor Lua)  |  iPhone / Android / PC
--  يدور على أنظمة الإدارة: admin / mt_admin / AdminPanel /
--  AdminGiveItem / GrantAdmin / HD Admin
--  ويعطيك لوحة تطلق منها الريموتات + تعرض البانلات المخفية
--  الاستخدام: شغّله من الإكزكيوتور — اللوحة تفتح لحالها
--=====================================================================

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui        = game:GetService("StarterGui")
local UserInputService  = game:GetService("UserInputService")
local Workspace         = game:GetService("Workspace")

local LP        = Players.LocalPlayer
local playerGui = LP:FindFirstChildOfClass("PlayerGui") or LP:WaitForChild("PlayerGui")

---------------------------------------------------------------
--  1) الكلمات المفتاحية
---------------------------------------------------------------
local KEYWORDS = {
	"mt_admin", "admingiveitem", "adminpanel", "grantadmin", "admincommand",
	"adminremote", "adminscript", "admincmd",
	"hdadmin", "hd_admin", "hd admin",
	"giveadmin", "setadmin", "setrank", "giveitem",
	"admin", "permission", "rank", "command"
}
local STRICT = {
	"mt_admin", "adminpanel", "admingiveitem", "grantadmin",
	"hdadmin", "hd_admin", "hd admin", "admin"
}

local function norm(s) return string.lower(tostring(s)) end

local function matchIn(n, list)
	local best, bl = nil, 0
	for _, k in ipairs(list) do
		if #k > bl and string.find(n, k, 1, true) then
			best, bl = k, #k
		end
	end
	return best
end

---------------------------------------------------------------
--  2) المسح
---------------------------------------------------------------
local seen, found = {}, {}
local MAX_FOUND = 400

local function record(obj, kw)
	if seen[obj] or #found >= MAX_FOUND then return end
	seen[obj] = true
	local okP, path = pcall(function() return obj:GetFullName() end)
	local okC, cls  = pcall(function() return obj.ClassName end)
	table.insert(found, {
		obj  = obj,
		path = okP and path or "?",
		cls  = okC and cls  or "?",
		kw   = kw or "?"
	})
end

local function scanRoot(root, limit, strict)
	if not root then return end
	local okN, nm = pcall(function() return root.Name end)
	if okN and nm then
		local kw = matchIn(norm(nm), strict and STRICT or KEYWORDS)
		if kw then record(root, kw) end
	end
	local okL, list = pcall(function() return root:GetDescendants() end)
	if not okL or not list then return end
	local n = math.min(#list, limit or 60000)
	for i = 1, n do
		local d = list[i]
		local ok2, name = pcall(function() return d.Name end)
		if ok2 and name then
			local kw = matchIn(norm(name), strict and STRICT or KEYWORDS)
			if kw then record(d, kw) end
		end
	end
end

local function scanAll()
	seen, found = {}, {}
	scanRoot(ReplicatedStorage, 60000, false)
	pcall(function() scanRoot(playerGui, 5000, false) end)
	pcall(function() scanRoot(StarterGui, 5000, false) end)
	scanRoot(Workspace, 40000, true)
	pcall(function() scanRoot(Players, 3000, true) end)
end

---------------------------------------------------------------
--  3) أدوات الإطلاق والعرض
---------------------------------------------------------------
local function isRemote(o)
	local c = o.ClassName
	return c == "RemoteEvent" or c == "RemoteFunction"
		or c == "BindableEvent" or c == "BindableFunction"
end

local function fireRemote(o, args)
	local ok, err = pcall(function()
		local c = o.ClassName
		if c == "RemoteEvent" then o:FireServer(table.unpack(args))
		elseif c == "RemoteFunction" then o:InvokeServer(table.unpack(args))
		elseif c == "BindableEvent" then o:Fire(table.unpack(args))
		elseif c == "BindableFunction" then o:Invoke(table.unpack(args)) end
	end)
	return ok, err
end

local function parseArgs(s)
	local out = {}
	if not s then return out end
	for token in string.gmatch(s, "[^,]+") do
		token = string.match(token, "^%s*(.-)%s*$")
		if token ~= "" then
			if token == "me" then table.insert(out, LP)
			elseif token == "true" then table.insert(out, true)
			elseif token == "false" then table.insert(out, false)
			elseif tonumber(token) then table.insert(out, tonumber(token))
			else
				local s2 = string.match(token, '^"(.*)"$') or token
				table.insert(out, s2)
			end
		end
	end
	return out
end

local function forceShow(o)
	local ok, cls = pcall(function() return o.ClassName end)
	if not ok then return false end
	if cls == "ScreenGui" then
		local c = o:Clone()
		c.ResetOnSpawn = false
		c.Enabled = true
		c.Parent = playerGui
		return true
	elseif cls == "Folder" or cls == "Model" then
		local done = false
		for _, d in ipairs(o:GetDescendants()) do
			if d:IsA("ScreenGui") then
				local c = d:Clone()
				c.ResetOnSpawn = false
				c.Enabled = true
				c.Parent = playerGui
				done = true
			end
		end
		return done
	elseif o:IsA("GuiObject") then
		local sg = Instance.new("ScreenGui")
		sg.ResetOnSpawn = false
		sg.Parent = playerGui
		local c = o:Clone()
		c.Visible = true
		c.Parent = sg
		return true
	end
	return false
end

---------------------------------------------------------------
--  4) اللوحة
---------------------------------------------------------------
local function mk(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do
		pcall(function() o[k] = v end)
	end
	if parent then o.Parent = parent end
	return o
end

local gui = mk("ScreenGui", {
	Name = "AdminControlUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling
}, playerGui)

local root = mk("Frame", {
	Size = UDim2.new(0, 380, 0, 520),
	Position = UDim2.new(0, 24, 0, 60),
	BackgroundColor3 = Color3.fromRGB(16, 16, 22),
	BorderSizePixel = 0
}, gui)
mk("UICorner", { CornerRadius = UDim.new(0, 10) }, root)
mk("UIStroke", { Color = Color3.fromRGB(84, 84, 110), Thickness = 1 }, root)

local bar = mk("Frame", {
	Size = UDim2.new(1, 0, 0, 32),
	BackgroundColor3 = Color3.fromRGB(26, 26, 36),
	BorderSizePixel = 0
}, root)
mk("UICorner", { CornerRadius = UDim.new(0, 10) }, bar)

mk("TextLabel", {
	Size = UDim2.new(1, -20, 1, 0),
	Position = UDim2.new(0, 10, 0, 0),
	BackgroundTransparency = 1,
	Text = "ADMIN CONTROL  —  Roblox",
	TextColor3 = Color3.fromRGB(235, 235, 245),
	Font = Enum.Font.GothamBold,
	TextSize = 13,
	TextXAlignment = Enum.TextXAlignment.Left
}, bar)

-- سحب اللوحة
local dragging, dragStart, startPos = false, nil, nil
bar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPos = root.Position
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				dragging = false
			end
		end)
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch) then
		local delta = input.Position - dragStart
		root.Position = UDim2.new(
			startPos.X.Scale, startPos.X.Offset + delta.X,
			startPos.Y.Scale, startPos.Y.Offset + delta.Y
		)
	end
end)

local status = mk("TextLabel", {
	Size = UDim2.new(1, -20, 0, 20),
	Position = UDim2.new(0, 10, 0, 36),
	BackgroundTransparency = 1,
	Text = "جاري المسح...",
	TextColor3 = Color3.fromRGB(150, 220, 160),
	Font = Enum.Font.GothamMedium,
	TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Left
}, root)

local function button(text, x, w, bg, cb)
	local b = mk("TextButton", {
		Size = UDim2.new(0, w, 0, 30),
		Position = UDim2.new(0, x, 0, 62),
		BackgroundColor3 = bg or Color3.fromRGB(46, 46, 62),
		Text = text,
		TextColor3 = Color3.fromRGB(240, 240, 250),
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		AutoButtonColor = true
	}, root)
	mk("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
	if cb then b.MouseButton1Click:Connect(cb) end
	return b
end

local list = mk("ScrollingFrame", {
	Position = UDim2.new(0, 10, 0, 100),
	Size = UDim2.new(1, -20, 1, -190),
	BackgroundColor3 = Color3.fromRGB(10, 10, 15),
	BorderSizePixel = 0,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	ScrollBarThickness = 4,
	ScrollBarImageColor3 = Color3.fromRGB(90, 90, 120)
}, root)
mk("UICorner", { CornerRadius = UDim.new(0, 6) }, list)
mk("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, list)

local payload = mk("TextBox", {
	Position = UDim2.new(0, 10, 1, -86),
	Size = UDim2.new(1, -20, 0, 30),
	BackgroundColor3 = Color3.fromRGB(28, 28, 40),
	Text = "me, all",
	PlaceholderText = "payload  e.g.  me, all, true",
	PlaceholderColor3 = Color3.fromRGB(110, 110, 140),
	TextColor3 = Color3.fromRGB(235, 235, 245),
	Font = Enum.Font.Code,
	TextSize = 13,
	ClearTextOnFocus = false
}, root)
mk("UICorner", { CornerRadius = UDim.new(0, 6) }, payload)

local logLabel = mk("TextLabel", {
	Position = UDim2.new(0, 10, 1, -52),
	Size = UDim2.new(1, -20, 0, 44),
	BackgroundTransparency = 1,
	Text = "",
	TextWrapped = true,
	TextColor3 = Color3.fromRGB(190, 190, 205),
	Font = Enum.Font.Gotham,
	TextSize = 11,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top
}, root)

---------------------------------------------------------------
--  5) منطق اللوحة
---------------------------------------------------------------
local function logMsg(s)
	logLabel.Text = s
	print("[ADMIN-CTRL] " .. s)
end

local PRESETS = {
	{ LP },
	{ LP, "all" },
	{ LP, "all", true },
	{ LP, true },
	{ LP, "admin" },
	{ LP, "admin", true },
	{ LP, "grant" },
	{ LP, "grant", "all" },
	{ LP, "admin", "all" },
	{ LP, 100 },
	{ LP.Name },
	{ LP.Name, "all" },
	{ LP.Name, "admin" },
	{ "grant", LP.Name },
	{ "give", LP.Name, "admin" },
}

local function addRow(c, order)
	local row = mk("Frame", {
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundColor3 = Color3.fromRGB(22, 22, 32),
		BorderSizePixel = 0,
		LayoutOrder = order
	}, list)
	mk("UICorner", { CornerRadius = UDim.new(0, 6) }, row)

	mk("TextLabel", {
		Size = UDim2.new(1, -84, 0, 40),
		Position = UDim2.new(0, 6, 0, 0),
		BackgroundTransparency = 1,
		Text = c.path .. "\n[" .. c.cls .. "]",
		TextColor3 = Color3.fromRGB(220, 220, 235),
		Font = Enum.Font.Code,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd
	}, row)

	local fireBtn = mk("TextButton", {
		Size = UDim2.new(0, 34, 0, 26),
		Position = UDim2.new(1, -78, 0.5, -13),
		BackgroundColor3 = Color3.fromRGB(120, 40, 40),
		Text = "🔥",
		TextSize = 13,
		TextColor3 = Color3.fromRGB(255, 255, 255)
	}, row)
	mk("UICorner", { CornerRadius = UDim.new(0, 6) }, fireBtn)
	fireBtn.MouseButton1Click:Connect(function()
		if not isRemote(c.obj) then
			logMsg("هذا ماهو ريموت: " .. c.obj.Name)
			return
		end
		local ok = fireRemote(c.obj, parseArgs(payload.Text))
		logMsg((ok and "أُطلق: " or "فشل: ") .. c.obj.Name .. "  ←  " .. payload.Text)
	end)

	local showBtn = mk("TextButton", {
		Size = UDim2.new(0, 34, 0, 26),
		Position = UDim2.new(1, -40, 0.5, -13),
		BackgroundColor3 = Color3.fromRGB(40, 70, 110),
		Text = "👁",
		TextSize = 13,
		TextColor3 = Color3.fromRGB(255, 255, 255)
	}, row)
	mk("UICorner", { CornerRadius = UDim.new(0, 6) }, showBtn)
	showBtn.MouseButton1Click:Connect(function()
		local ok = forceShow(c.obj)
		logMsg(ok and ("عرضت: " .. c.obj.Name) or ("ما ينعرض: " .. c.obj.Name))
	end)

	return row
end

local function countRemotes()
	local n = 0
	for _, c in ipairs(found) do
		if isRemote(c.obj) then n = n + 1 end
	end
	return n
end

local function rebuild()
	for _, ch in ipairs(list:GetChildren()) do
		if ch:IsA("Frame") then ch:Destroy() end
	end
	table.sort(found, function(a, b) return a.path < b.path end)
	for i, c in ipairs(found) do addRow(c, i) end
	list.CanvasSize = UDim2.new(0, 0, 0, #found * 44)
	status.Text = ("لقيت %d عنصر — %d ريموت"):format(#found, countRemotes())
end

local function autoTryAll()
	local budget, sent = 400, 0
	for _, c in ipairs(found) do
		if sent >= budget then break end
		if isRemote(c.obj) then
			local nm = norm(c.obj.Name)
			local hit = string.find(nm, "grant", 1, true) or string.find(nm, "admin", 1, true)
				or string.find(nm, "give", 1, true) or string.find(nm, "rank", 1, true)
				or string.find(nm, "permission", 1, true) or string.find(nm, "command", 1, true)
			if hit then
				for _, p in ipairs(PRESETS) do
					fireRemote(c.obj, p)
					sent = sent + 1
					task.wait(0.03)
					if sent >= budget then break end
				end
			end
		end
	end
	logMsg(("AUTO: أطلقت %d طلب على الريموتات"):format(sent))
end

local function showAllPanels()
	local n = 0
	for _, c in ipairs(found) do
		if c.obj:IsA("ScreenGui") or c.obj:IsA("Folder") or c.obj:IsA("GuiObject") then
			if forceShow(c.obj) then n = n + 1 end
		end
	end
	logMsg(("عرضت %d بانل"):format(n))
end

local function hdObjects()
	local out = {}
	for _, c in ipairs(found) do
		local n = norm(c.obj.Name)
		if string.find(n, "hdadmin", 1, true) or string.find(n, "hd_admin", 1, true)
			or string.find(n, "hd admin", 1, true) then
			table.insert(out, c.obj)
		end
	end
	return out
end

local function tryHD()
	local objs = hdObjects()
	if #objs == 0 then
		logMsg("ما لقيت HD Admin في اللعبة (ممكن مو موجود)")
		return
	end
	for _, o in ipairs(objs) do
		print("[HD]", o.ClassName, o:GetFullName())
		if o.ClassName == "ModuleScript" then
			local ok, mod = pcall(require, o)
			if ok and type(mod) == "table" then
				local keys = {}
				for k, v in pairs(mod) do
					table.insert(keys, tostring(k) .. " (" .. typeof(v) .. ")")
				end
				print("[HD] API:", table.concat(keys, ", "))
			else
				print("[HD] require فشل:", mod)
			end
		end
	end
	logMsg("HD Admin: " .. #objs .. " عنصر — التفاصيل بالكونسول")
end

button("🔄 مسح", 10, 74, Color3.fromRGB(46, 46, 62), function()
	scanAll()
	rebuild()
end)
button("💥 AUTO", 90, 74, Color3.fromRGB(110, 42, 42), function()
	autoTryAll()
end)
button("👁️ PANELS", 170, 84, Color3.fromRGB(42, 72, 110), function()
	showAllPanels()
end)
button("📡 HD", 260, 60, Color3.fromRGB(60, 46, 100), function()
	tryHD()
end)

---------------------------------------------------------------
--  6) تشغيل
---------------------------------------------------------------
scanAll()
rebuild()

print("===== ADMIN SCAN =====")
for i, c in ipairs(found) do
	print(i, c.cls, c.path)
end
print("===== END SCAN (" .. #found .. " عنصر) =====")
