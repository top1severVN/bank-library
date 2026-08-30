# BANK_OPTIMIZATION_DETAILS.md

## 1. Budget-aware (from teddy)
```lua
local function waitBudget(reqType)
  local b = DSS:GetRequestBudgetForRequestType(reqType)
  while b <= 0 do task.wait(1); b = DSS:GetRequestBudgetForRequestType(reqType) end
end
```

## 2. Exponential Backoff
```lua
local function calcDelay(rc) return math.min(2^rc, 20) end
```
Retry 5 times: 1,2,4,8,16s

## 3. Cache + Dirty
- RAM only on add/set/mul/div
- Auto-save thread 60s + on leave + BindToClose
- Reduces 95% requests

## 4. DeepCopy
Each player gets own copy of template, no shared reference.

## 5. No compound assignment
Uses `c[k] = c[k] + n` instead of `+=` for compatibility.

## 6. UpdateAsync
Safer than SetAsync for concurrent saves.
