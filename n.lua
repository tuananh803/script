--[[
	LocalScript -> đặt trong StarterPlayer > StarterPlayerScripts (hoặc StarterGui)
	Chức năng: bảng điều khiển nhập tên trái Permanent -> bấm nút -> hiện rương
	-> chạm màn hình: rương lắc 13 lần / 1.5s -> phóng to + mờ dần -> chớp trắng
	-> cụm chữ trượt từ trên xuống 0.5s, giữ 5s rồi mờ dần.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

---------------------------------------------------------------------
-- CẤU HÌNH (sửa ở đây)
---------------------------------------------------------------------
local CHEST_IMAGE_ID = "rbxassetid://0" -- <<< THAY bằng ID ảnh rương của em (Decal/Image đã upload)
local MONEY_TEXT     = "$280393"
local FRAGMENT_TEXT  = "ƒ4497"

local SHAKE_COUNT    = 13    -- số lần lắc
local SHAKE_TIME     = 1.5   -- giây
local SHAKE_ANGLE    = 10    -- độ nghiêng mỗi bên
local GROW_TIME      = 0.4   -- phóng to + mờ dần
local FLASH_TIME     = 0.12  -- thời gian chớp trắng
local WHITE_HOLD     = 0.5   -- giữ trắng tinh trước khi mờ
local WHITE_FADE     = 1     -- mờ trắng về ban đầu
local SLIDE_TIME     = 0.5   -- chữ trượt xuống
local TEXT_HOLD      = 5     -- giữ chữ
local TEXT_FADE      = 0.5   -- chữ mờ dần

---------------------------------------------------------------------
-- TIỆN ÍCH
---------------------------------------------------------------------
local function escape(s)
	return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local function tween(obj, time, props, style, dir)
	local t = TweenService:Create(obj, TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

local function makeLabel(parent, name, richText, order, size)
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Size = UDim2.new(1, 0, 0, size)
	l.Font = Enum.Font.FredokaOne
	l.TextSize = size - 4
	l.RichText = true
	l.Text = richText
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextStrokeColor3 = Color3.new(0, 0, 0)
	l.TextStrokeTransparency = 0
	l.LayoutOrder = order
	l.Parent = parent
	return l
end

---------------------------------------------------------------------
-- GUI
---------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "UnboxEffectGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

-- Nút bắt chạm toàn màn hình (chỉ bật khi đang hiện rương)
local catcher = Instance.new("TextButton")
catcher.Name = "ClickCatcher"
catcher.Size = UDim2.fromScale(1, 1)
catcher.BackgroundTransparency = 1
catcher.Text = ""
catcher.AutoButtonColor = false
catcher.Visible = false
catcher.ZIndex = 1
catcher.Parent = gui

-- Dòng chữ trên cùng: Redeemed <Season 3 Premium Box>!
local topText = Instance.new("TextLabel")
topText.Name = "RedeemedText"
topText.AnchorPoint = Vector2.new(0.5, 0)
topText.Position = UDim2.new(0.5, 0, 0, 30)
topText.Size = UDim2.new(1, 0, 0, 30)
topText.BackgroundTransparency = 1
topText.Font = Enum.Font.GothamBold
topText.TextSize = 22
topText.RichText = true
topText.TextColor3 = Color3.fromRGB(120, 255, 120)
topText.TextStrokeTransparency = 0.5
topText.Text = 'Redeemed <font color="rgb(255,235,90)">' .. escape("<Season 3 Premium Box>") .. "</font>!"
topText.Visible = false
topText.ZIndex = 3
topText.Parent = gui

-- Rương
local CHEST_SIZE = UDim2.fromOffset(420, 420)
local chest = Instance.new("ImageLabel")
chest.Name = "Chest"
chest.AnchorPoint = Vector2.new(0.5, 0.5)
chest.Position = UDim2.fromScale(0.5, 0.5)
chest.Size = CHEST_SIZE
chest.BackgroundTransparency = 1
chest.Image = CHEST_IMAGE_ID
chest.ScaleType = Enum.ScaleType.Fit
chest.Visible = false
chest.ZIndex = 2
chest.Parent = gui

-- Màn hình trắng
local white = Instance.new("Frame")
white.Name = "WhiteFlash"
white.Size = UDim2.fromScale(1, 1)
white.BackgroundColor3 = Color3.new(1, 1, 1)
white.BackgroundTransparency = 1
white.BorderSizePixel = 0
white.Visible = false
white.ZIndex = 5
white.Parent = gui

-- Cụm chữ kết quả
local FINAL_POS = UDim2.new(0.5, 0, 0, 30)
local START_POS = UDim2.new(0.5, 0, 0, -220)
local result = Instance.new("Frame")
result.Name = "ResultText"
result.AnchorPoint = Vector2.new(0.5, 0)
result.Position = START_POS
result.Size = UDim2.new(1, 0, 0, 150)
result.BackgroundTransparency = 1
result.Visible = false
result.ZIndex = 6
result.Parent = gui

local layout = Instance.new("UIListLayout")
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.Parent = result

local line1 = makeLabel(result, "L1", "💰 Congratulations! You unboxed... 💰", 1, 28)
local line2 = makeLabel(result, "L2", MONEY_TEXT, 2, 28)
local line3 = makeLabel(result, "L3", FRAGMENT_TEXT, 3, 28)
local line4 = makeLabel(result, "L4", "", 4, 28)
line2.TextColor3 = Color3.fromRGB(90, 255, 90)
line3.TextColor3 = Color3.fromRGB(220, 60, 255)
for _, l in ipairs({ line1, line2, line3, line4 }) do l.ZIndex = 6 end

-- Bảng điều khiển
local panel = Instance.new("Frame")
panel.Name = "ControlPanel"
panel.AnchorPoint = Vector2.new(1, 0.5)
panel.Position = UDim2.new(1, -20, 0.5, 0)
panel.Size = UDim2.fromOffset(240, 150)
panel.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
panel.BorderSizePixel = 0
panel.ZIndex = 10
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 30)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.TextColor3 = Color3.new(1, 1, 1)
title.Text = "Bảng điều khiển"
title.ZIndex = 11
title.Parent = panel

local input = Instance.new("TextBox")
input.Name = "FruitInput"
input.Position = UDim2.new(0, 15, 0, 40)
input.Size = UDim2.new(1, -30, 0, 36)
input.BackgroundColor3 = Color3.fromRGB(55, 55, 70)
input.Font = Enum.Font.Gotham
input.TextSize = 15
input.TextColor3 = Color3.new(1, 1, 1)
input.PlaceholderText = "Tên trái (vd: Lightning)"
input.PlaceholderColor3 = Color3.fromRGB(150, 150, 160)
input.Text = "Lightning"
input.ClearTextOnFocus = false
input.ZIndex = 11
input.Parent = panel
Instance.new("UICorner", input).CornerRadius = UDim.new(0, 6)

local button = Instance.new("TextButton")
button.Name = "ShowButton"
button.Position = UDim2.new(0, 15, 0, 92)
button.Size = UDim2.new(1, -30, 0, 40)
button.BackgroundColor3 = Color3.fromRGB(255, 190, 40)
button.Font = Enum.Font.GothamBold
button.TextSize = 16
button.TextColor3 = Color3.fromRGB(30, 30, 30)
button.Text = "Hiện rương"
button.ZIndex = 11
button.Parent = panel
Instance.new("UICorner", button).CornerRadius = UDim.new(0, 6)

---------------------------------------------------------------------
-- LOGIC
---------------------------------------------------------------------
local state = "idle" -- idle | chest | playing

local function fruitDisplayName(raw)
	raw = raw:gsub("^%s+", ""):gsub("%s+$", "")
	if raw == "" then raw = "Lightning" end
	if raw:lower():find("fruit") then
		return "Permanent " .. raw
	end
	return ("Permanent %s-%s Fruit"):format(raw, raw) -- Lightning -> Lightning-Lightning Fruit
end

local function showChest()
	if state ~= "idle" then return end
	state = "chest"

	line4.Text = 'And... <font color="rgb(255,235,90)">'
		.. escape("<" .. fruitDisplayName(input.Text) .. ">") .. "</font>!"

	panel.Visible = false
	chest.Size = CHEST_SIZE
	chest.Rotation = 0
	chest.ImageTransparency = 0
	chest.Visible = true
	topText.TextTransparency = 0
	topText.TextStrokeTransparency = 0.5
	topText.Visible = true
	catcher.Visible = true
end

local function playSequence()
	if state ~= "chest" then return end
	state = "playing"
	catcher.Visible = false

	-- 1) Lắc qua lại SHAKE_COUNT lần trong SHAKE_TIME giây
	local t0 = os.clock()
	while true do
		local t = os.clock() - t0
		if t >= SHAKE_TIME then break end
		chest.Rotation = math.sin(t / SHAKE_TIME * SHAKE_COUNT * 2 * math.pi) * SHAKE_ANGLE
		RunService.RenderStepped:Wait()
	end
	chest.Rotation = 0

	-- 2) Phóng to + mờ dần rồi mất
	tween(chest, GROW_TIME, {
		Size = UDim2.fromOffset(CHEST_SIZE.X.Offset * 2.5, CHEST_SIZE.Y.Offset * 2.5),
		ImageTransparency = 1,
	}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	tween(topText, GROW_TIME, { TextTransparency = 1, TextStrokeTransparency = 1 })
	task.wait(GROW_TIME)
	chest.Visible = false
	topText.Visible = false

	-- 3) Chớp trắng + chữ bắt đầu trượt xuống cùng lúc
	white.BackgroundTransparency = 1
	white.Visible = true
	tween(white, FLASH_TIME, { BackgroundTransparency = 0 })

	result.Position = START_POS
	for _, l in ipairs({ line1, line2, line3, line4 }) do
		l.TextTransparency = 0
		l.TextStrokeTransparency = 0
	end
	result.Visible = true

	local textDone = false
	task.spawn(function()
		tween(result, SLIDE_TIME, { Position = FINAL_POS }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		task.wait(SLIDE_TIME + TEXT_HOLD)
		for _, l in ipairs({ line1, line2, line3, line4 }) do
			tween(l, TEXT_FADE, { TextTransparency = 1, TextStrokeTransparency = 1 })
		end
		task.wait(TEXT_FADE)
		result.Visible = false
		textDone = true
	end)

	-- 4) Giữ trắng tinh rồi mờ về trạng thái ban đầu trong WHITE_FADE giây
	task.wait(FLASH_TIME + WHITE_HOLD)
	tween(white, WHITE_FADE, { BackgroundTransparency = 1 })
	task.wait(WHITE_FADE)
	white.Visible = false

	-- 5) Chờ chữ biến mất hẳn rồi trả bảng điều khiển
	while not textDone do task.wait() end
	panel.Visible = true
	state = "idle"
end

button.Activated:Connect(showChest)
catcher.Activated:Connect(playSequence)
