local LAsmblr_t = require "LAsmblr_t"
local LVMConfig_t = require "LVMConfig_t"
local LVMFactory_t = require "LVMFactory_t"

---@param x number
---@return integer
local function int(x)
	assert(type(x) == "number", "expected number, got " .. type(x))
	assert(x == math.floor(x), "expected integer, got number")
	return math.floor(x)
end

---@param path string
---@return string
local function _read_all_panic(path)
	local file = assert(io.open(path, "rb"))
	local content = file:read("a")
	file:close()
	return content
end

---@param path string
---@param content string
local function _write_all_panic(path, content)
	local file = assert(io.open(path, "wb"))
	file:write(content)
	file:close()
end

local cnf = LVMConfig_t.new()
cnf.size_memory = 128

cnf:register_registry("rip")
cnf:register_registry("rsp")
cnf:register_registry("rbp")

cnf:register_registry("rax")
cnf:register_registry("rbx")
cnf:register_registry("rcx")
cnf:register_registry("rdx")

cnf:register_registry("r7")
cnf:register_registry("r8")
cnf:register_registry("r9")
cnf:register_registry("r10")
cnf:register_registry("r11")
cnf:register_registry("r12")
cnf:register_registry("r13")
cnf:register_registry("r14")
cnf:register_registry("r15")

cnf:register_instruction_panic("mov", "dst", "reg", "src", "reg")
cnf:set_instr_fn_emit(nil, function(state, fac, _, dst, src)
	fac:h_reg_move(int(dst), int(src), false)
end)
cnf:register_instruction_panic("set", "reg", "reg", "val", "u8")
cnf:set_instr_fn_emit(nil, function(state, fac, _, dst, val)
	fac:h_reg_set(int(dst), val, false)
end)

cnf:register_instruction_panic("add", "dst", "reg", "src", "reg")
cnf:set_instr_fn_emit(nil, function(state, fac, _, dst, src)
	fac:h_reg_binop(int(dst), int(dst), "+", int(src), false)
end)
cnf:register_instruction_panic("sub", "dst", "reg", "src", "reg")
cnf:set_instr_fn_emit(nil, function(state, fac, _, dst, src)
	fac:h_reg_binop(int(dst), int(dst), "-", int(src), false)
end)

local function cb_jump_cond(op)
	return function(state, fac, _, dst, src, pos)
		fac:h_begin_branch_binop(int(dst), op, int(src))
		do
			fac:h_jump(pos)
		end
		fac:h_end()
	end
end

cnf:register_instruction_panic("jlt", "left", "reg", "right", "reg", "pos", "pos")
cnf:set_instr_fn_emit(nil, cb_jump_cond("<"))
cnf:register_instruction_panic("jgt", "left", "reg", "right", "reg", "pos", "pos")
cnf:set_instr_fn_emit(nil, cb_jump_cond(">"))
cnf:register_instruction_panic("jlte", "left", "reg", "right", "reg", "pos", "pos")
cnf:set_instr_fn_emit(nil, cb_jump_cond("<="))
cnf:register_instruction_panic("jgte", "left", "reg", "right", "reg", "pos", "pos")
cnf:set_instr_fn_emit(nil, cb_jump_cond(">="))
cnf:register_instruction_panic("jequ", "left", "reg", "right", "reg", "pos", "pos")
cnf:set_instr_fn_emit(nil, cb_jump_cond("=="))
cnf:register_instruction_panic("jneq", "left", "reg", "right", "reg", "pos", "pos")
cnf:set_instr_fn_emit(nil, cb_jump_cond("~="))

--[[

			if 0 > rsp and rsp >= 512 then error("memory access violation, pointer was outside the bounds of the memory: " ..
				tostring(rsp)) end
			__MEMORY__[(rsp) + 1] = rax
			rsp = rsp - 1

			if 0 > rsp and rsp >= 512 then error("memory access violation, pointer was outside the bounds of the memory: " ..
				tostring(rsp)) end
			rax = __MEMORY__[(rsp) + 1]
			rsp = rsp + 1

]]

cnf:register_instruction_panic("push", "src", "reg")
cnf:set_instr_fn_emit(nil, function(state, fac, _, src)
	fac:h_push(src)
end)
cnf:register_instruction_panic("pop", "dst", "reg")
cnf:set_instr_fn_emit(nil, function(state, fac, _, dst)
	fac:h_pop(false, dst)
end)

cnf:register_instruction_panic("call", "func", "pos")
cnf:set_instr_fn_emit(nil, function(state, fac, _, pos)
	fac:h_push(fac.REG_RBP, fac.REG_RIP)
	fac:h_reg_assign(fac.REG_RBP, true)
	fac:h_reg_get(fac.REG_RSP)
	fac:h_jump(int(pos))
end)
cnf:register_instruction_panic("ret")
cnf:set_instr_fn_emit(nil, function(state, fac, _, pos)
	fac:h_debug("\"dump\", rip,rsp,rbp,rax,rbx,rcx,rdx,r7,r8,r9,r10,r11,r12,r13,r14,r15")
	fac:h_reg_assign(fac.REG_RSP, true)
	fac:h_reg_get(fac.REG_RBP)
	fac:h_pop(true, fac.REG_RIP, fac.REG_RBP)
	fac:h_break()
end)
cnf:register_instruction_panic("halt")
cnf:set_instr_fn_emit(nil, function(state, fac, _, dst)
	fac:h_debug("\"dump\", rip,rsp,rbp,rax,rbx,rcx,rdx,r7,r8,r9,r10,r11,r12,r13,r14,r15")
	fac:h_debug("\"\trip\trsp\trbp\trax\trbx\trcx\trdx\tr7\tr8\tr9\tr10\tr11\tr12\tr13\tr14\tr15\"")
	fac:h_halt()
end)

print(cnf)

local byte_code, err = LAsmblr_t.assemble(_read_all_panic("example/org.asm"), cnf)
if err then
	err:throw()
end
assert(byte_code, "no bytecode")
_write_all_panic("example/bi.bin", byte_code)

local byte_code = _read_all_panic("example/bi.bin")
local lua_fac = LVMFactory_t.new(cnf)

local chunk, err = lua_fac:produce(byte_code)
if err then
	err:throw()
end

_write_all_panic("example/out.lua", chunk)
