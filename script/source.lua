loadstring(game:HttpGet("https://github.com/SCRIPTHUB-dev-god/User-Interface/releases/download/loader/fire-ui.lua"))()
local library = GetLibrary("latest")

local window = library:window({
    title = "darxz admin",
    desc = "script admin panel",
    transparent = 0.15,
    icon = "code",
    CanAutoSave = true,
    theme = "crimson",
    fileName = "darxz-main",
    autoshow = true,
    addbacksound = false,
    infotag = true,
    blur = true,
    StrokeUi = true
})

local loading = window:AddLoadingScreen({
    title = "darxz admin",
    textload = "Loading...",
    indicatorload = true,
    duration = 3.5
})

window:AddTag({
    title = "key system",
    icon = "key",
    color = Color3.fromRGB(255, 0, 0),
    getclick = false
})

window:AddTag({
    title = "version: 0.1 (alpha)",
    icon = "globe",
    color = Color3.fromRGB(255, 0, 0),
    getclick = false
})

window:SetToggleUi({
    title = "darxz admin",
    icon = "code"
})

window:AddTitle({
    Title = "feature",
    Size = 9
})

local tabMain = window:AddTab("Main", "house")
local tabServer = window:AddTab("server", "server")

local sectionFly = tabMain:AddSection({
    title = "fly",
    icon = "helicopter",
    opened = false
})

local sectionMovement = tabMain:AddSection({
    title = "movement",
    icon = "user",
    opened = false
})

local sectionPlayer = tabMain:AddSection({
    title = "player",
    icon = "user",
    opened = false
})

local sectionServerPlayer = tabServer:AddSection({
    title = "player",
    icon = "server",
    opened = false
})

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer
local Player = LocalPlayer

local flyEnabled = false
local flySpeed = 60
local flyMode = "tp"
local flyConnection = nil
local flyTween = nil
local savedGravity = nil
local joystickActive = false
local joystickTouch = nil
local joystickStart = Vector2.new(0, 0)
local joystickCurrent = Vector2.new(0, 0)
local joystickVector = Vector2.new(0, 0)
local joystickRadius = 70
local joystickDeadzone = 0.15
local speedEnabled = false
local speedValue = 16
local speedMode = "walkspeed"
local speedTween = nil
local jumpEnabled = false
local jumpValue = 50
local jumpMode = "jump"
local lerpJumping = false
local defaultWalkSpeed = 16
local defaultJumpPower = 50
local xrayEnabled = false
local noclipEnabled = false
local invisibleEnabled = false
local InvisPlatform = nil
local CloneChar = nil
local OriginalChar = nil
local InvisLoopConn = nil
local InvisibleActive = false
local hubInvisibleEnabled = false
local invisibleUI = nil
local invisibleBtn = nil
local invisibleFrame = nil
local invisibleUIConns = {}
local savedCloneJumpPower = 50
local savedCloneJumpHeight = 7.2
local savedCloneUseJumpPower = false
local savedCloneWalkSpeed = 16
local savedCloneHipHeight = 0
local savedInvisibleCF = nil
local invisibleToggling = false
local cloneDiedConn = nil
local origDescConn = nil
local antiVoidEnabled = false
local antiVoidSafeCF = nil
local antiVoidConn = nil
local antiLagEnabled = false
local antiLagConns = {}

local function GetCamera()
    return workspace.CurrentCamera
end

local function GetCharacter()
    local char = LocalPlayer.Character
    if not char then return nil, nil, nil end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    return char, hrp, hum
end

local function GetInput()
    local forward = 0
    local right = 0
    if UserInputService:IsKeyDown(Enum.KeyCode.W) then forward = forward + 1 end
    if UserInputService:IsKeyDown(Enum.KeyCode.S) then forward = forward - 1 end
    if UserInputService:IsKeyDown(Enum.KeyCode.D) then right = right + 1 end
    if UserInputService:IsKeyDown(Enum.KeyCode.A) then right = right - 1 end
    if joystickActive then
        forward = joystickVector.Y
        right = joystickVector.X
    end
    if forward == 0 and right == 0 then
        local _, _, hum = GetCharacter()
        if hum then
            local move = hum.MoveDirection
            if move.Magnitude > 0.1 then
                local cam = GetCamera()
                if cam then
                    local camCFrame = cam.CFrame
                    local lookFlat = Vector3.new(camCFrame.LookVector.X, 0, camCFrame.LookVector.Z)
                    if lookFlat.Magnitude > 0.01 then lookFlat = lookFlat.Unit end
                    local rightFlat = Vector3.new(camCFrame.RightVector.X, 0, camCFrame.RightVector.Z)
                    if rightFlat.Magnitude > 0.01 then rightFlat = rightFlat.Unit end
                    forward = move:Dot(lookFlat)
                    right = move:Dot(rightFlat)
                    if math.abs(forward) < 0.15 then forward = 0 end
                    if math.abs(right) < 0.15 then right = 0 end
                end
            end
        end
    end
    return forward, right
end

