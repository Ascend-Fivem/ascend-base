-- The functions of GTA V this resource calls and ZexM may not have. ZexM answers for most of them by itself (they do
-- nothing, and the console says it once); for the others, a call would stop the script with an error.
-- One that ZexM adds later is used as soon as it exists.
for _, name in ipairs({
    'ClearVehicleCustomPrimaryColour', 'ClearVehicleCustomSecondaryColour', 'IsToggleModOn', 'IsVehicleNeonLightEnabled',
    'RequestAnimSet', 'SetPtfxAssetNextCall', 'SetVehicleDashboardColour', 'SetVehicleFuelLevel', 'SetVehicleInteriorColour',
    'SetVehicleOilLevel', 'SetVehicleRoofLivery', 'SetVehicleWheelHealth', 'SetVehicleWheelSize', 'SetVehicleWheelWidth',
    'SetVehicleXenonLightsCustomColor', 'UseParticleFxAssetNextCall',
}) do
    if _G[name] == nil then _G[name] = function() return false end end
end

for _, name in ipairs({
    'GetAnimDuration', 'GetPedDrawableVariation', 'GetShapeTestResultEx', 'GetVehicleDashboardColour', 'GetVehicleExtraColours', 'GetVehicleFuelLevel',
    'GetVehicleInteriorColour', 'GetVehicleOilLevel', 'GetVehicleRoofLivery', 'GetVehicleWheelHealth', 'GetVehicleWheelSize',
    'GetVehicleWheelType', 'GetVehicleWheelWidth', 'StartParticleFxLoopedAtCoord', 'StartParticleFxLoopedOnEntity',
    'StartParticleFxLoopedOnEntityBone', 'StartParticleFxNonLoopedAtCoord', 'StartParticleFxNonLoopedOnEntity',
    'StartParticleFxNonLoopedOnPedBone',
}) do
    if _G[name] == nil then _G[name] = function() return 0 end end
end
