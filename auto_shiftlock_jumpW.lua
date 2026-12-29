-- Auto Shiftlock no pulo
-- Ao pular, o personagem vira uma vez para a direção da câmera.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer

-- Se o script for executado de novo, remove a versão anterior
if _G.shiftlockJumpCleanup then
	_G.shiftlockJumpCleanup()
end

game:GetService("RunService"):UnbindFromRenderStep("ShiftlockJumpForward")

local enabled = true
local locked = false
local forwardEnabled = false -- opção "W no pulo"
local walkingForward = false
local pressId = 0

-- Aperta/solta a tecla W de verdade
local function sendW(down)
	if down and keypress then
		keypress(0x57)
	elseif not down and keyrelease then
		keyrelease(0x57)
	else
		game:GetService("VirtualInputManager"):SendKeyEvent(down, Enum.KeyCode.W, false, game)
	end
end

local function releaseW()
	if walkingForward then
		walkingForward = false
		sendW(false)
	end
end
local connections = {}
local stateConnection

local function getHumanoid()
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

local function onJump()
	if forwardEnabled and not walkingForward then
		walkingForward = true
		sendW(true)
		pressId += 1
		local id = pressId
		task.delay(1.5, function() -- segurança: nunca deixa o W preso
			if id == pressId then
				releaseW()
			end
		end)
	end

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

local function setupCharacter(character)
	locked = false
	releaseW()

	if stateConnection then
		stateConnection:Disconnect()
	end

	local humanoid = character:WaitForChild("Humanoid")
	stateConnection = humanoid.StateChanged:Connect(function(_, newState)
		if newState == Enum.HumanoidStateType.Landed
			or newState == Enum.HumanoidStateType.Running then
			locked = false
			releaseW()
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

-- Botão "W no pulo"
local forwardButton = button:Clone()
forwardButton.Position = UDim2.new(0, 100, 0, 150)
forwardButton.Text = "W no pulo: OFF"
forwardButton.BackgroundColor3 = Color3.new(0.6, 0, 0)
forwardButton.Parent = gui

forwardButton.MouseButton1Click:Connect(function()
	forwardEnabled = not forwardEnabled
	releaseW()
	forwardButton.Text = forwardEnabled and "W no pulo: ON" or "W no pulo: OFF"
	forwardButton.BackgroundColor3 = forwardEnabled and Color3.new(0, 0.6, 0) or Color3.new(0.6, 0, 0)
end)

table.insert(connections, UserInputService.JumpRequest:Connect(onJump))
table.insert(connections, player.CharacterAdded:Connect(setupCharacter))

if player.Character then
	setupCharacter(player.Character)
end

_G.shiftlockJumpCleanup = function()
	releaseW()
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
