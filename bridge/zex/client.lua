-- zex_hud and zex_death ask these questions to zexframework. When it's off, ascend-base answers.
if GetResourceState('zexframework') == 'started' then return end

local LABELS = { money = 'Cash', bank = 'Bank' }
local ACCOUNTS = { cash = 'money', bank = 'bank' }

local answers = {}

function answers.GetLanguage() return 'en' end

---@param amount number
---@return string
function answers.FormatMoney(amount)
    amount = math.floor(tonumber(amount) or 0)
    local digits = tostring(math.abs(amount)):reverse():gsub('(%d%d%d)', '%1,'):reverse():gsub('^,', '')

    return ('%s$%s'):format(amount < 0 and '-' or '', digits)
end

function answers.HasArrived() return LocalPlayer.state.isLoggedIn == true end

function answers.IsDead() return Ascend.Functions.IsDead() end

function answers.GetStatuses()
    local metadata = Ascend.PlayerData.metadata

    return metadata and { hunger = metadata.hunger, thirst = metadata.thirst } or {}
end

function answers.GetPlayerData()
    local money = Ascend.PlayerData.money
    if not money then return end

    return { accounts = { money = money.cash, bank = money.bank }, accountLabels = LABELS }
end

for name, answer in pairs(answers) do
    AddEventHandler('__cfx_export_zexframework_' .. name, function(give) give(answer) end)
end

local last = {}

local function remember(money)
    for account in pairs(ACCOUNTS) do last[account] = money[account] end
end

AddEventHandler('Ascend:Client:OnPlayerLoaded', function()
    local player = answers.GetPlayerData()
    if not player then return end

    remember(Ascend.PlayerData.money)
    TriggerEvent('zex:onPlayerLoaded', player)
end)

AddEventHandler('Ascend:Client:OnPlayerUpdated', function(key, value)
    if key == 'money' then
        for account, name in pairs(ACCOUNTS) do
            local change = (value[account] or 0) - (last[account] or 0)
            if change ~= 0 then TriggerEvent('zex:onAccountMoney', name, value[account], change) end
        end

        remember(value)
    elseif key == 'metadata' then
        TriggerEvent('zex:onStatus')
    end
end)
