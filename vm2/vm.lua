---@param instructions table
local function run(instructions)
	local CONST_PAGE_512 = {
		-- 128
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		-- 128
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		-- 128
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		-- 128
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
	}
	local CONST_SIZE_INSTR = 4
	local CONST_SIZE_PAGE = 512
	local native_unpack = table.unpack



	local pages = { { native_unpack(CONST_PAGE_512) } }
	-- { page, start_ptr, capacity }
	local alloc_list = { 1, 1, CONST_SIZE_PAGE }
	local alloc_list_len = 3
	local free_list = {}
	local free_list_len = 0
	local regs = {
		0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0
	}
	regs[1] = 1  --  rpc
	regs[2] = 512 -- rsp (next empty slot in stack)
	regs[3] = 512 -- rbp

	local mem_stack = pages[1]

	while true do
		local p = regs[1]
		local op_code, c1, c2, c3 = instructions[p], instructions[p + 1], instructions[p + 2], instructions[p + 3]
		regs[1] = p + CONST_SIZE_INSTR

		-- # Basics
		if op_code == 0 then   -- MOVE <r dst> <r src>
			regs[c1] = regs[c2]
		elseif op_code == 0 then -- SWAP <r a> <r b>
			regs[c1], regs[c2] = regs[c2], regs[c1]
		elseif op_code == 0 then -- SET <r dst> <v>
			regs[c1] = c2
		elseif op_code == 0 then -- INCR <r dst left> <v right>
			regs[c1] = regs[c1] + c2
		elseif op_code == 0 then -- ADD <r dst left> <r src right>
			regs[c1] = regs[c1] + regs[c2]
		elseif op_code == 0 then -- SUB <r dst left> <r src right>
			regs[c1] = regs[c1] - regs[c2]
		elseif op_code == 0 then -- MUL <r dst left> <r src right>
			regs[c1] = regs[c1] * regs[c2]
		elseif op_code == 0 then -- DIV <r dst left> <r src right>
			regs[c1] = regs[c1] / regs[c2]
		elseif op_code == 0 then -- MOD <r dst left> <r src right>
			regs[c1] = regs[c1] % regs[c2]
		elseif op_code == 0 then -- POW <r dst left> <r src right>
			regs[c1] = regs[c1] ^ regs[c2]

			-- # Binary
		elseif op_code == 0 then -- BAND <r dst left> <r src right>
			regs[c1] = regs[c1] & regs[c2]
		elseif op_code == 0 then -- BOR <r dst left> <r src right>
			regs[c1] = regs[c1]| regs[c2]
		elseif op_code == 0 then -- BXOR <r dst left> <r src right>
			regs[c1] = regs[c1] ~ regs[c2]
		elseif op_code == 0 then -- BNOT <r dst left> <r src right>
			regs[c1] = ~regs[c1]

			-- # Boolean
		elseif op_code == 0 then -- LTN <r left> <r src right>
			if regs[c1] >= regs[c2] then
				regs[1] = regs[1] + CONST_SIZE_INSTR
			end
		elseif op_code == 0 then -- GTN <r left> <r src right>
			if regs[c1] <= regs[c2] then
				regs[1] = regs[1] + CONST_SIZE_INSTR
			end
		elseif op_code == 0 then -- LTE <r left> <r src right>
			if regs[c1] > regs[c2] then
				regs[1] = regs[1] + CONST_SIZE_INSTR
			end
		elseif op_code == 0 then -- GTE <r left> <r src right>
			if regs[c1] < regs[c2] then
				regs[1] = regs[1] + CONST_SIZE_INSTR
			end
		elseif op_code == 0 then -- EQ <r left> <r src right>
			if regs[c1] ~= regs[c2] then
				regs[1] = regs[1] + CONST_SIZE_INSTR
			end
		elseif op_code == 0 then -- NEQ <r left> <r src right>
			if regs[c1] == regs[c2] then
				regs[1] = regs[1] + CONST_SIZE_INSTR
			end

			-- # Function
		elseif op_code == 0 then       -- CALL <v pos>
			local sp = regs[2]           -- get stack pointer
			mem_stack[sp] = regs[3]      -- push prev base pointer
			mem_stack[sp - 1] = regs[1]  -- push return address
			sp = sp - 2
			regs[1] = c1 * CONST_SIZE_INSTR -- update program counter
			regs[2] = sp                 -- update stack pointer
			regs[3] = sp                 -- set base pointer
		elseif op_code == 0 then       -- RET
			local bp = regs[3]           -- get base pointer
			regs[1] = mem_stack[bp + 1]  -- get return address
			regs[3] = mem_stack[bp + 2]  -- get base pointer
			regs[2] = bp + 2             -- update stack pointer

			-- # Stack
		elseif op_code == 0 then -- PUSH <r src>
			local sp = regs[2]
			mem_stack[sp] = regs[c1]
			regs[2] = sp - 1
		elseif op_code == 0 then -- POP <r dst>
			local sp = regs[2] + 1
			regs[c1] = mem_stack[sp]
			regs[2] = sp

			-- # Heap
		elseif op_code == 0 then -- ALLOC
			local mem_size = regs[c1]
		elseif op_code == 0 then -- FREE
			local ptr = regs[c1]
		elseif op_code == 0 then -- READ TO REG
			local ptr = regs[c2]
		elseif op_code == 0 then -- READ TO STACK
			local ptr = regs[c2]
		elseif op_code == 0 then -- DUMP REGS

		end
	end
end

local OPCODES = {

}

local function compile_asm(chunk)

end

return run
