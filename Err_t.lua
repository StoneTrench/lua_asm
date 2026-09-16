---@class Err_t
local Err_t = {
	__name = "Err_t",

	---@private
	---@type string
	_msg = nil,
}
Err_t.__index = Err_t

local native_setmeta = _G.setmetatable
local native_getmeta = _G.getmetatable
local native_tostring = _G.tostring
local native_format = _G.string.format
local native_type = _G.type

function Err_t:__tostring()
	return native_tostring(self._msg or "missing error body")
end

---@param format any
---@return Err_t new
function Err_t.new(format, ...)
	local res = native_setmeta({}, Err_t)
	res._msg = native_tostring(format)
	if select("#", ...) > 0 then
		res._msg = native_format(res._msg, ...)
	end
	return res
end

---@param level integer? Equal to `1` by default, same as [`error`](command:extension.lua.doc?["en-us/54/manual.html/pdf-error"])
---@return Err_t self
function Err_t:append_trace(level)
	if native_type(level) ~= "number" then
		level = 1
	end
	if native_type(debug) ~= "table" then
		return self
	end
	if native_type(debug.traceback) ~= "function" then
		return self
	end
	return self:append("\n" .. native_tostring(debug.traceback(nil, level + 1)))
end

function Err_t.typeof(o)
	return native_getmeta(o) == Err_t
end

---@param other Err_t
---@return Err_t self
function Err_t:join(other)
	self._msg = native_tostring(self) .. "\n" .. native_tostring(other)
	return self
end

---@param format string
---@return Err_t self
function Err_t:prepend(format, ...)
	self._msg = native_format(format, ...) .. native_tostring(self)
	return self
end

---@param format string
---@return Err_t self
function Err_t:append(format, ...)
	self._msg = native_tostring(self) .. native_format(format, ...)
	return self
end

function Err_t:throw()
	error(native_tostring(self), 2)
end

return Err_t
