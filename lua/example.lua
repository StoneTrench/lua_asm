local vm = require "lua.vm"

local n = 31

-- Lua equivalent

local start = os.clock()
local function fib(i)
	if i <= 1 then
		return i
	end

	return fib(i - 1) + fib(i - 2)
end
print(fib(n))
print("TOOK LUA " .. (os.clock() - start) .. "s")

-- Assembly

start = os.clock()
local program = {
	"SET", "(rg1)", n,
	"CALL", "[fib]",
	"HALT",

	":fib:",
		-- n = rg1
		"PUSH", "(rg1)", -- register rg1 is where we look for the first argument

		-- 1 >= n 
		"SET", "(rg2)", 1,
		"GTE", "(rg2)", "(rg1)",

		-- if not (1 >= n) then return n end
		"JUMP_NIF", "(rg2)", 4,
		"MOV", "(eax)", "(rg1)", -- eax is usually used to store the return value
		"RET",

		-- a = fib(n - 1)
		"SET", "(rg2)", 1,
		"SUB", "(rg1)", "(rg2)",
		"CALL", "[fib]",
		"PUSH", "(eax)", -- push eax to the stack, so we dont loose it when the next fib() call happens

		-- b = fib(n - 2)
		"SLOD", "(rg1)", 1,
		"SET", "(rg2)", 2,
		"SUB", "(rg1)", "(rg2)",
		"CALL", "[fib]",

		-- b = b + a
		"POP", "(rg2)",
		"ADD", "(eax)", "(rg2)",

		-- print(eax, rsp)
		-- "PUSH", "(rsp)",
		-- "PUSH", "(eax)",
		-- "LUA", 1, 2, -- LUA(function_index, number_of_arguments)

		"RET"
}

program = vm.preprocess_assembly(program)
local proc = vm.init_process(nil, program)
vm.run_process(proc, {print})
print(proc.registers[vm.eREG.eax])
print("TOOK ASM " .. (os.clock() - start) .. "s")