local function StartFly()
    if flyConnection then return end
    if savedGravity == nil then savedGravity = workspace.Gravity end
    workspace.Gravity = 0
    flyConnection = RunService.RenderStepped:Connect(function(dt)
        if not flyEnabled then return end
        local char, hrp, hum = GetCharacter()
        if not char or not hrp or not hum then return end
        local cam = GetCamera()
        if not cam then return end
        hum.PlatformStand = true
        local forwardInput, rightInput = GetInput()
        local camCFrame = cam.CFrame
        local look = camCFrame.LookVector
        local rightVec = camCFrame.RightVector
        local moveDir = (look * forwardInput) + (rightVec * rightInput)
        if moveDir.Magnitude > 0.01 then
            moveDir = moveDir.Unit
            if flyMode == "tween" then
                hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                hrp.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                if flyTween then flyTween:Cancel() end
                local targetPos = hrp.Position + (moveDir * flySpeed * 0.12)
                local targetCFrame = CFrame.lookAt(targetPos, targetPos + look)
                flyTween = TweenService:Create(hrp, TweenInfo.new(0.12, Enum.EasingStyle.Linear), { CFrame = targetCFrame })
                flyTween:Play()
            elseif flyMode == "velocity" then
                if flyTween then flyTween:Cancel() flyTween = nil end
                hrp.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                hrp.AssemblyLinearVelocity = moveDir * flySpeed
                hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + look)
            else
                if flyTween then flyTween:Cancel() flyTween = nil end
                hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                hrp.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                local newPos = hrp.Position + (moveDir * flySpeed * dt)
                hrp.CFrame = CFrame.lookAt(newPos, newPos + look)
            end
        else
            if flyTween then flyTween:Cancel() flyTween = nil end
            hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
            hrp.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
            local curPos = hrp.Position
            hrp.CFrame = CFrame.lookAt(curPos, curPos + look)
        end
    end)
end

local function StopFly()
    if flyConnection then
        flyConnection:Disconnect()
        flyConnection = nil
    end
    if flyTween then
        flyTween:Cancel()
        flyTween = nil
    end
    if savedGravity ~= nil then
        workspace.Gravity = savedGravity
        savedGravity = nil
    end
    local _, hrp, hum = GetCharacter()
    if hum then
        hum.PlatformStand = false
        hum:ChangeState(Enum.HumanoidStateType.GettingUp)
    end
    if hrp then
        hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
    end
end

local function SetFly(state)
    flyEnabled = state and true or false
    if flyEnabled then
        StartFly()
    else
        StopFly()
    end
end

local function ApplySpeed()
    local _, _, hum = GetCharacter()
    if not hum then return end
    if not speedEnabled then
        hum.WalkSpeed = defaultWalkSpeed
        return
    end
    if speedMode == "walkspeed" then
        hum.WalkSpeed = speedValue
    else
        hum.WalkSpeed = 0
    end
end

local function ApplyJump()
    local _, _, hum = GetCharacter()
    if not hum then return end
    if not jumpEnabled then
        hum.UseJumpPower = true
        hum.JumpPower = defaultJumpPower
        return
    end
    if jumpMode == "jump" then
        hum.UseJumpPower = true
        hum.JumpPower = jumpValue
    else
        hum.UseJumpPower = true
        hum.JumpPower = 1
    end
end

local function DoLerpJump()
    if lerpJumping then return end
    local _, hrp, hum = GetCharacter()
    if not hrp or not hum then return end
    if hum.FloorMaterial == Enum.Material.Air then return end
    local state = hum:GetState()
    if state == Enum.HumanoidStateType.Jumping then return end
    if state == Enum.HumanoidStateType.Freefall then return end
    if state == Enum.HumanoidStateType.FallingDown then return end
    lerpJumping = true
    local startY = hrp.Position.Y
    local targetY = startY + jumpValue
    local rotation = hrp.CFrame - hrp.CFrame.Position
    task.spawn(function()
        for i = 1, 25 do
            local _, curHrp, curHum = GetCharacter()
            if not curHrp or not curHum then break end
            if curHum.FloorMaterial == Enum.Material.Air and i > 1 then
                local curY = curHrp.Position.Y
                if curY >= targetY then break end
            end
            curHrp.AssemblyLinearVelocity = Vector3.new(curHrp.AssemblyLinearVelocity.X, 0, curHrp.AssemblyLinearVelocity.Z)
            local alpha = i / 25
            local newY = startY + (targetY - startY) * alpha
            local curPos = curHrp.Position
            curHrp.CFrame = CFrame.new(curPos.X, newY, curPos.Z) * rotation
            task.wait(0.016)
        end
        lerpJumping = false
    end)
end

local function SetSpeed(state)
    speedEnabled = state and true or false
    ApplySpeed()
    if not speedEnabled and speedTween then
        speedTween:Cancel()
        speedTween = nil
    end
end

local function SetJump(state)
    jumpEnabled = state and true or false
    ApplyJump()
end

local function IsAccessoryPart(part)
    local parent = part.Parent
    while parent do
        if parent:IsA("Accessory") then return true end
        parent = parent.Parent
    end
    return false
end

local function ApplyXray()
    local char = LocalPlayer.Character
    for _, desc in ipairs(workspace:GetDescendants()) do
        if desc:IsA("BasePart") then
            if not char or not desc:IsDescendantOf(char) then
                desc.LocalTransparencyModifier = xrayEnabled and 0.5 or 0
            end
        end
    end
end

local function SetXray(state)
    xrayEnabled = state and true or false
    ApplyXray()
end

