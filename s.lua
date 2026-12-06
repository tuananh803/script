--[[
	LocalScript -> đặt trong StarterPlayer > StarterPlayerScripts
	Luồng:
	  Nhập tên trái -> bấm SHOW CHEST -> hiện rương + "Redeemed <Season 3 Premium Box>!"
	  -> chạm màn hình: rương to lên 1 chút -> lắc 13 lần / 1.5s -> phóng to + mờ dần
	  -> chớp trắng (cụm chữ trượt từ trên xuống 0.5s cùng lúc) -> trắng mờ về bình thường trong 1s
	  -> giữ cả 5 dòng -> "Redeemed" trượt ngang ra (0.5s) -> 4 dòng dưới trượt lên chỗ đó (0.5s)
	  -> giữ thêm rồi mờ dần (tổng ~4s tính từ lúc chữ hiện) -> trả về trạng thái ban đầu.
	Giao diện chữ (font, màu, viền, bóng) + bảng điều khiển (kéo được, nút "-" thu nhỏ) lấy từ BuyItem_UI_scaled_demt.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

---------------------------------------------------------------------
-- CẤU HÌNH
---------------------------------------------------------------------
local CHEST_IMAGE_ID = "rbxassetid://104765344881265" -- ảnh rương
-- Ký tự đặc biệt tạo bằng mã (không gõ thẳng) để copy/dán file không bị mất
local DOLLAR     = "\36"        -- $
local BAG_IMAGE_ID = "rbxassetid://96509251191761" -- ảnh túi tiền (thay cho emoji 💰)
local BAG_SCALE  = 1.0   -- cỡ túi tiền so với cỡ chữ
local BAG_GAP    = 0.1   -- khoảng cách từ túi tiền tới chữ (so với cỡ chữ)
local FRAG_SIGN  = "\u{192}"    -- ƒ
local MONEY_MIN, MONEY_MAX = 200000, 300000 -- số tiền random
local FRAG_MIN,  FRAG_MAX  = 2000, 3000     -- số ƒ random

local SHAKE_COUNT = 13
local SHAKE_TIME  = 1.5
local SHAKE_ANGLE = 10
local POP_SCALE   = 1.13 -- rương to lên 1 chút trước khi lắc (1.13 = to hơn 13%)
local POP_TIME    = 0.2  -- thời gian to lên
local GROW_TIME   = 0.3  -- rương phóng to + mờ dần (0.3s)
local WHITE_START = 0.2  -- đến giây 0.2 của lúc phóng to thì bật luôn màn hình trắng (không chờ rương phóng to xong)
local FLASH_TIME  = 0.12
local WHITE_HOLD  = 0.5  -- giữ trắng tinh trước khi mờ
local WHITE_FADE  = 1    -- trắng mờ về ban đầu
local ROW_SLIDE_TIME = 0.35 -- mỗi dòng trượt xuống mất 0.35s
local ROW_STAGGER = 0.12 -- dòng sau trượt trễ hơn dòng trước 0.12s (lần lượt từ trên xuống)
local TEXT_HOLD   = 1    -- giữ cả 5 dòng (Redeemed + 4 dòng) trước khi Redeemed trượt ra
local REDEEMED_OUT_TIME = 0.5 -- Redeemed trượt ngang ra khỏi màn hình
local LINES_UP_DELAY = 0.5  -- chờ Redeemed trượt xong rồi 4 dòng dưới mới trượt lên
local LINES_UP_TIME = 0.5 -- 4 dòng dưới trượt lên chỗ của Redeemed
local LINES_HOLD  = 0.8  -- giữ 4 dòng ở vị trí mới trước khi mờ dần (tổng chữ ≈ 0.71 + 1 + 0.5 + 0.5 + 0.8 + 0.5 = 4s)
local TEXT_FADE   = 0.5  -- chữ mờ dần

-- Style chữ (lấy từ GIFT_STYLE của file BuyItem)
local S = {
	SAMPLE_PLAIN = "Redeemed <PremiumBoxS2>!", -- chữ mẫu (lấy từ ảnh minh họa) để đo cỡ chữ
	FONT = Enum.Font.SourceSansSemibold,
	WHITE = Color3.fromRGB(255, 255, 255),
	YELLOW_HEX = "#FFD81A",       -- vàng
	WHITE_HEX = "#FFFFFF",       -- dấu ! ở cuối luôn màu trắng
	GREEN = Color3.fromRGB(112, 255, 92), -- xanh lá
	PURPLE = Color3.fromRGB(235, 52, 220), -- màu hồng tím cho ƒ (lấy từ ảnh minh họa)
	POS_Y = 0.228,               -- tâm dòng "Redeemed": 22.8% chiều cao màn hình (đo từ ảnh 3)
	WIDTH_RATIO = 0.899,         -- bề rộng chữ mẫu / chiều cao màn hình (647 / 720 trên ảnh minh họa)
	SIZE_SCALE = 1,
	MAX_WIDTH_RATIO = 0.96,
	LINE_H_RATIO = 0.0917,       -- khoảng cách giữa 2 dòng / chiều cao màn hình (66 / 720 trên ảnh minh họa)
	OUTLINE_THICKNESS = 0.5,     -- giống file BuyItem (viền mảnh)
	OUTLINE_COLOR = Color3.fromRGB(45, 45, 45),
	OUTLINE_TRANSPARENCY = 0.5,
	SHADOW_Y = 0.0016,
	SHADOW_COLOR = Color3.fromRGB(45, 45, 45),
	SHADOW_TRANSPARENCY = 0.3,
}

-- Màu bảng điều khiển (lấy từ file BuyItem)
local panelColors = {
	panel = Color3.fromRGB(16, 22, 34),
	edge = Color3.fromRGB(58, 140, 255),
	white = Color3.fromRGB(236, 240, 248),
	button = Color3.fromRGB(40, 122, 232),
}

---------------------------------------------------------------------
-- HÀM PHỤ
---------------------------------------------------------------------
local function create(className, props, children)
	local inst = Instance.new(className)
	local parent = props.Parent
	for key, value in pairs(props) do
		if key ~= "Parent" then inst[key] = value end
	end
	for _, child in ipairs(children or {}) do child.Parent = inst end
	inst.Parent = parent
	return inst
end

local function corner(radius)
	return create("UICorner", { CornerRadius = radius })
end

local function escapeRich(text)
	text = text:gsub("&", "&amp;")
	text = text:gsub("<", "&lt;")
	text = text:gsub(">", "&gt;")
	return text
end

local function tween(obj, time, props, style, dir)
	local t = TweenService:Create(obj, TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

local function toAsset(id)
	id = tostring(id or "")
	if id:match("^%d+$") then return "rbxassetid://" .. id end
	return id
end

local function fruitDisplayName(raw)
	raw = raw:gsub("^%s+", ""):gsub("%s+$", "")
	if raw == "" then raw = "Lightning" end
	if raw:lower():find("fruit") then
		if raw:lower():find("^permanent") then return raw end
		return "Permanent " .. raw
	end
	return ("Permanent %s-%s Fruit"):format(raw, raw) -- Lightning -> Permanent Lightning-Lightning Fruit
end

---------------------------------------------------------------------
-- GUI HIỆU ỨNG
---------------------------------------------------------------------
local gui = create("ScreenGui", {
	Name = "UnboxEffectGui",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 1000,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = playerGui,
})

local catcher = create("TextButton", {
	Name = "ClickCatcher",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Text = "",
	AutoButtonColor = false,
	Visible = false,
	ZIndex = 1,
	Parent = gui,
})

-- Rương (ảnh) - giữ tỉ lệ vuông, cỡ theo màn hình
local CHEST_SIZE = UDim2.fromScale(0.80, 0.80)
local chest = create("ImageLabel", {
	Name = "Chest",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.565),
	Size = CHEST_SIZE,
	BackgroundTransparency = 1,
	Image = toAsset(CHEST_IMAGE_ID),
	ScaleType = Enum.ScaleType.Fit,
	Visible = false,
	ZIndex = 2,
	Parent = gui,
}, {
	create("UIAspectRatioConstraint", { AspectRatio = 1, AspectType = Enum.AspectType.FitWithinMaxSize }),
})
if CHEST_IMAGE_ID == "" then -- ô tạm để test khi chưa có ảnh
	chest.BackgroundTransparency = 0
	chest.BackgroundColor3 = Color3.fromRGB(230, 170, 40)
	corner(UDim.new(0.12, 0)).Parent = chest
end

-- Màn hình trắng (nằm dưới chữ)
local white = create("Frame", {
	Name = "WhiteFlash",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 5,
	Parent = gui,
})

-- Layout chữ (đổi theo kích thước màn hình)
local layout = { size = 24, lineH = 28, shadowDy = 1 }

-- 2 nhóm chữ: staticGroup (Redeemed, đứng yên) và resultGroup (4 dòng, trượt từ trên xuống)
local staticGroup = create("Frame", {
	Name = "RedeemedGroup",
	BackgroundTransparency = 1,
	Size = UDim2.new(1, 0, 0, 30),
	Position = UDim2.new(0, 0, S.POS_Y, 0),
	Visible = false,
	ZIndex = 6,
	Parent = gui,
})
local resultGroup = create("Frame", {
	Name = "ResultGroup",
	BackgroundTransparency = 1,
	Size = UDim2.new(1, 0, 0, 120),
	Position = UDim2.new(0, 0, 0, -200),
	Visible = false,
	ZIndex = 6,
	Parent = gui,
})

local allLines = {} -- mỗi phần tử: { shadow, main, stroke, index }

local function makeLabel(parent, plain, rich, color, z)
	return create("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5), -- neo giữa chữ, giống file BuyItem
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0),
		Font = S.FONT,
		RichText = rich,
		Text = plain,
		TextColor3 = color,
		TextTransparency = 1,
		ZIndex = z,
		Parent = parent,
	})
