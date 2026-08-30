# BANK_MIGRATION.md

## From vanilla DataStore
```lua
-- before
local ok, d = pcall(function() return ds:GetAsync(k) end)

-- after
local bank = require(ServerScriptService.Lib.bank.bank)
local data = bank.new("PlayerData", {coin=0})
data:load(plr)
```

## From teddy-dependent bank to standalone bank

Old version required teddy:
```lua
local teddy = require(...)
local bank = require(...)
local data = bank.new("Data", {}, teddy)
```

New version is standalone - no teddy needed:
```lua
local bank = require(ServerScriptService.Lib.bank.bank)
local data = bank.new("Data", {})
```

Private functions now embedded:
- waitBudget() <- teddy:_waitBudget
- calcDelay() <- teddy:_delay
- withRetry() <- teddy:_run pcall logic

## From ProfileService
| ProfileService | bank |
|---|---|
| Profile.Data.Coin | data:get(plr,"coin") |
| Profile.Data.Coin += 100 | data:add(plr,"coin",100) |