local function SetNoclip(state)
    noclipEnabled = state and true or false
    if not noclipEnabled then
        local char = LocalPlayer.Character
        if char then
            for _, desc in ipairs(char:GetDescendants()) do
                if desc:IsA("BasePart") then
                    if IsAccessoryPart(desc) then
                        desc.CanCollide = false
                    else
                        desc.CanCollide = true
                    end
                end
            end
        end
    end
end

local function disconnectUIConns()
    for _, conn in ipairs(invisibleUIConns) do
        pcall(function() conn:Disconnect() end)
    end
    invisibleUIConns = {}
end

local function fixCloneJump(cloneHumanoid)
    if not cloneHumanoid then return end
    pcall(function()
        cloneHumanoid.UseJumpPower = savedCloneUseJumpPower
        if jumpEnabled then
            cloneHumanoid.UseJumpPower = true
            cloneHumanoid.JumpPower = jumpValue
        else
            cloneHumanoid.JumpPower = savedCloneJumpPower
        end
        cloneHumanoid.JumpHeight = savedCloneJumpHeight
        if speedEnabled then
            cloneHumanoid.WalkSpeed = speedValue
        else
            cloneHumanoid.WalkSpeed = savedCloneWalkSpeed
        end
        cloneHumanoid.HipHeight = savedCloneHipHeight
        cloneHumanoid.PlatformStand = false
        cloneHumanoid.AutoRotate = true
        cloneHumanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
        cloneHumanoid:SetStateEnabled(Enum.HumanoidStateType.Freefall, true)
        cloneHumanoid:SetStateEnabled(Enum.HumanoidStateType.Landed, true)
    end)
end

local function setOriginalCollision(onOff)
    if not OriginalChar then return end
    for _, part in ipairs(OriginalChar:GetDescendants()) do
        if part:IsA("BasePart") then
            if part.CanCollide ~= onOff then
                part.CanCollide = onOff
            end
        end
    end
end

local function teleportOriginalAboveClone()
    if not OriginalChar or not CloneChar then return end
    local origHRP = OriginalChar:FindFirstChild("HumanoidRootPart")
    local cloneHRP = CloneChar:FindFirstChild("HumanoidRootPart")
    local origHum = OriginalChar:FindFirstChildOfClass("Humanoid")
    if not origHRP or not cloneHRP then return end
    local targetPos = cloneHRP.Position + Vector3.new(0, 1000, 0)
    local rot = cloneHRP.CFrame - cloneHRP.CFrame.Position
    local targetCF = CFrame.new(targetPos) * rot
    if origHRP.CanCollide ~= false then origHRP.CanCollide = false end
    if origHRP.Anchored ~= false then origHRP.Anchored = false end
    if origHum and origHum.PlatformStand ~= true then
        origHum.PlatformStand = true
    end
    origHRP.CFrame = targetCF
    origHRP.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
    origHRP.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
    if InvisPlatform then
        local platPos = targetPos + Vector3.new(0, -4, 0)
        if (InvisPlatform.Position - platPos).Magnitude > 0.1 then
            InvisPlatform.CFrame = CFrame.new(platPos)
        end
        if InvisPlatform.Anchored ~= true then InvisPlatform.Anchored = true end
        if InvisPlatform.CanCollide ~= true then InvisPlatform.CanCollide = true end
    end
end

local function cleanupInvisibleParts()
    if cloneDiedConn then pcall(function() cloneDiedConn:Disconnect() end) cloneDiedConn = nil end
    if origDescConn then pcall(function() origDescConn:Disconnect() end) origDescConn = nil end
    if InvisLoopConn then pcall(function() InvisLoopConn:Disconnect() end) InvisLoopConn = nil end
end