end

-- mỗi dòng = label bóng (dưới) + label chính (trên) + viền UIStroke, giống file BuyItem
local function newLine(group, index, shadowPlain, richText, color)
	local main = makeLabel(group, richText, true, color, 2)
	local stroke = create("UIStroke", {
		Color = S.OUTLINE_COLOR,
		Thickness = S.OUTLINE_THICKNESS,
		Transparency = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
		LineJoinMode = Enum.LineJoinMode.Round,
		Parent = main,
	})
	local shadow = makeLabel(group, shadowPlain, false, S.SHADOW_COLOR, 1)
	local ln = { shadow = shadow, main = main, stroke = stroke, index = index }
	table.insert(allLines, ln)
	return ln
end

local redeemedLine = newLine(
	staticGroup, 1,
	"Redeemed <Season 3 Premium Box>!",
	('Redeemed <font color="%s">&lt;Season 3 Premium Box&gt;</font><font color="%s">!</font>'):format(S.YELLOW_HEX, S.WHITE_HEX),
	S.GREEN
)
local line1 = newLine(resultGroup, 1, "Congratulations! You unboxed...", "Congratulations! You unboxed...", S.WHITE)

-- 2 túi tiền (ảnh) hai bên dòng 1. Đặt cạnh label chữ (không đặt trong label) để không làm lệch chữ.
-- Vị trí tính theo bề rộng chữ đã đo: tâm túi cách tâm chữ layout.bagDx.
local function iconPos(side, y)
	local dx = layout.bagDx or 0
	return UDim2.new(0.5, side == "left" and -dx or dx, 0, y)
