
-- ============================================
-- bank.lua - Standalone DataStore Library
-- Built with core ideas from teddy.lua v2.1
-- NO external dependency, all teddy logic is now private
-- API: lowercase, short: get,set,add,sub,mul,div,has,save,load
-- ============================================

local bank = {}
bank.__index = bank

local DSS = game:GetService("DataStoreService")
local Players = game:GetService("Players")

-- ============================================
-- PRIVATE: Extracted from teddy.lua
-- 1. Budget check  2. Backoff retry  3. Safe async call
-- ============================================
local ReqType = Enum.DataStoreRequestType

local function waitBudget(reqType)
	-- private: copy tu teddy _waitBudget
	local budget = DSS:GetRequestBudgetForRequestType(reqType)
	while budget <= 0 do
		task.wait(1)
		budget = DSS:GetRequestBudgetForRequestType(reqType)
	end
end

local function calcDelay(rc, bo)
	-- private: copy tu teddy _delay logic
	if bo == nil or bo == false then
		return 1 -- fixed 1s
	end
	if bo == true then
		-- default exponential backoff: 1, 2, 4, 8...
		return math.min(2 ^ rc, 20)
	end
	if type(bo) == "table" then
		return bo[rc] or 1
	end
	return 1
end

local function withRetry(fn, reqType, maxRetries, backoff)
	-- private: core cua teddy: retry + budget + pcall giu yielding
	maxRetries = maxRetries or 5
	local rc = 0
	while true do
		waitBudget(reqType)
		local ok, res = pcall(fn)
		if ok then
			return true, res
		end
		rc = rc + 1
		if rc > maxRetries then
			return false, res
		end
		local delay = calcDelay(rc, backoff)
		task.wait(delay)
	end
end

local function deepCopy(t)
	if type(t) ~= "table" then return t end
	local c = {}
	for k,v in pairs(t) do
		c[k] = deepCopy(v)
	end
	return c
end

local function getId(plr)
	if typeof(plr) == "Instance" then
		return plr.UserId
	end
	return plr
end

-- ============================================
-- PUBLIC: new
-- ============================================
function bank.new(name, tpl)
	local self = setmetatable({}, bank)
	self.name = name
	self.tpl = tpl or {}
	self.c = {} -- cache
	self.m = {} -- meta dirty
	self.ds = DSS:GetDataStore(name)
	self.cb = {}

	task.spawn(function()
		while true do
			task.wait(60)
			for uid, meta in pairs(self.m) do
				if meta.dirty then
					local plr = Players:GetPlayerByUserId(uid)
					if plr then
						self:save(plr)
					end
				end
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(plr)
		self:save(plr)
		self.c[plr.UserId] = nil
		self.m[plr.UserId] = nil
	end)

	game:BindToClose(function()
		for uid, _ in pairs(self.c) do
			local plr = Players:GetPlayerByUserId(uid)
			if plr then
				self:save(plr)
			end
			task.wait(0.3)
		end
	end)

	return self
end

function bank:on(ev, fn) self.cb[ev] = fn end
function bank:_emit(ev, ...)
	local fn = self.cb[ev]
	if fn then task.spawn(fn, ...) end
end

-- ============================================
-- PRIVATE DS WRAPPERS (from teddy dsget/dsupdate)
-- ============================================
function bank:_dsget(key)
	return withRetry(function()
		return self.ds:GetAsync(key)
	end, ReqType.GetAsync, 5, true)
end

function bank:_dsupdate(key, transformFn)
	return withRetry(function()
		return self.ds:UpdateAsync(key, transformFn)
	end, ReqType.UpdateAsync, 5, true)
end

-- ============================================
-- LOAD
-- ============================================
function bank:load(plr)
	local uid = getId(plr)
	if self.c[uid] then return self.c[uid] end

	local ok, data = self:_dsget(tostring(uid))
	local final
	if ok and data and type(data) == "table" then
		final = deepCopy(self.tpl)
		for k,v in pairs(data) do final[k] = v end
	else
		final = deepCopy(self.tpl)
	end

	self.c[uid] = final
	self.m[uid] = { dirty = false }
	self:_emit("load", plr, final)
	return final
end

function bank:_get(plr)
	local uid = getId(plr)
	local cache = self.c[uid]
	if not cache then cache = self:load(plr) end
	return cache, uid
end

function bank:has(plr, k, n)
	if k == nil then return false end
	local c = self:_get(plr)
	if c == nil then return false end
	local v = c[k]
	if v == nil then return false end
	if n == nil then return true end
	if type(v) == "number" and type(n) == "number" then
		return v >= n
	end
	return true
end

function bank:get(plr, k)
	if k == nil then return nil end
	local c = self:_get(plr)
	return c[k]
end

function bank:set(plr, k, v)
	if k == nil then return false end
	if v == nil then return self:has(plr, k) end
	local c, uid = self:_get(plr)
	c[k] = v
	if self.m[uid] then self.m[uid].dirty = true end
	self:_emit("set", plr, k, v)
	return true
end

function bank:add(plr, k, n)
	if k == nil then return false end
	if n == nil then return self:has(plr, k) end
	local c, uid = self:_get(plr)
	if type(c[k]) ~= "number" then c[k] = 0 end
	c[k] = c[k] + n
	if self.m[uid] then self.m[uid].dirty = true end
	return c[k]
end

function bank:sub(plr, k, n)
	if k == nil then return false end
	if n == nil then return self:has(plr, k) end
	local c, uid = self:_get(plr)
	if type(c[k]) ~= "number" then c[k] = 0 end
	c[k] = c[k] - n
	if self.m[uid] then self.m[uid].dirty = true end
	return c[k]
end

function bank:mul(plr, k, n)
	if k == nil then return false end
	if n == nil then return self:has(plr, k) end
	local c, uid = self:_get(plr)
	if type(c[k]) ~= "number" then c[k] = 0 end
	c[k] = c[k] * n
	if self.m[uid] then self.m[uid].dirty = true end
	return c[k]
end

function bank:div(plr, k, n)
	if k == nil then return false end
	if n == nil then return self:has(plr, k) end
	if n == 0 then return nil end
	local c, uid = self:_get(plr)
	if type(c[k]) ~= "number" then c[k] = 0 end
	c[k] = c[k] / n
	if self.m[uid] then self.m[uid].dirty = true end
	return c[k]
end

function bank:save(plr)
	local uid = getId(plr)
	local c = self.c[uid]
	if not c then return false end
	local meta = self.m[uid]
	if not meta then return false end
	if not meta.dirty then return true end
	local dataToSave = deepCopy(c)
	local ok, _ = self:_dsupdate(tostring(uid), function(old)
		return dataToSave
	end)
	if ok then
		meta.dirty = false
		self:_emit("save", plr, dataToSave)
	end
	return ok
end

function bank:wipe(plr)
	local uid = getId(plr)
	self.c[uid] = deepCopy(self.tpl)
	if self.m[uid] then self.m[uid].dirty = true end
	self:save(plr)
	return true
end

return bank
