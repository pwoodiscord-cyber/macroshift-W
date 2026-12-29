-- Auto Shiftlock no pulo
-- Ao pular, o personagem vira uma vez para a direção da câmera.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer

-- Se o script for executado de novo, remove a versão anterior
if _G.shiftlockJumpCleanup then
	_G.shiftlockJumpCleanup()
end

local enabled = true
local locked = false
local forwardEnabled = true -- toque no W junto com o pulo
local MAX_HOLD = 3 -- segurança: solta o W depois disso
local tapping = false
local jumped = false -- só um toque por pulo
local connections = {}
local stateConnection

local function getHumanoid()
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

-- Aperta (true) ou solta (false) a tecla W
local function sendW(down)
	if keypress and keyrelease then
		if down then keypress(0x57) else keyrelease(0x57) end
	else
		game:GetService("VirtualInputManager"):SendKeyEvent(down, Enum.KeyCode.W, false, game)
	end
end

local function tapW()
	-- não faz nada se você já estiver segurando o W
	if not forwardEnabled or tapping or UserInputService:IsKeyDown(Enum.KeyCode.W) then
		return
	end
	tapping = true
	sendW(true)

	-- segura até o boneco pousar
	local start = os.clock()
	task.wait(0.3) -- tempo para sair do chão
	while os.clock() - start < MAX_HOLD do
		local humanoid = getHumanoid()
		if not humanoid or humanoid.FloorMaterial ~= Enum.Material.Air then
			break
		end
		task.wait()
	end

	sendW(false)
	tapping = false
end

local function onJump()
	if not enabled or locked then
		return
	end

	local humanoid = getHumanoid()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root then
		return
	end

	locked = true
	humanoid.AutoRotate = false

	local look = workspace.CurrentCamera.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z) -- ignora a inclinação da câmera

	if flat.Magnitude > 0.1 then
		root.CFrame = CFrame.lookAt(root.Position, root.Position + flat.Unit)
	end
end

local function onJumpRequest()
	onJump()
	if not jumped then
		jumped = true
		tapW()
	end
end

local function setupCharacter(character)
	locked = false
	jumped = false

	if stateConnection then
		stateConnection:Disconnect()
	end

	local humanoid = character:WaitForChild("Humanoid")
	stateConnection = humanoid.StateChanged:Connect(function(_, newState)
		if newState == Enum.HumanoidStateType.Landed
			or newState == Enum.HumanoidStateType.Running then
			locked = false
			jumped = false
			if enabled then
				humanoid.AutoRotate = true
			end
		end
	end)
end

-- Botão ON/OFF (arrastável, funciona no PC e no celular)
local gui = Instance.new("ScreenGui")
gui.Name = "ShiftlockJumpGui"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local button = Instance.new("TextButton")
button.Size = UDim2.new(0, 110, 0, 40)
button.Position = UDim2.new(0, 100, 0, 100)
button.Text = "Shiftlock: ON"
button.BackgroundColor3 = Color3.new(0, 0.6, 0)
button.TextColor3 = Color3.new(1, 1, 1)
button.Draggable = true
button.Parent = gui

button.MouseButton1Click:Connect(function()
	enabled = not enabled
	button.Text = enabled and "Shiftlock: ON" or "Shiftlock: OFF"
	button.BackgroundColor3 = enabled and Color3.new(0, 0.6, 0) or Color3.new(0.6, 0, 0)

	if not enabled then
		locked = false
		local humanoid = getHumanoid()
		if humanoid then
			humanoid.AutoRotate = true
		end
	end
end)

-- Botão do W
local forwardButton = button:Clone()
forwardButton.Position = UDim2.new(0, 100, 0, 150)
forwardButton.Text = "W segura: ON"
forwardButton.BackgroundColor3 = Color3.new(0, 0.6, 0)
forwardButton.Parent = gui

forwardButton.MouseButton1Click:Connect(function()
	forwardEnabled = not forwardEnabled
	forwardButton.Text = forwardEnabled and "W segura: ON" or "W segura: OFF"
	forwardButton.BackgroundColor3 = forwardEnabled and Color3.new(0, 0.6, 0) or Color3.new(0.6, 0, 0)
end)

table.insert(connections, UserInputService.JumpRequest:Connect(onJumpRequest))
table.insert(connections, player.CharacterAdded:Connect(setupCharacter))

if player.Character then
	setupCharacter(player.Character)
end

_G.shiftlockJumpCleanup = function()
	for _, connection in ipairs(connections) do
		connection:Disconnect()
	end
	if stateConnection then
		stateConnection:Disconnect()
	end
	local humanoid = getHumanoid()
	if humanoid then
		humanoid.AutoRotate = true
	end
	gui:Destroy()
end
