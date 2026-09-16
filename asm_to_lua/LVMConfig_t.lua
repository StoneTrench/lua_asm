local Err_t = require "Err_t"
local native_unpack = _G.table.unpack
local native_concat = _G.table.concat
local native_tostring = _G.tostring
local native_type = _G.type

---@alias LVMConfig_t.FnToLua fun(state: LVMState_t, fac: LVMFactory_t, op_code: integer, ...: number)

---@class LVMConfig_t.Instruction
---@field op_code integer
---@field mnemonic string
---@field param_names string[]
---@field param_types LVMConfig_t.ETypes[]
---@field sizeof integer
---@field fmt string
---@field fn_to_lua LVMConfig_t.FnToLua?

---@class LVMConfig_t.Registry
---@field mnemonic string
---@field flags table<string, boolean>

---@class LVMConfig_t
local LVMConfig_t = {
	__name = "LVMConfig_t",

	---@type LVMConfig_t.Instruction[]
	instr = {},
	---@type LVMConfig_t.Registry[]
	regs = {},

	---@type LVMConfig_t.ETypes
	typeof_op_code = nil,
	---@type integer
	size_memory = nil,
}
LVMConfig_t.__index = LVMConfig_t

local SFMT = {
	u8 = "I1",
	u16 = "I2",
	u32 = "I4",
	u64 = "I8",
	i8 = "i1",
	i16 = "i2",
	i32 = "i4",
	i64 = "i8",
	f32 = "f",
	f64 = "d",
}

---@enum LVMConfig_t.ETypes
local TYPS = {
	u8 = 1,
	u16 = 2,
	u32 = 3,
	u64 = 4,
	i8 = 5,
	i16 = 6,
	i32 = 7,
	i64 = 8,
	f32 = 9,
	f64 = 10,

	reg = 11,
	pos = 12,
}
LVMConfig_t.ETypes = TYPS

---@type table<LVMConfig_t.ETypes, integer>
local TYPS_SIZE = {
	1, 2, 4, 8,
	1, 2, 4, 8,
	4, 8,

	1, 2
}
LVMConfig_t.ETypeSizes = TYPS_SIZE

---@type table<LVMConfig_t.ETypes, string>
local TYPS_SFMT = {
	SFMT.u8, SFMT.u16, SFMT.u32, SFMT.u64,
	SFMT.i8, SFMT.i16, SFMT.i32, SFMT.i64,
	SFMT.f32, SFMT.f64,

	SFMT.u8, SFMT.i16
}
LVMConfig_t.ETypeFMT = TYPS_SFMT

function LVMConfig_t.new()
	local res = setmetatable({}, LVMConfig_t)

	res.instr = res.instr or {}
	res.regs = res.regs or {}
	res.typeof_op_code = res.typeof_op_code or LVMConfig_t.ETypes.u8
	res.size_memory = res.size_memory or 512

	return res
end