local function ToggleInvisible(value)
    if invisibleToggling then return end
    if value and InvisibleActive then return end
    if not value and not InvisibleActive then
        if CloneChar then pcall(function() CloneChar:Destroy() end) CloneChar = nil end
        if InvisPlatform then pcall(function() InvisPlatform:Destroy() end) InvisPlatform = nil end
        cleanupInvisibleParts()
        return
    end
    invisibleToggling = true
    if value then
        if not Player.Character or not Player.Character:FindFirstChild("HumanoidRootPart") then
            invisibleToggling = false
            return
        end
        OriginalChar = Player.Character
        savedInvisibleCF = OriginalChar.HumanoidRootPart.CFrame
        local savedCF = savedInvisibleCF
        local origHum = OriginalChar:FindFirstChildOfClass("Humanoid")
        if origHum then
            savedCloneUseJumpPower = origHum.UseJumpPower
            savedCloneJumpPower = origHum.JumpPower
            savedCloneJumpHeight = origHum.JumpHeight
            savedCloneWalkSpeed = origHum.WalkSpeed
            savedCloneHipHeight = origHum.HipHeight
            if savedCloneJumpPower < 50 then savedCloneJumpPower = 50 end
            if savedCloneJumpHeight < 7.2 then savedCloneJumpHeight = 7.2 end
            if savedCloneWalkSpeed < 8 then savedCloneWalkSpeed = 16 end
        end
        if InvisPlatform then InvisPlatform:Destroy() end
        InvisPlatform = Instance.new("Part")
        InvisPlatform.Name = "DarxzFollowPlatform"
        InvisPlatform.Size = Vector3.new(20, 2, 20)
        InvisPlatform.Position = savedCF.Position + Vector3.new(0, 996, 0)
        InvisPlatform.Anchored = true
        InvisPlatform.CanCollide = true
        InvisPlatform.Transparency = 1
        InvisPlatform.CanQuery = false
        InvisPlatform.CanTouch = false
        InvisPlatform.Material = Enum.Material.SmoothPlastic
        InvisPlatform.Parent = Workspace
        OriginalChar.Archivable = true
        CloneChar = OriginalChar:Clone()
        CloneChar.Name = Player.Name .. "_Clone"
        CloneChar.Parent = Workspace
        for _, v in pairs(CloneChar:GetDescendants()) do
            if v:IsA("BasePart") then
                if v.Name ~= "HumanoidRootPart" then
                    v.Transparency = 0.75
                else
                    v.Transparency = 1
                end
                v.CanCollide = true
                v.Anchored = false
            elseif v:IsA("Decal") then
                v.Transparency = 0.75
            end
        end
        local cloneHum = CloneChar:FindFirstChildOfClass("Humanoid")
        if cloneHum then
            cloneHum.Health = origHum and origHum.Health or 100
            cloneHum.MaxHealth = origHum and origHum.MaxHealth or 100
            fixCloneJump(cloneHum)
            cloneDiedConn = cloneHum.Died:Connect(function()
                if InvisibleActive then
                    task.spawn(function()
                        ToggleInvisible(false)
                        if invisibleBtn then invisibleBtn.Text = "invisible : off" end
                    end)
                end
            end)
        end
        if CloneChar:FindFirstChild("HumanoidRootPart") then
            CloneChar.HumanoidRootPart.CFrame = savedCF
            CloneChar.HumanoidRootPart.CanCollide = true
        end
        setOriginalCollision(false)
        origDescConn = OriginalChar.DescendantAdded:Connect(function(v)
            if v:IsA("BasePart") then
                task.wait(0.05)
                if InvisibleActive and v and v.Parent then
                    v.CanCollide = false
                end
            end
        end)
        for i = 1, 5 do
            teleportOriginalAboveClone()
            task.wait(0.03)
        end
        task.wait(0.1)
        Player.Character = CloneChar
        Workspace.CurrentCamera.CameraSubject = CloneChar:FindFirstChildOfClass("Humanoid")
        task.spawn(function()
            task.wait(0.15)
            local h = CloneChar and CloneChar:FindFirstChildOfClass("Humanoid")
            if h then fixCloneJump(h) end
        end)
        cleanupInvisibleParts()
        origDescConn = OriginalChar.DescendantAdded:Connect(function(v)
            if v:IsA("BasePart") then
                task.wait(0.05)
                if InvisibleActive and v and v.Parent then
                    v.CanCollide = false
                end
            end
        end)
        if cloneHum then
            cloneDiedConn = cloneHum.Died:Connect(function()
                if InvisibleActive then
                    task.spawn(function()
                        ToggleInvisible(false)
                        if invisibleBtn then invisibleBtn.Text = "invisible : off" end
                    end)
                end
            end)
        end
        InvisLoopConn = RunService.Heartbeat:Connect(function()
            pcall(function()
                if OriginalChar and CloneChar then
                    teleportOriginalAboveClone()
                end
                if CloneChar then
                    local ch = CloneChar:FindFirstChildOfClass("Humanoid")
                    if ch then
                        if jumpEnabled then
                            if ch.JumpPower ~= jumpValue then ch.JumpPower = jumpValue end
                            if ch.UseJumpPower ~= true then ch.UseJumpPower = true end
                        else
                            if ch.JumpPower ~= savedCloneJumpPower then ch.JumpPower = savedCloneJumpPower end
                        end
                        if speedEnabled then
                            if ch.WalkSpeed ~= speedValue then ch.WalkSpeed = speedValue end
                        else
                            if ch.WalkSpeed ~= savedCloneWalkSpeed then ch.WalkSpeed = savedCloneWalkSpeed end
                        end
                        if ch.JumpHeight ~= savedCloneJumpHeight then ch.JumpHeight = savedCloneJumpHeight end
                        if ch.PlatformStand ~= false then ch.PlatformStand = false end
                    end
                end
            end)
        end)
        InvisibleActive = true
        invisibleToggling = false
    else
        cleanupInvisibleParts()
        local restoreCF = nil
        if CloneChar and CloneChar:FindFirstChild("HumanoidRootPart") then
            restoreCF = CloneChar.HumanoidRootPart.CFrame
        elseif savedInvisibleCF then
            restoreCF = savedInvisibleCF
        end
        if OriginalChar and restoreCF then
            local origHum2 = OriginalChar:FindFirstChildOfClass("Humanoid")
            if origHum2 then
                origHum2.PlatformStand = false
            end
            setOriginalCollision(true)
            if OriginalChar:FindFirstChild("HumanoidRootPart") then
                local hrp = OriginalChar.HumanoidRootPart
                hrp.Anchored = false
                hrp.CanCollide = true
                for i = 1, 3 do
                    hrp.CFrame = restoreCF
                    hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    hrp.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                    task.wait(0.03)
                end
                hrp.CFrame = restoreCF
            end
            task.wait(0.1)
            Player.Character = OriginalChar
            Workspace.CurrentCamera.CameraSubject = OriginalChar:FindFirstChildOfClass("Humanoid")
            task.wait(0.2)
            if OriginalChar:FindFirstChild("HumanoidRootPart") then
                OriginalChar.HumanoidRootPart.CFrame = restoreCF
            end
            setOriginalCollision(true)
        elseif OriginalChar then
            local origHum2 = OriginalChar:FindFirstChildOfClass("Humanoid")
            if origHum2 then origHum2.PlatformStand = false end
            setOriginalCollision(true)
            if savedInvisibleCF and OriginalChar:FindFirstChild("HumanoidRootPart") then
                OriginalChar.HumanoidRootPart.CFrame = savedInvisibleCF
            end
            Player.Character = OriginalChar
            if OriginalChar:FindFirstChildOfClass("Humanoid") then
                Workspace.CurrentCamera.CameraSubject = OriginalChar:FindFirstChildOfClass("Humanoid")
            end
        end
        if CloneChar then CloneChar:Destroy() CloneChar = nil end
        if InvisPlatform then InvisPlatform:Destroy() InvisPlatform = nil end
        OriginalChar = nil
        savedInvisibleCF = nil
        InvisibleActive = false
        invisibleToggling = false
    end
