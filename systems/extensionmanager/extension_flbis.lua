-- Forever Leveling BiS extension for Vendor.
-- Uses only the addon's public API (ForeverLevelingBiS_API, see its API.md).
local _, Addon = ...

local ADDON = "ForeverLevelingBiS"

-- Vendor only sets the item environment on the registered functions, not on this
-- helper, so they must read Link and pass it in.
-- true = upgrade, false = confirmed not an upgrade, nil = can't tell.
-- nil covers: not gear, can't wear it yet, armor type filtered out, still loading.
local function judge(link)
    local api = ForeverLevelingBiS_API
    if not link or not api or (api.version or 1) < 4 then return nil end

    local gain, loading = api.GetGain(link, nil, { carried = true })
    if loading or gain == nil then return nil end
    return gain >= api.UPGRADE_GAIN
end

local function isUpgrade()
    return judge(Link) == true
end

-- Deliberately not the same as "not isUpgrade()", so unknown items are never sold.
local function isNotUpgrade()
    return judge(Link) == false
end

-- Vendor caches results, so clear them when the BiS addon's answers change.
local pending = false
local function hookChanges()
    local api = ForeverLevelingBiS_API
    if not api or not api.OnChanged then return end

    api.OnChanged(function()
        if pending then return end
        pending = true
        C_Timer.After(1, function()
            pending = false
            Addon:ClearItemResultCache("Forever Leveling BiS changed")
        end)
    end)
end

local supported = { Forever=true }

Addon.Systems.ExtensionManager:AddInternalExtension(ADDON, {
    Source = "FLB",
    Addon = ADDON,
    Version = 1.0,
    Register = hookChanges,

    Functions =
    {
        {
            Name = "IsUpgrade",
            Supported = supported,
            Function = isUpgrade,
            Documentation = "True if Forever Leveling BiS rates the item an upgrade for your main spec.",
        },
        {
            Name = "IsNotUpgrade",
            Supported = supported,
            Function = isNotUpgrade,
            Documentation = "True only if Forever Leveling BiS confirms the item is not an upgrade for your main spec.",
        },
    },

    Rules =
    {
        {
            Id = "isupgrade",
            Type = "Keep",
            Name = "Leveling BiS - Items that are upgrades",
            Supported = supported,
            Description = "Equipment that Forever Leveling BiS considers an upgrade for your main spec.",
            Script = "IsEquipment and FLB_IsUpgrade()",
            Order = 1000,
        },
        {
            Id = "isnotupgrade",
            Type = "Sell",
            Name = "Leveling BiS - Items that are not upgrades",
            Supported = supported,
            Description = "Equipment you can wear now that Forever Leveling BiS says is not an upgrade for your main spec.",
            Script = "IsEquipment and FLB_IsNotUpgrade() and not IsEquipped and not IsUnsellable",
            Order = 1000,
        },
    },
})