---Registers a new instruction.
---@param mnemonic string
---@param param_name string?
---@param param_type string?
---@param ... string
---@return integer op_code
---@return Err_t? err
function LVMConfig_t:register_instruction(mnemonic, param_name, param_type, ...)
	local p_names = {}
	local p_types = {}
	local t_instr_fmt = { ">", self.ETypeFMT[self.typeof_op_code] }
	local instr_size = self.ETypeSizes[self.typeof_op_code]

	local args = { param_name, param_type, ... };

	local param_count = (#args) / 2
	if not (param_count == math.floor(param_count)) then
		return -1, Err_t.new("Invalid number of arguments, there should be a type for every param"):append_trace()
	end

	for i = 1, param_count, 1 do
		local index = i - 1
		local pname = args[(index * 2) + 1]
		local arg_type = args[(index * 2) + 2]

		local ptype = arg_type
		if native_type(ptype) == "string" then
			ptype = self.ETypes[ptype]
		end

		if not (type(ptype) == "number") then
			return -1, Err_t.new("Invalid type argument " .. tostring(arg_type)):append_trace()
		end

		p_names[i] = pname
		p_types[i] = ptype

		t_instr_fmt[#t_instr_fmt + 1] = self.ETypeFMT[ptype]
		instr_size = instr_size + self.ETypeSizes[ptype]
	end

	local s_instr_fmt = table.concat(t_instr_fmt, "")

	local op_code = #self.instr
	self.instr[op_code + 1] = {
		op_code = op_code,
		mnemonic = mnemonic,
		param_names = p_names,
		param_types = p_types,
		sizeof = instr_size,
		fmt = s_instr_fmt,
	}
	return op_code
end

---Registers a new instruction.
---@param mnemonic string
---@param param_name string?
---@param param_type string?
---@param ... string
---@return integer op_code
function LVMConfig_t:register_instruction_panic(mnemonic, param_name, param_type, ...)
	local op_code, err = self:register_instruction(mnemonic, param_name, param_type, ...)
	if err then
		err:throw()
	end
	return op_code
end

---@param op_code integer?
---@param fn LVMConfig_t.FnToLua
---@return Err_t? err
function LVMConfig_t:set_instr_fn_emit(op_code, fn)
	local instr, err = self:get_instr(op_code)
	if err then
		return err
	end
	instr.fn_to_lua = fn
end

---@param op_code integer?
---@return LVMConfig_t.Instruction
---@return Err_t? err
---@nodiscard
function LVMConfig_t:get_instr(op_code)
	op_code = op_code or (#self.instr - 1)
	local instr = self.instr[op_code + 1]
	if instr == nil then
		return {}, Err_t.new("Could not find instruction for op_code: " .. tostring(op_code)):append_trace()
	end
	return instr
end

---@param mnemonic string
---@return LVMConfig_t.Instruction
---@return Err_t? err
---@nodiscard
function LVMConfig_t:get_instr_by_name(mnemonic)
	local op_code, err = self:get_instr_opcode(mnemonic)
	if err then
		return {}, err
	end
	local instr, err = self:get_instr(op_code)
	if err then
		return {}, err
	end
	return instr
end

---@nodiscard
---@param mnemonic string
---@return integer op_code
---@return Err_t? err
function LVMConfig_t:get_instr_opcode(mnemonic)
	for index, value in ipairs(self.instr) do
		if value.mnemonic == mnemonic then
			return index - 1
		end
	end
	return -1, Err_t.new("Could not find instruction: " .. tostring(mnemonic)):append_trace()
end

---Registers a new instruction.
---@param mnemonic string
---@param flag string?
---@param ... string
---@return integer op_code
function LVMConfig_t:register_registry(mnemonic, flag, ...)
	local args_flags = { mnemonic, flag, ... }
	local flags = {}
	for i = 1, #args_flags do
		flags[args_flags[i]] = true
	end

	local op_code = #self.regs
	self.regs[op_code + 1] = {
		mnemonic = mnemonic,
		flags = flags
	}
	return op_code
end

---@nodiscard
---@param flag string
---@return integer
---@return Err_t? err
function LVMConfig_t:get_reg_opcode_by_flag(flag)
	for op_code, value in ipairs(self.regs) do
		if value.flags[flag] then
			return op_code - 1
		end
	end
	return -1, Err_t.new("Could not find registry by flag: " .. tostring(flag)):append_trace()
end

---@nodiscard
---@param op_code integer
---@return string
---@return Err_t? err
function LVMConfig_t:get_reg_name(op_code)
	local reg = self.regs[op_code + 1]
	if reg == nil then
		return "", Err_t.new("Could not find registry by op_code: " .. tostring(op_code)):append_trace()
	end
	return reg.mnemonic
end

---@nodiscard
---@param mnemonic string
---@return integer
---@return Err_t? err
function LVMConfig_t:get_reg_opcode(mnemonic)
	for op_code, value in ipairs(self.regs) do
		if value.mnemonic == mnemonic then
			return op_code - 1
		end
	end
	return -1, Err_t.new("Could not find registry by mnemonic: " .. tostring(mnemonic)):append_trace()
end

---@nodiscard
---@param op_code integer
---@return table<string, boolean>
---@return Err_t? err
function LVMConfig_t:get_reg_flags(op_code)
	local reg = self.regs[op_code + 1]
	if reg == nil then
		return {}, Err_t.new("Could not find registry by op_code: " .. tostring(op_code)):append_trace()
	end
	return reg.flags
end

---@nodiscard
---@return string
function LVMConfig_t:__tostring()
	local res = { "Instructions:\nOpCode\tUsage\n" }

	for index, value in ipairs(self.instr) do
		res[#res + 1] = native_tostring(value.op_code) .. "\t"
		res[#res + 1] = native_concat({ value.mnemonic, native_unpack(value.param_names) }, "\t") .. "\n"
	end

	res[#res + 1] = "Registries:\nCode\tSymbol\tFlags\n"

	for index, value in ipairs(self.regs) do
		res[#res + 1] = native_tostring(index - 1) .. "\t"
		res[#res + 1] = value.mnemonic .. "\t"
		for key in pairs(value.flags) do
			res[#res + 1] = key .. "\t"
		end
		res[#res + 1] = "\n"
	end

	return native_concat(res, "")
end

return LVMConfig_t
