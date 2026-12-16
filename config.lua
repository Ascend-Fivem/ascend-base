Ascend = {}
Ascend.Config = {}

Ascend.Config.MaxPlayers = GetConvarInt('sv_maxclients', 48) -- Gets max players from config file, default 48
Ascend.Config.DefaultSpawn = vector4(-1035.71, -2731.87, 12.86, 0.0)
Ascend.Config.UpdateInterval = 5                             -- how often to update player data in minutes
Ascend.Config.StatusInterval = 5000                          -- how often to check hunger/thirst status in milliseconds

Ascend.Config.Money = {}
Ascend.Config.Money.MoneyTypes = { cash = 500, bank = 5000, crypto = 0 } -- type = startamount - Add or remove money types for your server (for ex. blackmoney = 0), remember once added it will not be removed from the database!
Ascend.Config.Money.DontAllowMinus = { 'cash', 'crypto' }                -- Money that is not allowed going in minus
Ascend.Config.Money.MinusLimit = -5000                                   -- The maximum amount you can be negative
Ascend.Config.Money.PayCheckTimeOut = 10                                 -- The time in minutes that it will give the paycheck
Ascend.Config.Money.PayCheckSociety = false                              -- If true paycheck will come from the society account that the player is employed at, requires qb-management

Ascend.Config.Player = {}
Ascend.Config.Player.HungerRate = 4.2 -- Rate at which hunger goes down.
Ascend.Config.Player.ThirstRate = 3.8 -- Rate at which thirst goes down.
Ascend.Config.Player.Bloodtypes = {
    'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-',
}

Ascend.Config.Player.PlayerDefaults = {
    citizenid = function() return Ascend.Player.CreateCitizenId() end,
    cid = 1,
    money = function()
        local moneyDefaults = {}
        for moneytype, startamount in pairs(Ascend.Config.Money.MoneyTypes) do
            moneyDefaults[moneytype] = startamount
        end
        return moneyDefaults
    end,
    optin = true,
    charinfo = {
        firstname = 'Firstname',
        lastname = 'Lastname',
        birthdate = '00-00-0000',
        gender = 0,
        nationality = 'USA',
        phone = function() return Ascend.Functions.CreatePhoneNumber() end,
        account = function() return Ascend.Functions.CreateAccountNumber() end
    },
    job = {
        name = 'unemployed',
        label = 'Civilian',
        payment = 10,
        type = 'none',
        onduty = false,
        isboss = false,
        grade = {
            name = 'Freelancer',
            level = 0
        }
    },
    gang = {
        name = 'none',
        label = 'No Gang Affiliation',
        isboss = false,
        grade = {
            name = 'none',
            level = 0
        }
    },
    metadata = {
        hunger = 100,
        thirst = 100,
        stress = 0,
        isdead = false,
        inlaststand = false,
        armor = 0,
        ishandcuffed = false,
        tracker = false,
        injail = 0,
        jailitems = {},
        status = {},
        phone = {},
        rep = {},
        currentapartment = nil,
        callsign = 'NO CALLSIGN',
        bloodtype = function() return Ascend.Config.Player.Bloodtypes[math.random(1, #Ascend.Config.Player.Bloodtypes)] end,
        fingerprint = function() return Ascend.Player.CreateFingerId() end,
        walletid = function() return Ascend.Player.CreateWalletId() end,
        criminalrecord = {
            hasRecord = false,
            date = nil
        },
        licences = {
            driver = true,
            business = false,
            weapon = false
        },
        inside = {
            house = nil,
            apartment = {
                apartmentType = nil,
                apartmentId = nil,
            }
        },
        phonedata = {
            SerialNumber = function() return Ascend.Player.CreateSerialNumber() end,
            InstalledApps = {}
        }
    },
    position = Ascend.Config.DefaultSpawn,
    items = {},
}

Ascend.Config.Server = {}                                    -- General server config
Ascend.Config.Server.Closed = false                          -- Set server closed (no one can join except people with ace permission 'qbadmin.join')
Ascend.Config.Server.ClosedReason = 'Server Closed'          -- Reason message to display when people can't join the server
Ascend.Config.Server.Uptime = 0                              -- Time the server has been up.
Ascend.Config.Server.Whitelist = false                       -- Enable or disable whitelist on the server
Ascend.Config.Server.WhitelistPermission = 'admin'           -- Permission that's able to enter the server when the whitelist is on
Ascend.Config.Server.PVP = true                              -- Enable or disable pvp on the server (Ability to shoot other players)
Ascend.Config.Server.Discord = ''                            -- Discord invite link
Ascend.Config.Server.CheckDuplicateLicense = true            -- Check for duplicate rockstar license on join
Ascend.Config.Server.Permissions = { 'god', 'admin', 'mod' } -- Add as many groups as you want here after creating them in your server.cfg

Ascend.Config.Commands = {}                                  -- Command Configuration
Ascend.Config.Commands.OOCColor = { 255, 151, 133 }          -- RGB color code for the OOC command

Ascend.Config.Notify = {}

Ascend.Config.Notify.NotificationStyling = {
    group = false,      -- Allow notifications to stack with a badge instead of repeating
    position = 'right', -- top-left | top-right | bottom-left | bottom-right | top | bottom | left | right | center
    progress = true     -- Display Progress Bar
}

-- These are how you define different notification variants
-- The "color" key is background of the notification
-- The "icon" key is the css-icon code, this project uses `Material Icons` & `Font Awesome`
Ascend.Config.Notify.VariantDefinitions = {
    success = {
        classes = 'success',
        icon = 'check_circle'
    },
    primary = {
        classes = 'primary',
        icon = 'notifications'
    },
    warning = {
        classes = 'warning',
        icon = 'warning'
    },
    error = {
        classes = 'error',
        icon = 'error'
    },
    police = {
        classes = 'police',
        icon = 'local_police'
    },
    ambulance = {
        classes = 'ambulance',
        icon = 'fas fa-ambulance'
    }
}