end

local function StartInvisibleUI(Value)
    if Value then
        hubInvisibleEnabled = true
        local pg = Player:FindFirstChild("PlayerGui")
        if pg and pg:FindFirstChild("DarxzInvisibleUI") then
            if not InvisibleActive then
                ToggleInvisible(true)
                if invisibleBtn then invisibleBtn.Text = "invisible : on" end
            end
            return
        end
        local gui = Instance.new("ScreenGui")
        gui.Name = "DarxzInvisibleUI"
        gui.ResetOnSpawn = false
        gui.Parent = Player:WaitForChild("PlayerGui")
        invisibleUI = gui
        local frame = Instance.new("Frame")
        frame.Size = UDim2.new(0, 140, 0, 50)
        frame.Position = UDim2.new(0.5, -70, 0.5, -25)
        frame.BackgroundColor3 = Color3.fromRGB(220, 20, 60)
        frame.BackgroundTransparency = 0.25
        frame.Active = true
        frame.Draggable = false
        frame.Parent = gui
        invisibleFrame = frame
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 10)
        corner.Parent = frame
        local stroke = Instance.new("UIStroke")
        stroke.Color = Color3.fromRGB(255, 255, 255)
        stroke.Thickness = 1
        stroke.Transparency = 0.2
        stroke.Parent = frame
        local dragging = false
        local dragInput, dragStart, startPos
        local c1 = frame.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                dragStart = input.Position
                startPos = frame.Position
                input.Changed:Connect(function()
                    if input.UserInputState == Enum.UserInputState.End then
                        dragging = false
                    end
                end)
            end
        end)
        table.insert(invisibleUIConns, c1)
        local c2 = frame.InputChanged:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
                dragInput = input
            end
        end)
        table.insert(invisibleUIConns, c2)
        local c3 = UserInputService.InputChanged:Connect(function(input)
            if input == dragInput and dragging and frame and frame.Parent then
                local delta = input.Position - dragStart
                frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
            end
        end)
        table.insert(invisibleUIConns, c3)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0, 120, 0, 30)
        btn.Position = UDim2.new(0, 10, 0, 10)
        btn.BackgroundColor3 = Color3.fromRGB(220, 20, 60)
        btn.BackgroundTransparency = 0.25
        btn.Text = "invisible : off"
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        btn.TextSize = 12
        btn.Font = Enum.Font.Gotham
        btn.TextStrokeTransparency = 0.6
        btn.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
        btn.Parent = frame
        invisibleBtn = btn
        local cc = Instance.new("UICorner")
        cc.CornerRadius = UDim.new(0, 8)
        cc.Parent = btn
        local ss = Instance.new("UIStroke")
        ss.Color = Color3.fromRGB(255, 255, 255)
        ss.Thickness = 1
        ss.Parent = btn
        local function EnableOriginal()
            if not hubInvisibleEnabled then return end
            ToggleInvisible(true)
            InvisibleActive = true
            btn.Text = "invisible : on"
        end
        local function DisableOriginal()
            if not hubInvisibleEnabled then return end
            ToggleInvisible(false)
            InvisibleActive = false
            btn.Text = "invisible : off"
        end
        local c4 = btn.MouseButton1Click:Connect(function()
            if not hubInvisibleEnabled then return end
            if InvisibleActive then
                DisableOriginal()
            else
                EnableOriginal()
            end
        end)
        table.insert(invisibleUIConns, c4)
        ToggleInvisible(true)
        InvisibleActive = true
        btn.Text = "invisible : on"
    else
        hubInvisibleEnabled = false
        if invisibleBtn and invisibleBtn.Parent then
            pcall(function()
                invisibleBtn.Active = false
                invisibleBtn.AutoButtonColor = false
                invisibleBtn.Text = "invisible : disabled"
                invisibleBtn.BackgroundTransparency = 0.6
            end)
        end
        if invisibleFrame and invisibleFrame.Parent then
            pcall(function()
                invisibleFrame.Active = false
                invisibleFrame.Draggable = false
            end)
        end
        task.wait(0.05)
        disconnectUIConns()
        pcall(function()
            local pg = Player:FindFirstChild("PlayerGui")
            if pg then
                local g = pg:FindFirstChild("DarxzInvisibleUI")
                if g then g:Destroy() end
            end
        end)
        if invisibleUI then
            pcall(function() invisibleUI:Destroy() end)
        end
        invisibleUI = nil
        invisibleBtn = nil
        invisibleFrame = nil
        ToggleInvisible(false)
        InvisibleActive = false
    end