end
local function makeBag()
	return create("ImageLabel", {
		BackgroundTransparency = 1,
		Image = toAsset(BAG_IMAGE_ID),
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		ImageTransparency = 1,
		Size = UDim2.fromOffset(24, 24),
		ZIndex = 2,
		Parent = resultGroup,
	})
end
line1.icons = { left = makeBag(), right = makeBag() }

local line2 = newLine(resultGroup, 2, tostring(MONEY_MIN), tostring(MONEY_MIN), S.GREEN)

-- Ký tự "$" TỰ VẼ: chữ S cong (nối từ nhiều đoạn nhỏ bo tròn) + 2 gạch ngắn ở đỉnh/đáy, liền 1 khối.
-- Vẽ bằng Frame nên chỉnh được riêng chiều rộng / chiều cao / độ dày nét (xem hằng số trong layoutDollar).
local DOLLAR_STEPS = 10 -- số đoạn mỗi nửa chữ S (nhiều hơn = mượt hơn)

-- Thông số hình dạng $ (tính theo cỡ chữ "size")
local DOLLAR_SHAPE = {
	WIDTH  = 0.36,  -- bề rộng chữ S  (giảm = hẹp hơn)
	HEIGHT = 0.65,  -- chiều cao chữ S (giữ nguyên như bản trước)
	STROKE = 0.075, -- độ dày nét chữ S (giảm = nét mảnh hơn)
	BAR_W  = 0.055, -- độ dày 2 gạch ngắn
	STUB   = 0.06,  -- gạch nhô ra khỏi đỉnh/đáy chữ S
	GAP    = 0.045, -- khoảng cách giữa $ và số
	DY     = 0.022, -- dịch cả $ xuống (+) / lên (-) cho khớp chữ số
}

