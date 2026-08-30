# BANK_QUICK_REF.md

## Create
```lua
local bank = require(game.ServerScriptService.Lib.bank.bank)
local data = bank.new("PlayerData", {coin = 0})
```

## Core API (7 functions)
| Func | Syntax | Desc |
|------|--------|------|
| get | data:get(plr,key) | Get value |
| set | data:set(plr,key,val) | Set, if val=nil -> check exists |
| add | data:add(plr,key,n) | +n, if n=nil -> has |
| sub | data:sub(plr,key,n) | -n, if n=nil -> has |
| mul | data:mul(plr,key,n) | *n, if n=nil -> has |
| div | data:div(plr,key,n) | /n, if n=nil -> has |
| has | data:has(plr,key,[n]) | exists? or >=n? |

## Events
```lua
data:on("load", function(plr, tbl) end)
data:on("save", function(plr, tbl) end)
data:on("set", function(plr, key, val) end)
```

## Examples
```lua
if data:has(plr, "coin", 100) then
  data:sub(plr, "coin", 100)
end
data:mul(plr, "coin", 2) -- x2 event
if data:add(plr, "coin") then print("exists") end
```