end

local function SetInvisible(state)
    invisibleEnabled = state and true or false
    StartInvisibleUI(invisibleEnabled)
end

local function IsTouchingCollidablePart(char, hrp, hum)
    if not char or not hrp or not hum then return false end
    if hum.FloorMaterial == Enum.Material.Air then return false end
    local params = RaycastParams.new()
    params.FilterDescendantsInstances = { char }
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.IgnoreWater = true
    local result = Workspace:Raycast(hrp.Position, Vector3.new(0, -10, 0), params)
    if result and result.Instance and result.Instance:IsA("BasePart") and result.Instance.CanCollide then return true end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then
            local ok, touching = pcall(function() return part:GetTouchingParts() end)
            if ok and touching then
                for _, tp in ipairs(touching) do
                    if tp:IsA("BasePart") and tp.CanCollide and not tp:IsDescendantOf(char) then return true end
                end
            end
        end
    end
    return false
end

local function SetAntiVoid(state)
    antiVoidEnabled = state and true or false
    if antiVoidConn then pcall(function() antiVoidConn:Disconnect() end) antiVoidConn = nil end
    if not antiVoidEnabled then return end
    antiVoidConn = RunService.Heartbeat:Connect(function()
        if not antiVoidEnabled then return end
        local voidLimit = Workspace.FallenPartsDestroyHeight + 50
        local char, hrp, hum = GetCharacter()
        if char and hrp and hum then
            if IsTouchingCollidablePart(char, hrp, hum) then
                antiVoidSafeCF = hrp.CFrame
            end
            if hrp.Position.Y < voidLimit then
                local restore = antiVoidSafeCF or savedInvisibleCF or CFrame.new(0, 10, 0)
                hrp.CFrame = restore
                hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                hrp.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
            end
        end
        if CloneChar and CloneChar:FindFirstChild("HumanoidRootPart") then
            local cloneHRP = CloneChar.HumanoidRootPart
            local cloneHum = CloneChar:FindFirstChildOfClass("Humanoid")
            if cloneHRP and cloneHum then
                if IsTouchingCollidablePart(CloneChar, cloneHRP, cloneHum) then
                    antiVoidSafeCF = cloneHRP.CFrame
                end
                if cloneHRP.Position.Y < voidLimit then
                    local restore2 = antiVoidSafeCF or savedInvisibleCF or CFrame.new(0, 10, 0)
                    cloneHRP.CFrame = restore2
                    cloneHRP.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                end
            end
        end
        if OriginalChar and OriginalChar:FindFirstChild("HumanoidRootPart") then
            local origHRP = OriginalChar.HumanoidRootPart
            if origHRP.Position.Y < voidLimit then
                local restore3 = antiVoidSafeCF or savedInvisibleCF or CFrame.new(0, 10, 0)
                origHRP.CFrame = restore3
                origHRP.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
            end
        end
    end)
end

local function RemoveAccessoriesFromCharacter(char)
    if not char then return end
    for _, desc in ipairs(char:GetDescendants()) do
        if desc:IsA("Accessory") then
            pcall(function() desc:Destroy() end)
        end
    end
end

local function RemoveTexturesFromDescendant(desc)
    if not desc then return end
    if desc:IsA("Decal") or desc:IsA("Texture") then
        pcall(function() desc:Destroy() end)
    elseif desc:IsA("MeshPart") then
        pcall(function() desc.TextureID = "" end)
    end
end

local function RemoveAnimationsFromCharacter(char)
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        for _, track in ipairs(hum:GetPlayingAnimationTracks()) do
            pcall(function() track:Stop() end)
        end
    end
    for _, desc in ipairs(char:GetDescendants()) do
        if desc:IsA("Animation") then
            pcall(function() desc:Destroy() end)
        end
    end
end

local function RemoveShadowFromDescendant(desc)
    if not desc then return end
    if desc:IsA("BasePart") then
        pcall(function() desc.CastShadow = false end)
    end
    if desc:IsA("PointLight") or desc:IsA("SpotLight") or desc:IsA("SurfaceLight") then
        pcall(function() desc.Shadows = false end)
    end
end

local function RemoveEffectsFromDescendant(desc)
    if not desc then return end
    if desc:IsA("ParticleEmitter") or desc:IsA("Fire") or desc:IsA("Smoke") or desc:IsA("Sparkles") or desc:IsA("Beam") or desc:IsA("Trail") or desc:IsA("BloomEffect") or desc:IsA("BlurEffect") or desc:IsA("ColorCorrectionEffect") or desc:IsA("SunRaysEffect") or desc:IsA("DepthOfFieldEffect") then
        pcall(function() desc:Destroy() end)
    end
end

