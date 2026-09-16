local LVMState_t   = require "LVMState_t"
local LuaFactory_t = require "LuaFactory_t"
local LVMConfig_t  = require "LVMConfig_t"
--[[
Creates a statemachine based on the machine code
GOTO can he handled by splitting the code into regions between labels and giving each a state
RPC or RIP cannot be written to, only read from, they are only writable by the CPU
Sadly in lua arrays start at 1, here they have to start with 0, to keep things consistent with the real world

1st Phase: Find labels and gotos (conditional or not)
2st Phase: Group instructions into states
3st Phase: Emit statemachine

]]

local lib = {}

local native_rep = _G.string.rep
local native_sort = _G.table.sort
local native_type = _G.type
local native_tostring = _G.tostring

lib.CONST = {
	FLAG_RPC = "rpc",
	FLAG_RSP = "rsp",
	FLAG_RBP = "rbp",
	CONST_MEMORY_NAME = "__MEMORY__",
	CONST_HALT_NAME = "__HALT__",
}

---@param program integer[]
---@param config LVMConfig_t
---@return table[]? groups
---@return string? err
function lib.collect_groups(program, config)

end

---@param program integer[]
---@param groups table[]
---@param config LVMConfig_t
---@return string chunk
function lib.emit_code(program, groups, config)
	local state = LVMState_t:new(program, config)
	local fac = LuaFactory_t:new()

	fac:write_fmt("local %s = {\n%s}\n", lib.CONST.CONST_MEMORY_NAME, native_rep("0,", config.size_memory))

	local REG_COUNT = #config.regs
	local rpc = config:get_reg_name_by_flag(lib.CONST.FLAG_RPC)
	local rsp = config:get_reg_name_by_flag(lib.CONST.FLAG_RSP)

	fac:write("local ")
	local fac_reg_def = fac:child()
	fac:write(" = ")
	local fac_reg_init = fac:child()
	fac:write("\n\n")
	for index, value in ipairs(config.regs) do
		fac_reg_def:write(value.mnemonic)
		fac_reg_init:write("0")
		if index ~= REG_COUNT then
			fac_reg_def:write(",")
			fac_reg_init:write(",")
		end
	end
	fac:write_fmt("%s=%d\n", rsp, config.size_memory - 1)

	fac:write_fmt("local %s = false\n", lib.CONST.CONST_HALT_NAME)

	fac:write_fmt("while not %s do\n", lib.CONST.CONST_HALT_NAME)
	fac:write("while true do\n") -- continue
	for index, group in ipairs(groups) do
		state:goto_pos(group.start)

		print("GROUP", index)
		print("start", group.start)
		print("stop", group.stop)

		if #group.body > 0 then
			fac:write_fmt("if %d == %s then\n", group.start * config.size_instr, rpc)
			local fac_group = fac:child()
			while true do
				local op_code = state:get_curr_op_code()
				local instr = config:get_instr(op_code)

				print("INSTR(" .. state.PCL .. ")", state:get_curr_instr())

				if instr.emit ~= nil then
					instr.emit(state, fac_group, state:get_curr_instr())
				end

				if not state:goto_next() then
					break
				end
				if state.PCL == group.stop then
					break
				end
				if state.PCL > group.stop then
					error("Off by one error " .. tostring(state.PCL) .. tostring(group.stop))
				end
			end
			fac:write("else")
		end
	end
	fac:write_fmt(
		"\nerror(\"Invalid jump occured in program, no group with label \" .. tostring(%s) .. \" exists!\")\n",
		rpc
	)
	fac:write("end\n") -- if statement
	fac:write("end\n") -- continue while loop
	fac:write("end\n") -- while loop

	return tostring(fac)
end

return lib
