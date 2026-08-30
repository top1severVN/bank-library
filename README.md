# bank.lua 🏦 - Roblox DataStore Library

> **Fast. Safe. Tiny.** Standalone DataStore for Roblox. No dependencies, no `bank.bank.lua`.

Inspired by teddy's core (budget-aware + exponential backoff) but embedded as private functions. You get teddy's reliability without importing teddy.

## Why bank?

Vanilla DataStore is painful:
- Throttled errors
- Manual pcall / retry
- Data loss on concurrent saves
- No cache = wasted requests

bank fixes it with 1 file.

## Installation

### Option A: Rojo (Recommended) - Server only

Repo is just:
```
bank/
├── bank.lua      <-- same as init.lua, backup
├── README.md
├── BANK_QUICK_REF.md
├── BANK_MIGRATION.md
├── BANK_OPTIMIZATION_DETAILS.md
└── BANK_ROBLOX_GUIDE.md
```

In `default.project.json`:
```json
{
  "name": "MyGame",
  "tree": {
    "ServerScriptService": {
      "Lib": {
        "bank": { "$path": "bank" }
      }
    }
  }
}
```

Because the folder contains `init.lua`, Rojo makes it a ModuleScript. In Studio:

```lua
local bank = require(game.ServerScriptService.Lib.bank) -- NOT bank.bank
```

### Option B: Manual Studio
1. Create ModuleScript in `ServerScriptService/Lib/` named `bank`
2. Copy-paste `init.lua` content into it

### Option C: Wally
```toml
[dependencies]
bank = "yourname/bank@1.0.0"
```

## Quick Start

```lua
-- ServerScriptService/Main.server.lua
local bank = require(game.ServerScriptService.Lib.bank)

-- Create a datastore with template
local data = bank.new("PlayerData", {
    coin = 0,
    lvl = 1,
    exp = 0,
    inv = {} -- table is deep-copied per player
})

game.Players.PlayerAdded:Connect(function(plr)
    data:load(plr) -- load or create from template
    print(data:get(plr, "coin")) -- 0
end)

-- Touch part +10 coins
workspace.CoinPart.Touched:Connect(function(hit)
    local plr = game.Players:GetPlayerFromCharacter(hit.Parent)
    if plr then
        data:add(plr, "coin", 10) -- +10, marks dirty
    end
end)
-- No need to call save() - auto every 60s + on leave + BindToClose
```

## API - Short & Fast (lowercase, max 4 chars)

Your request: all lowercase, short names, nil trick for existence check.

```lua
data:get(plr, "coin")          -- get value
data:set(plr, "coin", 100)     -- set = 100
data:add(plr, "coin", 50)      -- +50
data:sub(plr, "coin", 20)      -- -20
data:mul(plr, "coin", 2)       -- *2 (x2 event)
data:div(plr, "coin", 2)       -- /2
data:has(plr, "coin")          -- true/false exists?
data:has(plr, "coin", 100)     -- has >=100?
data:save(plr)                 -- manual save (rarely needed)
data:wipe(plr)                 -- reset to template + save
data:load(plr)                 -- force load
data:on("save", fn)            -- event
```

### Nil trick (your idea)

If 3rd param is nil/missing, it checks existence:

```lua
data:add(plr, "coin") -- nil -> return has(plr,"coin")
data:sub(plr, "coin") -- same
data:mul(plr, "coin") -- same
data:div(plr, "coin") -- same
data:set(plr, "coin") -- same
-- So you don't need has() if you want ultra-fast typing
```

## How it works (from teddy)

1. **Cache + Dirty**: All mutations are RAM only (`self.c[uid]`). Marked dirty, flushed every 60s via UpdateAsync.
2. **Budget-aware**: Before every request, check `GetRequestBudgetForRequestType`. If 0, wait 1s. Never throttled.
3. **Exponential backoff**: On fail, retry 5 times with delay 1,2,4,8,16s (from teddy)
4. **Safe save**: Uses UpdateAsync, not SetAsync, to avoid overwriting.
5. **DeepCopy**: Template is deep-copied per player, no shared reference bug.

## License MIT - Use anywhere