local function SetAntiLag(state)
    antiLagEnabled = state and true or false
    if not antiLagEnabled then
        for _, conn in ipairs(antiLagConns) do pcall(function() conn:Disconnect() end) end
        antiLagConns = {}
        if typeof(setfpscap) == "function" then pcall(setfpscap, 60) end
        return
    end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr.Character then
            RemoveAccessoriesFromCharacter(plr.Character)
            RemoveAnimationsFromCharacter(plr.Character)
            local hum = plr.Character:FindFirstChildOfClass("Humanoid")
            if hum then
                local c = hum.AnimationPlayed:Connect(function(track) if antiLagEnabled then pcall(function() track:Stop() end) end end)
                table.insert(antiLagConns, c)
            end
        end
        local cc = plr.CharacterAdded:Connect(function(char)
            task.wait(0.5)
            if not antiLagEnabled then return end
            RemoveAccessoriesFromCharacter(char)
            RemoveAnimationsFromCharacter(char)
            local hum2 = char:FindFirstChildOfClass("Humanoid")
            if hum2 then
                local c2 = hum2.AnimationPlayed:Connect(function(track) if antiLagEnabled then pcall(function() track:Stop() end) end end)
                table.insert(antiLagConns, c2)
            end
        end)
        table.insert(antiLagConns, cc)
    end
    for _, desc in ipairs(Workspace:GetDescendants()) do
        RemoveTexturesFromDescendant(desc)
        RemoveShadowFromDescendant(desc)
        RemoveEffectsFromDescendant(desc)
    end
    for _, desc in ipairs(Lighting:GetDescendants()) do
        RemoveEffectsFromDescendant(desc)
    end
    if typeof(setfpscap) == "function" then pcall(setfpscap, 240) end
    local cWorkspace = Workspace.DescendantAdded:Connect(function(desc)
        if not antiLagEnabled then return end
        RemoveTexturesFromDescendant(desc)
        RemoveShadowFromDescendant(desc)
        RemoveEffectsFromDescendant(desc)
        if desc:IsA("Accessory") then pcall(function() desc:Destroy() end) end
        if desc:IsA("Animation") then pcall(function() desc:Destroy() end) end
    end)
    table.insert(antiLagConns, cWorkspace)
    local cLighting = Lighting.DescendantAdded:Connect(function(desc)
        if not antiLagEnabled then return end
        RemoveEffectsFromDescendant(desc)
    end)
    table.insert(antiLagConns, cLighting)
    local cPlayerAdded = Players.PlayerAdded:Connect(function(plr)
        local cc2 = plr.CharacterAdded:Connect(function(char)
            task.wait(0.5)
            if not antiLagEnabled then return end
            RemoveAccessoriesFromCharacter(char)
            RemoveAnimationsFromCharacter(char)
        end)
        table.insert(antiLagConns, cc2)
    end)
    table.insert(antiLagConns, cPlayerAdded)
end

UserInputService.TouchStarted:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if joystickActive then return end
    local viewport = GetCamera().ViewportSize
    local pos = input.Position
    if pos.X < viewport.X * 0.5 and pos.Y > viewport.Y * 0.35 then
        joystickActive = true
        joystickTouch = input
        joystickStart = Vector2.new(pos.X, pos.Y)
        joystickCurrent = joystickStart
        joystickVector = Vector2.new(0, 0)
    end
end)

UserInputService.TouchMoved:Connect(function(input, gameProcessed)
    if not joystickActive then return end
    if input ~= joystickTouch then return end
    joystickCurrent = Vector2.new(input.Position.X, input.Position.Y)
    local drag = joystickCurrent - joystickStart
    if drag.Magnitude > joystickRadius then
        drag = drag.Unit * joystickRadius
    end
    local norm = drag / joystickRadius
    local fx = -norm.Y
    local rx = norm.X
    if math.abs(fx) < joystickDeadzone then fx = 0 end
    if math.abs(rx) < joystickDeadzone then rx = 0 end
    joystickVector = Vector2.new(rx, fx)
end)

UserInputService.TouchEnded:Connect(function(input, gameProcessed)
    if input ~= joystickTouch then return end
    joystickActive = false
    joystickTouch = nil
    joystickVector = Vector2.new(0, 0)
    joystickStart = Vector2.new(0, 0)
    joystickCurrent = Vector2.new(0, 0)
end)

UserInputService.JumpRequest:Connect(function()
    if not jumpEnabled then return end
    if jumpMode == "jump" then return end
    DoLerpJump()
end)

Workspace.DescendantAdded:Connect(function(desc)
    if xrayEnabled and desc:IsA("BasePart") then
        local char = LocalPlayer.Character
        if not char or not desc:IsDescendantOf(char) then
            desc.LocalTransparencyModifier = 0.5
        end
    end
end)

RunService.Stepped:Connect(function()
    if not noclipEnabled then return end
    local char = LocalPlayer.Character
    if not char then return end
    for _, desc in ipairs(char:GetDescendants()) do
        if desc:IsA("BasePart") then
            desc.CanCollide = false
        end
    end
end)