local function dollarWidth(sz)
	return math.round(sz * DOLLAR_SHAPE.WIDTH) + math.round(sz * DOLLAR_SHAPE.GAP)
end

local function makeDollar(ln)
	local function mkBox(parent)
		return create("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0.5),
			Size = UDim2.fromOffset(10, 20),
			Position = UDim2.new(0, 0, 0.5, 0),
			Parent = parent,
		})
	end
	local function mkParts(box, color, z)
		local parts = {}
		for i = 1, DOLLAR_STEPS * 2 + 2 do
			parts[i] = create("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundColor3 = color,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ZIndex = z,
				Parent = box,
			}, { create("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
		end
		return parts
	end
	local mainBox, shadowBox = mkBox(ln.main), mkBox(ln.shadow)
	ln.dollar = {
		mainBox = mainBox,
		shadowBox = shadowBox,
		outline = mkParts(mainBox, S.OUTLINE_COLOR, 1),
		fill = mkParts(mainBox, S.GREEN, 2),
		shadow = mkParts(shadowBox, S.SHADOW_COLOR, 1),
	}
end

local function layoutDollar(d, size)
	local OW = size * DOLLAR_SHAPE.WIDTH
	local OH = size * DOLLAR_SHAPE.HEIGHT
	local T = math.max(2, size * DOLLAR_SHAPE.STROKE)
	local BW = math.max(2, size * DOLLAR_SHAPE.BAR_W)
	local o = math.max(1, size * 0.025) -- độ dày viền
	local gap = math.round(size * DOLLAR_SHAPE.GAP)

	local a = (OW - T) / 2   -- bán kính ngang đường tâm
	local b = (OH - T) / 4   -- bán kính dọc mỗi nửa chữ S

	-- điểm trên đường tâm chữ S: nửa trên (φ -30° -> -270°), nửa dưới (φ -90° -> 150°)
	local n = DOLLAR_STEPS
	local top, bot = {}, {}
	for i = 0, n do
		local f1 = math.rad(-30 - 240 * i / n)
		top[i + 1] = Vector2.new(a * math.cos(f1), -b + b * math.sin(f1))
		local f2 = math.rad(-90 + 240 * i / n)
		bot[i + 1] = Vector2.new(a * math.cos(f2), b + b * math.sin(f2))
	end
	local segs = {} -- { điểm1, điểm2, độ dày }
	for i = 1, n do segs[#segs + 1] = { top[i], top[i + 1], T } end
	for i = 1, n do segs[#segs + 1] = { bot[i], bot[i + 1], T } end
	-- 2 gạch ngắn: nằm ở đỉnh / đáy đường tâm, nhô ra ngoài STUB
	segs[#segs + 1] = { Vector2.new(0, -2 * b - T / 2 - size * DOLLAR_SHAPE.STUB), Vector2.new(0, -2 * b), BW }
	segs[#segs + 1] = { Vector2.new(0, 2 * b), Vector2.new(0, 2 * b + T / 2 + size * DOLLAR_SHAPE.STUB), BW }

	local cx, cy = OW / 2, OH / 2
	local function place(parts, extra)
		for i, sg in ipairs(segs) do
			local dv = sg[2] - sg[1]
			local mid = (sg[1] + sg[2]) / 2
			local thick = sg[3] + extra
			local f = parts[i]
			f.Size = UDim2.fromOffset(math.max(1, math.round(dv.Magnitude + thick)), math.max(1, math.round(thick)))
			f.Position = UDim2.fromOffset(math.round(cx + mid.X), math.round(cy + mid.Y))
			if math.abs(dv.X) < 1e-4 then
				f.Rotation = 90
			else
				f.Rotation = math.deg(math.atan(dv.Y / dv.X))
			end
		end
	end
	place(d.outline, 2 * o)
	place(d.fill, 0)
	place(d.shadow, 0)

	local boxPos = UDim2.new(0, -gap, 0.5, math.round(size * DOLLAR_SHAPE.DY))
	d.mainBox.Size = UDim2.fromOffset(OW, OH)
	d.shadowBox.Size = UDim2.fromOffset(OW, OH)
	d.mainBox.Position = boxPos
	d.shadowBox.Position = boxPos
	return math.round(OW) + gap
end

makeDollar(line2)
local line3 = newLine(resultGroup, 3, FRAG_SIGN .. FRAG_MIN, FRAG_SIGN .. FRAG_MIN, S.PURPLE)
local line4 = newLine(resultGroup, 4, "And... <Permanent Fruit>!", "", S.WHITE)

local resultLines = { line1, line2, line3, line4 }
local staticLines = { redeemedLine }

local function measure(text, size)
	return TextService:GetTextSize(text, size, S.FONT, Vector2.new(1e5, 1e5)).X
end

local function applyLayout()
	local camera = workspace.CurrentCamera
	if not camera then return end
	local vp = camera.ViewportSize
	if vp.X <= 0 or vp.Y <= 0 then return end

	-- cỡ chữ: đo bằng chữ mẫu y như file BuyItem
	local targetW = math.min(S.WIDTH_RATIO * vp.Y, vp.X * S.MAX_WIDTH_RATIO)
	local size, best = 1, math.huge
	for s = 1, 100 do
		local d = math.abs(measure(S.SAMPLE_PLAIN, s) - targetW)
		if d < best then size, best = s, d end
	end
	size = math.min(100, math.round(size * S.SIZE_SCALE))
	local baseSize = size

	-- dòng dài hơn màn hình (tên trái dài) thì thu nhỏ cả khối chữ vừa đủ
	local maxW = vp.X * S.MAX_WIDTH_RATIO
	local function widest(sz)
		local w = 0
		for _, ln in ipairs(allLines) do
			local lw = measure(ln.shadow.Text, sz)
			if ln.icons then lw = lw + 2 * math.round(sz * (BAG_SCALE + BAG_GAP)) end
			if ln.dollar then lw = lw + dollarWidth(sz) end
			w = math.max(w, lw)
		end
		return w
	end
	while size > 1 and widest(size) > maxW do
		size = size - 1
	end

	layout.size = size
	layout.lineH = math.round(vp.Y * S.LINE_H_RATIO * size / baseSize)
	layout.shadowDy = math.max(1, math.round(vp.Y * S.SHADOW_Y))

	for _, ln in ipairs(allLines) do
		ln.main.TextSize = size
		ln.shadow.TextSize = size
		local y = (ln.index - 1) * layout.lineH
		if ln.dollar then
			ln.xOff = math.round(layoutDollar(ln.dollar, size) / 2)
		end
		local xo = ln.xOff or 0
		ln.main.Position = UDim2.new(0.5, xo, 0, y)
		ln.shadow.Position = UDim2.new(0.5, xo, 0, y + layout.shadowDy)
		if ln.icons then
			local bagSize = math.round(size * BAG_SCALE)
			layout.bagDx = math.round(measure(ln.shadow.Text, size) / 2 + size * BAG_GAP + bagSize / 2)
			ln.icons.left.Size = UDim2.fromOffset(bagSize, bagSize)
			ln.icons.right.Size = UDim2.fromOffset(bagSize, bagSize)
			ln.icons.left.Position = iconPos("left", y)
			ln.icons.right.Position = iconPos("right", y)
		end
	end
	staticGroup.Size = UDim2.new(1, 0, 0, layout.lineH)
	resultGroup.Size = UDim2.new(1, 0, 0, layout.lineH * 4)
end

local function hookCamera()
	local camera = workspace.CurrentCamera
	if camera then camera:GetPropertyChangedSignal("ViewportSize"):Connect(applyLayout) end
end
hookCamera()
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	hookCamera()
	applyLayout()
end)
applyLayout()

local function setLinesVisible(lines, visible)
	for _, ln in ipairs(lines) do
		ln.main.TextTransparency = visible and 0 or 1
		ln.shadow.TextTransparency = visible and S.SHADOW_TRANSPARENCY or 1
		ln.stroke.Transparency = visible and S.OUTLINE_TRANSPARENCY or 1
		if ln.icons then
			for _, icon in pairs(ln.icons) do icon.ImageTransparency = visible and 0 or 1 end
		end
		if ln.dollar then
			local d = ln.dollar
			for _, f in ipairs(d.fill) do f.BackgroundTransparency = visible and 0 or 1 end
			for _, f in ipairs(d.outline) do f.BackgroundTransparency = visible and S.OUTLINE_TRANSPARENCY or 1 end
			for _, f in ipairs(d.shadow) do f.BackgroundTransparency = visible and S.SHADOW_TRANSPARENCY or 1 end
		end
	end
end

local function fadeLines(lines, time)
	for _, ln in ipairs(lines) do
		tween(ln.main, time, { TextTransparency = 1 })
		tween(ln.shadow, time, { TextTransparency = 1 })
		tween(ln.stroke, time, { Transparency = 1 })
		if ln.icons then
			for _, icon in pairs(ln.icons) do tween(icon, time, { ImageTransparency = 1 }) end
		end
		if ln.dollar then
			local d = ln.dollar
			for _, group in ipairs({ d.fill, d.outline, d.shadow }) do
				for _, f in ipairs(group) do tween(f, time, { BackgroundTransparency = 1 }) end
			end
		end
	end
end

---------------------------------------------------------------------
-- BẢNG ĐIỀU KHIỂN (lấy từ file BuyItem, đổi chức năng)
---------------------------------------------------------------------
local controlGui = Instance.new("ScreenGui")
controlGui.Name = "UnboxControl"
controlGui.ResetOnSpawn = false
controlGui.DisplayOrder = 900
controlGui.IgnoreGuiInset = true
controlGui.Parent = playerGui

local controlMain = Instance.new("Frame")
controlMain.Name = "FruitPanel"
controlMain.Size = UDim2.fromOffset(220, 110)
controlMain.Position = UDim2.new(1, -240, 0, 60)
controlMain.BackgroundColor3 = panelColors.panel
controlMain.BackgroundTransparency = 0.1
controlMain.BorderSizePixel = 0
controlMain.Active = true
controlMain.Draggable = true
controlMain.Parent = controlGui
corner(UDim.new(0, 10)).Parent = controlMain
local panelStroke = Instance.new("UIStroke")
panelStroke.Color = panelColors.edge
panelStroke.Thickness = 2
panelStroke.Parent = controlMain

local controlTitle = Instance.new("TextLabel")
controlTitle.Size = UDim2.new(1, 0, 0, 30)
controlTitle.BackgroundTransparency = 1
controlTitle.Text = "PERMANENT FRUIT"
controlTitle.Font = Enum.Font.GothamBold
controlTitle.TextColor3 = panelColors.edge
controlTitle.TextSize = 12
controlTitle.Parent = controlMain

local fruitBox = Instance.new("TextBox")
fruitBox.Size = UDim2.new(1, -20, 0, 30)
fruitBox.Position = UDim2.fromOffset(10, 32)
fruitBox.BackgroundColor3 = Color3.fromRGB(10, 15, 25)
fruitBox.TextColor3 = panelColors.white
fruitBox.Font = Enum.Font.Gotham
fruitBox.TextSize = 14
fruitBox.PlaceholderText = "Nhập tên trái..."
fruitBox.Text = "Lightning"
fruitBox.ClearTextOnFocus = false
fruitBox.Parent = controlMain
corner(UDim.new(0, 6)).Parent = fruitBox
local boxStroke = Instance.new("UIStroke")
boxStroke.Color = Color3.fromRGB(40, 50, 70)
boxStroke.Thickness = 1
boxStroke.Parent = fruitBox

local showButton = Instance.new("TextButton")
showButton.Size = UDim2.new(1, -20, 0, 30)
showButton.Position = UDim2.fromOffset(10, 70)
showButton.BackgroundColor3 = panelColors.button
showButton.Text = "SHOW CHEST"
showButton.Font = Enum.Font.GothamBold
showButton.TextSize = 14
showButton.TextColor3 = panelColors.white
showButton.Parent = controlMain
corner(UDim.new(0, 6)).Parent = showButton

-- Thu nhỏ: chỉ còn dấu "-" (giống file BuyItem)
local miniButton = Instance.new("TextButton")
miniButton.Name = "MiniButton"
miniButton.Size = UDim2.fromOffset(24, 24)
miniButton.Position = UDim2.new(
	controlMain.Position.X.Scale, controlMain.Position.X.Offset + 192,
	controlMain.Position.Y.Scale, controlMain.Position.Y.Offset + 3
)
miniButton.BackgroundTransparency = 1
miniButton.BorderSizePixel = 0
miniButton.Text = "-"
miniButton.Font = Enum.Font.Gotham
miniButton.TextSize = 23
miniButton.TextColor3 = Color3.fromRGB(255, 255, 255)
miniButton.TextStrokeTransparency = 1
miniButton.AutoButtonColor = false
miniButton.Active = true
miniButton.Selectable = false
miniButton.Visible = false
miniButton.Parent = controlGui

local isMinimized = false
local dragging, dragInput, dragStart, startPosition, wasDragged = false, nil, nil, nil, false

miniButton.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		wasDragged = false
		dragStart = input.Position
		startPosition = miniButton.Position
		if input.UserInputType == Enum.UserInputType.Touch then dragInput = input end
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				dragging = false
				dragInput = nil
			end
		end)
	end
end)

miniButton.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement then dragInput = input end
end)

UserInputService.InputChanged:Connect(function(input)
	if not dragging or input ~= dragInput then return end
	local delta = input.Position - dragStart
	if math.abs(delta.X) > 3 or math.abs(delta.Y) > 3 then wasDragged = true end
	miniButton.Position = UDim2.new(
		startPosition.X.Scale, startPosition.X.Offset + delta.X,
		startPosition.Y.Scale, startPosition.Y.Offset + delta.Y
	)
end)

local hideButton = Instance.new("TextButton")
hideButton.Name = "HideButton"
hideButton.Size = UDim2.fromOffset(24, 24)
hideButton.Position = UDim2.new(1, -28, 0, 3)
hideButton.BackgroundTransparency = 1
hideButton.BorderSizePixel = 0
hideButton.Text = "-"
hideButton.Font = Enum.Font.Gotham
hideButton.TextSize = 20
hideButton.TextColor3 = panelColors.white
hideButton.TextStrokeTransparency = 1
hideButton.AutoButtonColor = false
hideButton.Parent = controlMain

local function toggleMinimize()
	if isMinimized then
		controlMain.Position = UDim2.new(
			miniButton.Position.X.Scale, miniButton.Position.X.Offset - 192,
			miniButton.Position.Y.Scale, miniButton.Position.Y.Offset - 3
		)
		miniButton.Visible = false
		controlMain.Visible = true
		isMinimized = false
	else
		miniButton.Position = UDim2.new(
			controlMain.Position.X.Scale, controlMain.Position.X.Offset + 192,
			controlMain.Position.Y.Scale, controlMain.Position.Y.Offset + 3
		)
		controlMain.Visible = false
		miniButton.Visible = true
		isMinimized = true
	end
end

miniButton.Activated:Connect(function()
	if not wasDragged then toggleMinimize() end
end)
hideButton.Activated:Connect(toggleMinimize)

---------------------------------------------------------------------
-- LOGIC
---------------------------------------------------------------------
local state = "idle" -- idle | chest | playing

local function showChest()
	if state ~= "idle" then return end
	state = "chest"

	-- dòng 4: And... <Permanent X-X Fruit>!
	local name = fruitDisplayName(fruitBox.Text)
	line4.shadow.Text = ("And... <%s>!"):format(name)
	line4.main.Text = ('And... <font color="%s">&lt;%s&gt;</font>!'):format(S.YELLOW_HEX, escapeRich(name))
	-- số tiền và số ƒ random mỗi lần
	local money = tostring(math.random(MONEY_MIN, MONEY_MAX))
	local frag = FRAG_SIGN .. math.random(FRAG_MIN, FRAG_MAX)
	line2.shadow.Text, line2.main.Text = money, money
	line3.shadow.Text, line3.main.Text = frag, frag
	applyLayout()

	controlGui.Enabled = false -- ẩn bảng điều khiển trong lúc chạy hiệu ứng

	chest.Size = CHEST_SIZE
	chest.Rotation = 0
	chest.ImageTransparency = 0
	chest.BackgroundTransparency = (CHEST_IMAGE_ID == "") and 0 or 1
	chest.Visible = true

	setLinesVisible(staticLines, true)
	staticGroup.Position = UDim2.new(0, 0, S.POS_Y, 0)
	staticGroup.Visible = true
	catcher.Visible = true
end

local function playSequence()
	if state ~= "chest" then return end
	state = "playing"
	catcher.Visible = false

	-- 0) Rương to lên 1 chút
	tween(chest, POP_TIME, { Size = UDim2.fromScale(CHEST_SIZE.X.Scale * POP_SCALE, CHEST_SIZE.Y.Scale * POP_SCALE) })
	task.wait(POP_TIME)

	-- 1) Lắc SHAKE_COUNT lần trong SHAKE_TIME giây
	local t0 = os.clock()
	while true do
		local t = os.clock() - t0
		if t >= SHAKE_TIME then break end
		chest.Rotation = math.sin(t / SHAKE_TIME * SHAKE_COUNT * 2 * math.pi) * SHAKE_ANGLE
		RunService.RenderStepped:Wait()
	end
	chest.Rotation = 0

	-- 2) Phóng to + mờ dần rồi mất
	local big = UDim2.fromScale(CHEST_SIZE.X.Scale * 2.5, CHEST_SIZE.Y.Scale * 2.5)
	tween(chest, GROW_TIME, { Size = big, ImageTransparency = 1, BackgroundTransparency = 1 },
		Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	-- rương vẫn phóng to tiếp; hết GROW_TIME thì ẩn (lúc đó đã bị màn hình trắng phủ lên)
	task.delay(GROW_TIME, function()
		chest.Visible = false
	end)
	task.wait(math.min(WHITE_START, GROW_TIME))

	-- 3) Chớp trắng + cụm chữ bắt đầu trượt xuống cùng lúc
	white.BackgroundTransparency = 1
	white.Visible = true
	tween(white, FLASH_TIME, { BackgroundTransparency = 0 })

	local finalY = UDim2.new(0, 0, S.POS_Y, layout.lineH) -- ngay dưới dòng Redeemed
	resultGroup.Position = finalY

	-- mỗi dòng đứng sẵn phía trên mép màn hình, rồi trượt xuống lần lượt từ trên xuống
	local cam = workspace.CurrentCamera
	local vpY = cam and cam.ViewportSize.Y or 720
	local startOff = -(vpY * S.POS_Y + layout.lineH) - layout.lineH
	for _, ln in ipairs(resultLines) do
		ln.main.Position = UDim2.new(0.5, ln.xOff or 0, 0, startOff)
		ln.shadow.Position = UDim2.new(0.5, ln.xOff or 0, 0, startOff + layout.shadowDy)
		if ln.icons then
			ln.icons.left.Position = iconPos("left", startOff)
			ln.icons.right.Position = iconPos("right", startOff)
		end
	end
	setLinesVisible(resultLines, true)
	resultGroup.Visible = true

	local slideTotal = ROW_SLIDE_TIME + (#resultLines - 1) * ROW_STAGGER
	local textDone = false
	task.spawn(function()
		for i, ln in ipairs(resultLines) do
			task.delay((i - 1) * ROW_STAGGER, function()
				local y = (ln.index - 1) * layout.lineH
				tween(ln.main, ROW_SLIDE_TIME, { Position = UDim2.new(0.5, ln.xOff or 0, 0, y) })
				tween(ln.shadow, ROW_SLIDE_TIME, { Position = UDim2.new(0.5, ln.xOff or 0, 0, y + layout.shadowDy) })
				if ln.icons then
					tween(ln.icons.left, ROW_SLIDE_TIME, { Position = iconPos("left", y) })
					tween(ln.icons.right, ROW_SLIDE_TIME, { Position = iconPos("right", y) })
				end
			end)
		end
		task.wait(slideTotal + TEXT_HOLD)

		-- "Redeemed" trượt sang ngang (bên phải) + mờ dần
		tween(staticGroup, REDEEMED_OUT_TIME, { Position = UDim2.new(1, 0, S.POS_Y, 0) },
			Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		fadeLines(staticLines, REDEEMED_OUT_TIME)
		task.wait(LINES_UP_DELAY)

		-- 4 dòng dưới trượt lên vào chỗ của Redeemed
		tween(resultGroup, LINES_UP_TIME, { Position = UDim2.new(0, 0, S.POS_Y, 0) })
		task.wait(LINES_UP_TIME + LINES_HOLD)

		-- rồi mới biến mất
		fadeLines(resultLines, TEXT_FADE)
		task.wait(TEXT_FADE)
		resultGroup.Visible = false
		staticGroup.Visible = false
		textDone = true
	end)

	-- 4) Giữ trắng tinh rồi mờ về ban đầu trong WHITE_FADE giây
	task.wait(FLASH_TIME + WHITE_HOLD)
	tween(white, WHITE_FADE, { BackgroundTransparency = 1 })
	task.wait(WHITE_FADE)
	white.Visible = false

	-- 5) Chờ chữ biến mất hẳn rồi trả bảng điều khiển
	while not textDone do task.wait() end
	controlGui.Enabled = true
	state = "idle"
end

showButton.Activated:Connect(showChest)
catcher.Activated:Connect(playSequence)
