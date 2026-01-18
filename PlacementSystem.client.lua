local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local mouse = player:GetMouse()

-- Events
local ClientEvents = ReplicatedStorage:WaitForChild("ClientEvents")
local SelectUnitEvent = ClientEvents:WaitForChild("SelectUnit")

local Events = ReplicatedStorage:WaitForChild("Events")
local PlaceUnitFunc = Events:WaitForChild("PlaceUnit")
local GameConfig = require(ReplicatedStorage:WaitForChild("GameConfig"))

local PlacementSystem = {}
PlacementSystem.SelectedUnit = nil
PlacementSystem.GhostInfo = nil -- {Model, Rotation}
PlacementSystem.GridSize = 4

-- Helper to snap to grid
local function snapToGrid(position)
    return Vector3.new(
        math.floor(position.X / PlacementSystem.GridSize + 0.5) * PlacementSystem.GridSize,
        position.Y,
        math.floor(position.Z / PlacementSystem.GridSize + 0.5) * PlacementSystem.GridSize
    )
end

function PlacementSystem.SelectUnit(unitName)
    PlacementSystem.SelectedUnit = unitName
    print("Placement System Selected: " .. unitName)
    -- Create Ghost
    if PlacementSystem.GhostInfo then
        PlacementSystem.GhostInfo.Model:Destroy()
    end

    -- In real game, clone the actual unit model from ReplicatedStorage
    local ghost = Instance.new("Part")
    ghost.Name = "Ghost"
    ghost.Size = Vector3.new(3, 5, 3)
    ghost.Transparency = 0.5
    ghost.CanCollide = false
    ghost.Anchored = true
    ghost.BrickColor = BrickColor.new("Bright blue")
    ghost.Parent = workspace

    PlacementSystem.GhostInfo = { Model = ghost }
end

function PlacementSystem.CancelPlacement()
    PlacementSystem.SelectedUnit = nil
    if PlacementSystem.GhostInfo then
        PlacementSystem.GhostInfo.Model:Destroy()
        PlacementSystem.GhostInfo = nil
    end
end

-- Listen to HUD
SelectUnitEvent.Event:Connect(function(unitName)
    PlacementSystem.SelectUnit(unitName)
end)

-- Update Ghost Position
RunService.RenderStepped:Connect(function()
    if PlacementSystem.SelectedUnit and PlacementSystem.GhostInfo then
        local ray = mouse.UnitRay
        local result = workspace:Raycast(ray.Origin, ray.Direction * 500)

        if result then
            local pos = snapToGrid(result.Position)
            pos = Vector3.new(pos.X, result.Position.Y + 2.5, pos.Z) -- Adjust height
            PlacementSystem.GhostInfo.Model.Position = pos
        end
    end
end)

-- Input Handler
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end

    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        if PlacementSystem.SelectedUnit then
            -- Attempt to Place
            if PlacementSystem.GhostInfo then
                local pos = PlacementSystem.GhostInfo.Model.Position
                local unit = PlacementSystem.SelectedUnit

                -- Call Server
                spawn(function()
                    local success, msg = PlaceUnitFunc:InvokeServer(unit, pos)
                    print(msg)
                    if success then
                        PlacementSystem.CancelPlacement()
                    end
                end)
            end
        end
    elseif input.KeyCode == Enum.KeyCode.X then
        PlacementSystem.CancelPlacement()
    end
end)

return PlacementSystem