RunService.RenderStepped:Connect(function(dt)
    if not speedEnabled then return end
    local _, hrp, hum = GetCharacter()
    if not hrp or not hum then return end
    if flyEnabled then return end
    if speedMode == "walkspeed" then return end
    local move = hum.MoveDirection
    if move.Magnitude < 0.01 then
        if speedMode == "velocity" then
            hrp.AssemblyLinearVelocity = Vector3.new(0, hrp.AssemblyLinearVelocity.Y, 0)
        end
        return
    end
    if speedMode == "velocity" then
        if speedTween then speedTween:Cancel() speedTween = nil end
        hrp.AssemblyLinearVelocity = Vector3.new(move.X * speedValue, hrp.AssemblyLinearVelocity.Y, move.Z * speedValue)
    elseif speedMode == "cframe" then
        if speedTween then speedTween:Cancel() speedTween = nil end
        hrp.CFrame = hrp.CFrame + (move * speedValue * dt)
    elseif speedMode == "tween" then
        if speedTween then speedTween:Cancel() end
        local targetPos = hrp.Position + (move * speedValue * 0.12)
        local targetCFrame = CFrame.new(targetPos) * (hrp.CFrame - hrp.CFrame.Position)
        speedTween = TweenService:Create(hrp, TweenInfo.new(0.12, Enum.EasingStyle.Linear), { CFrame = targetCFrame })
        speedTween:Play()
    end
end)

LocalPlayer.CharacterAdded:Connect(function(newChar)
    if InvisibleActive then
        task.wait(0.3)
        if newChar ~= CloneChar then
            task.spawn(function()
                ToggleInvisible(false)
                if invisibleBtn then invisibleBtn.Text = "invisible : off" end
            end)
        end
        return
    end
    task.wait(0.5)
    ApplySpeed()
    ApplyJump()
    ApplyXray()
    if noclipEnabled then
        local char = LocalPlayer.Character
        if char then
            for _, desc in ipairs(char:GetDescendants()) do
                if desc:IsA("BasePart") then
                    desc.CanCollide = false
                end
            end
        end
    end
    if flyEnabled then
        if flyConnection then
            flyConnection:Disconnect()
            flyConnection = nil
        end
        StartFly()
    end
end)

local flyToggle = sectionFly:Addtoggle({
    title = "Enable Fly",
    value = false,
    callback = function(state)
        SetFly(state)
    end
})

sectionFly:AddDivider("setting")

local flyModeDropdown = sectionFly:AddDropdown({
    Title = "Fly Mode",
    Values = { "tp", "tween", "velocity" },
    Value = { "tp" },
    Multi = false,
    Search = false,
    Callback = function(selected)
        if type(selected) == "table" then
            flyMode = selected[1] or "tp"
        else
            flyMode = tostring(selected)
        end
    end
})

local flySpeedSlider = sectionFly:AddSlider({
    Title = "Fly Speed",
    Step = 1,
    Value = { Min = 10, Max = 200, Default = 60 },
    Callback = function(value)
        flySpeed = value
    end
})

local speedSlider = sectionMovement:AddSlider({
    Title = "Speed",
    Step = 1,
    Value = { Min = 16, Max = 200, Default = 16 },
    Callback = function(value)
        speedValue = value
        ApplySpeed()
    end
})

local speedToggle = sectionMovement:Addtoggle({
    title = "Enable Speed",
    value = false,
    callback = function(state)
        SetSpeed(state)
    end
})

local jumpSlider = sectionMovement:AddSlider({
    Title = "JumpPower",
    Step = 1,
    Value = { Min = 0, Max = 500, Default = 50 },
    Callback = function(value)
        jumpValue = value
        ApplyJump()
    end
})

local jumpToggle = sectionMovement:Addtoggle({
    title = "Enable JumpPower",
    value = false,
    callback = function(state)
        SetJump(state)
    end
})

sectionMovement:AddDivider("setting")

local speedModeDropdown = sectionMovement:AddDropdown({
    Title = "Speed Mode",
    Values = { "walkspeed", "velocity", "cframe", "tween" },
    Value = { "walkspeed" },
    Multi = false,
    Search = false,
    Callback = function(selected)
        if type(selected) == "table" then
            speedMode = selected[1] or "walkspeed"
        else
            speedMode = tostring(selected)
        end
        ApplySpeed()
    end
})

local jumpModeDropdown = sectionMovement:AddDropdown({
    Title = "Jump Mode",
    Values = { "jump", "velocity", "cframe", "tween" },
    Value = { "jump" },
    Multi = false,
    Search = false,
    Callback = function(selected)
        if type(selected) == "table" then
            jumpMode = selected[1] or "jump"
        else
            jumpMode = tostring(selected)
        end
        ApplyJump()
    end
})

local xrayToggle = sectionPlayer:Addtoggle({
    title = "Xray",
    value = false,
    callback = function(state)
        SetXray(state)
    end
})

local noclipToggle = sectionPlayer:Addtoggle({
    title = "Noclip",
    value = false,
    callback = function(state)
        SetNoclip(state)
    end
})

local invisibleToggle = sectionPlayer:Addtoggle({
    title = "Invisible",
    value = false,
    callback = function(state)
        SetInvisible(state)
    end
})

local antiVoidToggle = sectionPlayer:Addtoggle({
    title = "Anti Void",
    value = false,
    callback = function(state)
        SetAntiVoid(state)
    end
})

local antiLagToggle = sectionServerPlayer:Addtoggle({
    title = "Anti Lag",
    value = false,
    callback = function(state)
        SetAntiLag(state)
    end
})
