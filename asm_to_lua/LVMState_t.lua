local Err_t = require "Err_t"
local native_str_unpack = _G.string.unpack
local native_str_sub = _G.string.sub

---@class LVMState_t
local LVMState_t = {
	__name = "LVMState_t",

	---Zero based index number of the program's bytes.
	---@type integer
	_prev_pos = nil,

	---Zero based index number of the program's bytes.
	---@type integer
	_pos = nil,

	---The program.
	---@type string
	_p_str = nil,

	---Size of the program in bytes.
	---@type integer
	_sizeof_p = nil,

	---Assembly configuration.
	---@type LVMConfig_t
	_config = nil,
}
LVMState_t.__index = LVMState_t

---@param program string
---@param config LVMConfig_t
function LVMState_t.new(program, config)
	local o = setmetatable({}, LVMState_t)

	o._p_str = program
	o._prev_pos = 0
	o._pos = 0
	o._sizeof_p = #program;
	o._config = config

	return o
end

---@return integer
---@return Err_t? err
function LVMState_t:get_curr_op_code()
	local is_eop, err = self:is_end_of_program()
	if is_eop then
		return -1, err:append_trace()
	end
	local op_code = native_str_unpack(">" .. self._config.ETypeFMT[self._config.typeof_op_code], self._p_str, self._pos + 1)
	return op_code
end

---@nodiscard
---@return number[] params
---@return LVMConfig_t.Instruction instr
---@return Err_t? err
function LVMState_t:get_curr_instr()
	local op_code, err = self:get_curr_op_code()
	if err then
		return {}, {}, err
	end
	local instr, err = self._config:get_instr(op_code)
	if err then
		return {}, {}, err
	end
	return { native_str_unpack(instr.fmt, self._p_str, self._pos + 1) }, instr
end

---@return integer
function LVMState_t:get_pos()
	return self._pos
end

---@return integer
function LVMState_t:get_prev_pos()
	return self._prev_pos
end

---The program counter value that that a jump with the given offset jumps to from the current position.
---@param offst integer
---@return integer
function LVMState_t:get_jump_pos(offst)
	return self._pos + offst
end

---Checks if the program counter is greater or equal to the size of the program.
---@return boolean has_reached
---@return Err_t err Returns an error value for either case. 
function LVMState_t:is_end_of_program()
	if self._pos >= self._sizeof_p then
		return true, Err_t.new("has reached the end of the program: %d >= %d", self._pos, self._sizeof_p)
	end
	return false, Err_t.new("hasn't reached the end of the program: %d < %d", self._pos, self._sizeof_p)
end

---Relative goto.
---@param ln_offst integer Program offset.
---@return Err_t? err
function LVMState_t:goto_jump(ln_offst)
	return self:goto_pos(self:get_jump_pos(ln_offst))
end

---@param pos integer Program position.
---@return Err_t? err
function LVMState_t:goto_pos(pos)
	if pos < 0 or pos > self._sizeof_p then
		return Err_t.new("goto instructed to go outside the bounds of the program: goto " .. tostring(pos)):append_trace()
	end
	self._prev_pos = self._pos
	self._pos = pos
end

---Goes to the next instruction.
---@nodiscard
---@return Err_t? err
function LVMState_t:goto_next()
	local op_code, err = self:get_curr_op_code()
	if err then
		return err
	end
	local instr, err = self._config:get_instr(op_code)
	if err then
		return err
	end
	return self:goto_pos(self._pos + instr.sizeof)
end

---Gets the current instruction, then immediately goes to the next instruction, aka updates the program counter.
---@nodiscard
---@return number[] params
---@return LVMConfig_t.Instruction instr
---@return Err_t? err
function LVMState_t:consume_instr()
	local params, instr, err = self:get_curr_instr()
	if err then
		return params, instr, err
	end
	err = self:goto_pos(self._pos + instr.sizeof)
	if err then
		return params, instr, err
	end
	return params, instr
end

---@param start_pos integer Zero based program index. Inclusive.
---@param end_pos integer Zero based program index. Exclusive.
---@return string slice Program code.
function LVMState_t:slice_program(start_pos, end_pos)
	return native_str_sub(self._p_str, start_pos + 1, end_pos)
end

return LVMState_t
