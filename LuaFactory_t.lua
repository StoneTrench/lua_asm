local native_concat = _G.table.concat
local native_unpack = _G.table.unpack
local native_tostring = _G.tostring

---@class LuaFactory_t
local LuaFactory_t = {
	__name = "LuaFactory_t",
	---@private
	---@type LuaFactory_t?
	_parent = nil,
	---@private
	---@type (LuaFactory_t|string)[]
	_body = nil,
	---@private
	---@type boolean
	_freeze = false,
	---@private
	---@type integer
	_indent = nil,
}
LuaFactory_t.__index = LuaFactory_t

---Static function.
---@param indent integer?
---@return LuaFactory_t new
function LuaFactory_t.new(indent)
	local res = setmetatable({}, LuaFactory_t)

	res._body = {}
	res._indent = indent or 0

	return res
end

---Static function.
---@return boolean
function LuaFactory_t.is_typeof(o)
	return getmetatable(o) == LuaFactory_t
end

---Method function.
---@param indent_offset integer?
---@return LuaFactory_t new
function LuaFactory_t:child(indent_offset)
	indent_offset = indent_offset or 0
	local child = LuaFactory_t.new(self._indent + indent_offset)
	self._body[#self._body + 1] = child
	child._parent = self
	return child
end

---@return boolean
function LuaFactory_t:is_frozen()
	if self._freeze then
		return true
	end
	if self._parent then
		return self._parent:is_frozen()
	end
	return false
end

function LuaFactory_t:freeze()
	self._freeze = true
end

---Method function.
---@return LuaFactory_t?
function LuaFactory_t:parent()
	return self._parent
end

---Method function.
---@param x any
---@return self
function LuaFactory_t:write(x)
	if self:is_frozen() then
		return self
	end
	local last = self._body[#self._body]
	if #self._body == 0 or LuaFactory_t.is_typeof(last) then
		last = {}
		self._body[#self._body + 1] = last
	end
	last[#last + 1] = tostring(x)
	return self
end

---Method function.
---@return self
function LuaFactory_t:space()
	return self:write(" ")
end

---Method function.
---@return self
function LuaFactory_t:newline()
	self:write("\n")
	for i = 1, self._indent do
		self:write("\t")
	end
	return self
end

---Method function. [View documents](command:extension.lua.doc?["en-us/54/manual.html/pdf-string.format"])
---@param fmt string
---@param ... any
---@return self
function LuaFactory_t:write_fmt(fmt, ...)
	return self:write(string.format(fmt, ...))
end

---Method function.
---@return LuaFactory_t new
function LuaFactory_t:child_while_loop(cond)
	self:write(" while ")
	self:write(cond or "true")
	return self:child_block(" do ")
end

---Method function.
---@param prefix string
---@return LuaFactory_t new
function LuaFactory_t:child_block(prefix)
	self:write(prefix)
	local res = self:child(1)
	self:write(" end ")
	return res
end

---Method function.
---@param conditions string[]
---@param has_else boolean
---@return LuaFactory_t ... new
function LuaFactory_t:child_if_stmt(conditions, has_else)
	if #conditions == 0 then
		return self:child_block(" do ")
	end
	local res = {}
	local cond_count = #conditions
	for i, cond in ipairs(conditions) do
		self:write("if ")
		self:write(cond)
		self:write(" then ")
		res[i] = self:child()
		if i ~= cond_count then
			self:write(" else")
		end
	end
	if has_else then
		self:write(" else ")
		res[#res + 1] = self:child()
	end
	self:write(" end ")
	return native_unpack(res)
end

function LuaFactory_t:__tostring()
	local res = {}

	for i, value in ipairs(self._body) do
		if LuaFactory_t.is_typeof(value) then
			res[i] = native_tostring(value)
		else
			---@diagnostic disable-next-line: param-type-mismatch
			res[i] = native_concat(value, "")
		end
	end

	return native_concat(res, "")
end

return LuaFactory_t
