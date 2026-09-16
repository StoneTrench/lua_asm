local LuaFactory_t      = require "LuaFactory_t"
local LVMState_t        = require "LVMState_t"
local Err_t             = require "Err_t"

---@class LVMFactory_t
local LVMFactory_t      = {
	__name = "LVMFactory_t",

	---@private
	---@type LVMState_t
	_curr_state = nil,
	---@private
	---@type LuaFactory_t
	_curr = nil,
	---@private
	---@type table<integer, boolean>
	_allowed_jumps = nil,
	---@type LVMConfig_t
	Config = nil,

	---@type integer
	REG_RIP = nil,
	---@type integer
	REG_RSP = nil,
	---@type integer
	REG_RBP = nil,
}
LVMFactory_t.__index    = LVMFactory_t

local NAME_MEMORY       = "M"
local NAME_KEEP_RUNNING = "H"
local NAME_ERR_MEM_ACC  = "ERR_MREAD"
local NAME_tostring     = "f2S"
local NAME_error        = "fe"

---@class LVMFactory_t.Group
---@field ref_count integer
---@field start integer
---@field stop integer
---@field body string

---@param config LVMConfig_t
---@return LVMFactory_t
function LVMFactory_t.new(config)
	local res = setmetatable({}, LVMFactory_t)
	res.Config = config
	return res
end

---@nodiscard
---@param program string
---@return string lua
---@return Err_t? err
function LVMFactory_t:produce(program)
	local group, used_regs, err = self:_process_labels(program)
	if err then
		return "", err
	end

	local chunk, err = self:_emit_code(program, group, used_regs)
	if err then
		return "", err
	end

	-- chunk = chunk:gsub("%s%s+", " ")

	return chunk
end

