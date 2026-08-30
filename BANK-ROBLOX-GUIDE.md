# BANK_ROBLOX_GUIDE.md

## Where to put it? ServerScriptService only!

Do NOT put in ReplicatedStorage. bank is server-only.

Rojo:
```json
{
  "ServerScriptService": {
    "Lib": {
      "bank": { "$path": "bank" }
    }
  }
}
```

## Usage

```lua
local bank = require(game.ServerScriptService.Lib.bank.bank)
local data = bank.new("PlayerData", {coin=0, lvl=1})

Players.PlayerAdded:Connect(function(plr)
  local d = data:load(plr)
  -- leaderstats
  local ls = Instance.new("Folder"); ls.Name="leaderstats"; ls.Parent=plr
  local v = Instance.new("IntValue"); v.Name="Coins"; v.Value=d.coin; v.Parent=ls

  data:on("set", function(p,k,val)
    if p==plr and k=="coin" then v.Value = val end
  end)
end)

workspace.Part.Touched:Connect(function(hit)
  local plr = Players:GetPlayerFromCharacter(hit.Parent)
  if plr then data:add(plr,"coin",10) end
end)
```

## Testing
Enable `Enable Studio Access to API Services` in Game Settings.

## bank vs teddy
- teddy: general task manager
- bank: player DataStore, optimized for currency
- Use both if you want, no conflict - bank is now standalone.
