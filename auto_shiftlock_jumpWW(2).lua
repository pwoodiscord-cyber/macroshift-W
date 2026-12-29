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
local connections = {}
local stateConnection

local function getHumanoid()
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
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

local function setupCharacter(character)
	locked = false

	if stateConnection then
		stateConnection:Disconnect()
	end

	local humanoid = character:WaitForChild("Humanoid")
	stateConnection = humanoid.StateChanged:Connect(function(_, newState)
		if newState == Enum.HumanoidStateType.Landed
			or newState == Enum.HumanoidStateType.Running then
			locked = false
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

table.insert(connections, UserInputService.JumpRequest:Connect(onJump))

-- W junto com o pulo, igual ao AutoHotkey (B liga/desliga)
local wAtivo = true

local function toqueW()
	local ok, erro = pcall(function()
		task.wait(0.005) -- mesmo "Sleep 5" do AutoHotkey
		if keypress and keyrelease then
			keypress(0x57)
			task.wait(0.03)
			keyrelease(0x57)
		else
			local input = game:GetService("VirtualInputManager")
			input:SendKeyEvent(true, Enum.KeyCode.W, false, game)
			task.wait(0.03)
			input:SendKeyEvent(false, Enum.KeyCode.W, false, game)
		end
	end)
	if not ok then
		game:GetService("StarterGui"):SetCore("SendNotification", {
			Title = "Erro no W",
			Text = tostring(erro),
			Duration = 10,
		})
	end
end

table.insert(connections, UserInputService.InputBegan:Connect(function(input)
	if UserInputService:GetFocusedTextBox() then -- ignora o chat
		return
	end
	if input.KeyCode == Enum.KeyCode.B then
		wAtivo = not wAtivo
		game:GetService("StarterGui"):SetCore("SendNotification", {
			Title = "W no pulo",
			Text = wAtivo and "ON" or "OFF",
			Duration = 2,
		})
	elseif input.KeyCode == Enum.KeyCode.Space and wAtivo then
		toqueW()
	end
end))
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
