-- Auto Shiftlock no pulo
-- Ao pular, o personagem vira uma vez para a direção da câmera.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

-- Se o script for executado de novo, remove a versão anterior
if _G.shiftlockJumpCleanup then
	_G.shiftlockJumpCleanup()
end

local enabled = true
local locked = false
local forwardEnabled = false -- opção "W no pulo"
local walkingForward = false
local connections = {}
local stateConnection

local function getHumanoid()
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

local function onJump()
	if forwardEnabled then
		walkingForward = true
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
	walkingForward = false

	if stateConnection then
		stateConnection:Disconnect()
	end

	local humanoid = character:WaitForChild("Humanoid")
	stateConnection = humanoid.StateChanged:Connect(function(_, newState)
		if newState == Enum.HumanoidStateType.Landed
			or newState == Enum.HumanoidStateType.Running then
			locked = false
			walkingForward = false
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
	walkingForward = false
	forwardButton.Text = forwardEnabled and "W no pulo: ON" or "W no pulo: OFF"
	forwardButton.BackgroundColor3 = forwardEnabled and Color3.new(0, 0.6, 0) or Color3.new(0.6, 0, 0)
end)

-- Roda depois dos controles do jogo, para o movimento não ser sobrescrito
RunService:BindToRenderStep("ShiftlockJumpForward", Enum.RenderPriority.Input.Value + 1, function()
	local humanoid = getHumanoid()
	if walkingForward and humanoid then
		humanoid:Move(Vector3.new(0, 0, -1), true) -- frente, relativo à câmera
	end
end)

table.insert(connections, UserInputService.JumpRequest:Connect(onJump))
table.insert(connections, player.CharacterAdded:Connect(setupCharacter))

if player.Character then
	setupCharacter(player.Character)
end

_G.shiftlockJumpCleanup = function()
	RunService:UnbindFromRenderStep("ShiftlockJumpForward")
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