---@private
---@param program string
---@return LVMFactory_t.Group[] groups
---@return table<integer, boolean> used_regs
---@return Err_t? err
function LVMFactory_t:_process_labels(program)
	local state = LVMState_t.new(program, self.Config)

	---@type table<integer, integer>
	local labels = {}
	local used_regs = {}

	while not state:is_end_of_program() do
		local params, instr, err = state:consume_instr()
		if err then
			return {}, {}, err
		end
		for i = 1, #instr.param_types do
			local p_type = instr.param_types[i]
			local p = params[i + 1] -- params includes the op_code
			if p_type == self.Config.ETypes.pos then
				labels[p] = (labels[p] or 0) + 1
				p = state:get_pos()
				if not state:is_end_of_program() then
					labels[p] = (labels[p] or 0) + 1
				end
			elseif p_type == self.Config.ETypes.reg then
				used_regs[p] = true
			end
		end
	end
	local _p = state:get_pos()
	if not labels[_p] then
		labels[_p] = 0
	end
	if not labels[0] then
		labels[0] = 0
	end

	-- create groups of the instructions between label positions
	--   sort the labels

	local sorted_labels = {}
	for key in pairs(labels) do
		sorted_labels[#sorted_labels + 1] = key
	end
	table.sort(sorted_labels, function(a, b)
		return a < b
	end)

	--   slice the program

	self._allowed_jumps = {}

	---@type LVMFactory_t.Group[]
	local groups = {}
	for i = 1, (#sorted_labels - 1) do
		local start, stop = sorted_labels[i], sorted_labels[i + 1]
		self._allowed_jumps[start] = true
		self._allowed_jumps[stop] = true
		groups[i] = {
			ref_count = labels[start],
			start = start,
			stop = stop,
			body = state:slice_program(start, stop)
		}
	end

	--   sort slices based on number of reference count
	table.sort(groups, function(a, b)
		return a.ref_count > b.ref_count
	end)

	return groups, used_regs
end

---@private
---@param program string
---@param groups LVMFactory_t.Group[]
---@param used_regs table<integer, boolean>
---@return string lua
---@return Err_t? err
function LVMFactory_t:_emit_code(program, groups, used_regs)
	local REG_COUNT = #self.Config.regs
	local MAX_POINTER = self.Config.size_memory - 1

	local fac = LuaFactory_t.new()

	fac:write_fmt("local %s={}", NAME_MEMORY)
	fac:newline()
	fac:write_fmt("for i=1,%d do %s[i]=0 end", self.Config.size_memory, NAME_MEMORY)
	fac:newline()
	fac:write("local ")
	local _fac_regs = fac:child()
	fac:write("=")
	local _fac_reg_vals = fac:child()
	for index, value in ipairs(self.Config.regs) do
		local op_code = index - 1
		if value.flags["rsp"] then
			self.REG_RSP = op_code
			used_regs[op_code] = true
		elseif value.flags["rbp"] then
			self.REG_RBP = op_code
			used_regs[op_code] = true
		elseif value.flags["rpc"] or value.flags["rip"] or value.flags["pos"] then
			self.REG_RIP = op_code
			used_regs[op_code] = true
		end

		if used_regs[op_code] then
			_fac_regs:write(value.mnemonic)

			if op_code == self.REG_RSP then
				_fac_reg_vals:write(MAX_POINTER)
			elseif op_code == self.REG_RBP then
				_fac_reg_vals:write(MAX_POINTER)
			else
				_fac_reg_vals:write(0)
			end
			if index ~= REG_COUNT then
				_fac_regs:write(",")
				_fac_reg_vals:write(",")
			end
		end
	end
	fac:newline()
	fac:write_fmt("local %s=true", NAME_KEEP_RUNNING)
	fac:newline()
	fac:write_fmt("local %s=%q", NAME_ERR_MEM_ACC,
		"memory access violation, pointer was outside the bounds of the memory: ")
	fac:newline()
	fac:write_fmt("local %s=tostring", NAME_tostring)
	fac:newline()
	fac:write_fmt("local %s=error", NAME_error)
	fac:newline()

	local _fac_main_loop = fac:child_while_loop(NAME_KEEP_RUNNING)
	_fac_main_loop:newline()

	local REG_RIP_NAME, err = self.Config:get_reg_name(self.REG_RIP)
	if err then
		return "", err
	end

	local labels = {}
	for i, value in ipairs(groups) do
		labels[i] = tostring(value.start) .. "==" .. REG_RIP_NAME
	end

	-- State machine groups
	local _fac_breaker_loop = _fac_main_loop:child_while_loop()
	_fac_breaker_loop:newline()
	local _fac_arr_sm = { _fac_breaker_loop:child_if_stmt(labels, true) }
	_fac_arr_sm[#_fac_arr_sm]:write_fmt(
		"%s(%q..%s)",
		NAME_error,
		"invalid jump occured, cannot find label for: ",
		REG_RIP_NAME
	)
	_fac_breaker_loop:newline()
	_fac_breaker_loop:write("break")
	_fac_breaker_loop:newline()
	_fac_main_loop:newline()

	self._curr_state = LVMState_t.new(program, self.Config)

	for i = 1, (#_fac_arr_sm - 1) do
		local group = groups[i]
		local _fac_g = _fac_arr_sm[i]
		self._curr = _fac_g

		_fac_g:newline()

		print(group.ref_count)

		if #group.body > 0 then
			err = self._curr_state:goto_pos(group.start)
			if err then
				return "", err
			end
			while self._curr_state:get_pos() < group.stop do
				local params, instr, err = self._curr_state:consume_instr()
				if err then
					return "", err
				end
				if instr.fn_to_lua ~= nil then
					local ok, err = pcall(instr.fn_to_lua, self._curr_state, self, table.unpack(params))
					if not ok then
						return "", Err_t.new(err):prepend("error occured while converting instruction (%s) to lua: ", instr.mnemonic)
					end
				end
			end
		end

		_fac_g:write_fmt(" %s = %d ", REG_RIP_NAME, group.stop)
		_fac_g:newline()
		_fac_g:freeze()
	end

	return tostring(fac)
end

---@param reg integer
---@param force boolean
function LVMFactory_t:h_reg_assign(reg, force)
	if not force then
		if self.REG_RIP == reg then
			error(Err_t.new("cannot assign to the program counter, only the cpu has write permission"):append_trace(2))
		end
	end
	local name, err = self.Config:get_reg_name(reg)
	if err then
		error(err)
	end
	self._curr:write_fmt(name)
	self._curr:write("=")
end

---@param reg integer
function LVMFactory_t:h_reg_get(reg)
	if reg == self.REG_RIP then
		self._curr:write(self._curr_state:get_pos())
		self._curr:space()
		return
	end
	local name, err = self.Config:get_reg_name(reg)
	if err then
		error(err)
	end
	self._curr:write_fmt(name)
	self._curr:space()
end

function LVMFactory_t:h_break()
	self._curr:write(" break "):freeze()
end

function LVMFactory_t:h_halt()
	self._curr:write_fmt(" %s=false", NAME_KEEP_RUNNING)
	self:h_break()
end

function LVMFactory_t:h_end()
	local p = self._curr:parent()
	if p then
		self._curr = p
	end
end

function LVMFactory_t:h_begin()
	self._curr = self._curr:child()
end

---@param lua string
function LVMFactory_t:h_debug(lua)
	-- self._curr:write_fmt(" print(%s)", lua)
end

---@param reg_dst integer
---@param reg_src integer
---@param force boolean
function LVMFactory_t:h_reg_move(reg_dst, reg_src, force)
	self:h_reg_assign(reg_dst, force)
	self:h_reg_get(reg_src)
end

---@param pos integer
function LVMFactory_t:h_jump(pos)
	if not self._allowed_jumps[pos] then
		error("invalid jump location, no group starts with: " .. tostring(pos))
	end
	self:h_reg_set(self.REG_RIP, pos, true)
	self:h_break()
end

---@param reg_left integer
---@param op string
---@param reg_right integer
function LVMFactory_t:h_begin_branch_binop(reg_left, op, reg_right)
	self._curr:write(" if ")
	self:h_reg_get(reg_left)
	self._curr:write(op)
	self:h_reg_get(reg_right)
	self._curr:write(" then ")
	local chld = self._curr:child()
	self._curr:write(" end ")
	self._curr = chld
	self._curr:space()
end

---@param reg_left integer
---@param op string
---@param val_right number
function LVMFactory_t:h_begin_branch_binop_const(reg_left, op, val_right)
	self._curr:write(" if ")
	self:h_reg_get(reg_left)
	self._curr:write(op)
	self._curr:write(val_right)
	self._curr:write(" then ")
	local chld = self._curr:child()
	self._curr:write(" end ")
	self._curr = chld
	self._curr:space()
end

---@param reg_dst integer
---@param reg_left integer
---@param op string
---@param reg_right integer
---@param force boolean
function LVMFactory_t:h_reg_binop(reg_dst, reg_left, op, reg_right, force)
	self:h_reg_assign(reg_dst, force)
	self:h_reg_get(reg_left)
	self._curr:write(op)
	self:h_reg_get(reg_right)
	self._curr:space()
end

---@param reg_dst integer
---@param reg_left integer
---@param op string
---@param val_right number
---@param force boolean
function LVMFactory_t:h_reg_binop_const_right(reg_dst, reg_left, op, val_right, force)
	self:h_reg_assign(reg_dst, force)
	self:h_reg_get(reg_left)
	self._curr:write(op)
	self._curr:write(val_right)
	self._curr:space()
end

---@param reg_dst integer
---@param val_left number
---@param op string
---@param reg_right integer
---@param force boolean
function LVMFactory_t:h_reg_binop_const_left(reg_dst, val_left, op, reg_right, force)
	self:h_reg_assign(reg_dst, force)
	self._curr:write(val_left)
	self._curr:write(op)
	self:h_reg_get(reg_right)
	self._curr:space()
end

---@param reg_dst integer
---@param val number
---@param force boolean
function LVMFactory_t:h_reg_set(reg_dst, val, force)
	self:h_reg_assign(reg_dst, force)
	self._curr:write(val)
	self._curr:space()
end

---@param reg_ptr integer
---@param offst integer?
---@param count integer?
function LVMFactory_t:h_mem_validate(reg_ptr, offst, count)
	--[[
	
	STACK[ 0 0 0 0 0 0 1 1 ]
									 ^
	
	]]

	local name, err = self.Config:get_reg_name(reg_ptr)
	if err then
		error(err)
	end
	count = count or 0
	self._curr:write_fmt(
		" if 0>%s+%d or %d<=%s+%d then %s(%s..%s(%s))end ",
		name, count, self.Config.size_memory, name, count,
		NAME_error,
		NAME_ERR_MEM_ACC,
		NAME_tostring,
		name
	)
end

---@param reg_ptr integer
---@param cnst_offst integer?
function LVMFactory_t:h_mem_read(reg_ptr, cnst_offst)
	local name, err = self.Config:get_reg_name(reg_ptr)
	if err then
		error(err)
	end
	cnst_offst = cnst_offst or 0
	cnst_offst = cnst_offst + 1
	self._curr:write_fmt("%s[%s+%d] ", NAME_MEMORY, name, cnst_offst)
end

---@param reg_ptr integer
---@param cnst_offst integer?
function LVMFactory_t:h_mem_write(reg_ptr, cnst_offst)
	local name, err = self.Config:get_reg_name(reg_ptr)
	if err then
		error(err)
	end
	cnst_offst = cnst_offst or 0
	cnst_offst = cnst_offst + 1
	self._curr:write_fmt(" %s[%s+%d]=", NAME_MEMORY, name, cnst_offst)
end

---@param ... number reg_src
function LVMFactory_t:h_push(...)
	local args = { ... }
	if #args == 0 then
		return
	end

	for i, reg_ptr in ipairs(args) do
		self:h_mem_write(self.REG_RSP, -i + 1)
		self:h_reg_get(math.floor(reg_ptr))
	end
	self:h_reg_binop_const_right(self.REG_RSP, self.REG_RSP, "-", #args, true)
	self:h_mem_validate(self.REG_RSP)
end

---@param force boolean
---@param ... number reg_src
function LVMFactory_t:h_pop(force, ...)
	local args = { ... }
	if #args == 0 then
		return
	end

	for i, reg_ptr in ipairs(args) do
		self:h_reg_assign(math.floor(reg_ptr), force)
		self:h_mem_read(self.REG_RSP, i)
	end
	self:h_reg_binop_const_right(self.REG_RSP, self.REG_RSP, "+", #args, true)
	self:h_mem_validate(self.REG_RSP)
end

return LVMFactory_t
