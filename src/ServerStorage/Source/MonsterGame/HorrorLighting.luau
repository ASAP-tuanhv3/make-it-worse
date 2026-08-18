--!strict

--[[
	Global horror lighting for the chamber game: permanent midnight, a near-
	black ambient floor, and a dense dark Atmosphere so corridors fade into
	murk. Rooms read as narrow pools of dim lamp light (ChamberBuilder hangs
	street-light spot cones via GameConfig.Lighting), while neon signal
	colors — relays, the exit light, telegraphs, spawn pads, the monster's
	glow — punch through.

	The place ships an Atmosphere instance (src/Lighting), so distance
	falloff MUST be tuned through it — Roblox ignores classic FogStart /
	FogEnd whenever an Atmosphere exists. LightingStyle ("Realistic") and
	Technology ("Future") are place properties pinned in
	default.project.json; scripts cannot set them.

	Lighting service properties set on the server replicate to every client.
	Called once from GameLoopServer.start().
--]]

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)

local HorrorLighting = {}

local function toColor3(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

function HorrorLighting.apply()
	local config = GameConfig.Lighting
	Lighting.ClockTime = config.ClockTime
	Lighting.Ambient = toColor3(config.AmbientRGB)
	Lighting.OutdoorAmbient = toColor3(config.OutdoorAmbientRGB)
	Lighting.GlobalShadows = true
	-- Ambient bounce is what quietly re-lights every dark corner; keep it low
	-- so the lamp cones are the only real light in the chamber.
	Lighting.EnvironmentDiffuseScale = config.EnvironmentDiffuseScale
	Lighting.EnvironmentSpecularScale = config.EnvironmentDiffuseScale

	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere then
		atmosphere.Density = config.AtmosphereDensity
		atmosphere.Color = toColor3(config.AtmosphereColorRGB)
		atmosphere.Decay = toColor3(config.AtmosphereDecayRGB)
		atmosphere.Offset = 0
		atmosphere.Glare = 0
		atmosphere.Haze = config.AtmosphereHaze
	end

	-- No sun at midnight: sun rays only add haze artifacts.
	local sunRays = Lighting:FindFirstChildOfClass("SunRaysEffect")
	if sunRays then
		sunRays.Intensity = 0
	end
end

return HorrorLighting
