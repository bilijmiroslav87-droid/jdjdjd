local function makePlayer(name, userId, position)
	local player = new("Player")
	player.Name = name
	player._props.DisplayName = name
	player._props.UserId = userId
	local backpack = new("Backpack")
	backpack.Parent = player
	local gui = new("PlayerGui")
	gui.Parent = player
	local character = new("Model")
	character.Name = name
	character.Parent = workspace
	local humanoid = new("Humanoid")
	humanoid.Health = 100
	humanoid.MaxHealth = 100
	humanoid._props.MoveDirection = v3(0, 0, -1)
	humanoid._props.FloorMaterial = Enum.Material.Air
	humanoid.Parent = character
	for _, partName in { "HumanoidRootPart", "Head" } do
		local part = new("Part")
		part.Name = partName
		part.Position = position
		part.Parent = character
	end
	player._props.Character = character
	player.Parent = Players
	return player, humanoid
end

local me, myHumanoid = makePlayer("Me", 1, v3(0, 20, 0))
local _, enemyHumanoid = makePlayer("Enemy", 2, v3(5, 10, 0))
Players._props.LocalPlayer = me

local RunService = methods.GetService(game, "RunService")
local function frames(count)
	for _ = 1, count do
		clock += 0.1
		RunService.Stepped:Fire(clock, 0.1)
		RunService.Heartbeat:Fire(0.1)
		RunService.RenderStepped:Fire(0.1)
		for index = #delayed, 1, -1 do
			local job = delayed[index]
			if job.at <= clock then
				table.remove(delayed, index)
				protected(job.fn, unpack(job.args))
			end
		end
	end
end

protected(serverMain)
protected(clientMain)
frames(5)
local gui = me.PlayerGui:FindFirstChild("NursultanUnstableFFA")
if not gui then
	print("FAIL: the menu ScreenGui was not created")
end

local clicked = 0
local function click(button)
	if button.Parent then
		clicked += 1
		button.MouseButton1Click:Fire()
		frames(3)
	end
end
local function buttons()
	local out = {}
	for _, item in methods.GetDescendants(gui) do
		if item._class == "TextButton" then table.insert(out, item) end
	end
	return out
end

if gui then
	-- Twice over every button: tabs, switches, settings, themes, quick bar.
	for _ = 1, 2 do
		for _, button in buttons() do
			click(button)
			for _, inner in buttons() do
				if inner.Size.X.Offset == 50 then click(inner) end
			end
		end
	end
	local press = { UserInputType = Enum.UserInputType.MouseButton1, Position = v3(10, 10, 0), KeyCode = Enum.KeyCode.Space }
	for _, button in buttons() do
		button.InputBegan:Fire(press)
		UserInputService.InputChanged:Fire(press)
		UserInputService.InputEnded:Fire(press)
	end
	for _, key in { Enum.KeyCode.RightShift, Enum.KeyCode.R, Enum.KeyCode.R } do
		UserInputService.InputBegan:Fire({ KeyCode = key, UserInputType = Enum.UserInputType.Keyboard }, false)
		UserInputService.JumpRequest:Fire()
		frames(20)
	end
end
frames(30)

-- Server weapons: equipping and activating must damage the other player.
local tool = me.Backpack:FindFirstChild("Sword") or me.Character:FindFirstChild("Sword")
if not tool then
	print("FAIL: server did not give a Sword")
else
	enemyHumanoid.Health = 100
	clock += 5
	tool.Activated:Fire()
	print("sword hit, enemy health", enemyHumanoid.Health)
	if enemyHumanoid.Health >= 100 then print("FAIL: sword did no damage") end
end

print("buttons clicked", clicked)
local count = 0
for message, times in errors do
	count += 1
	if count <= 12 then print("FAIL x" .. times, message) end
end
print("distinct runtime errors", count)
