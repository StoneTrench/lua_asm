---@class vmlua
local lib = {}

---@class vmlua.Process
---@field instr any[] Program
---@field stack any[] Stack
---@field registers any[] Registers

---@enum vmlua.REG
lib.eREG = {
	rpc = 0,
	rsp = 1,
	rbp = 2,
	eax = 3,

	rg0 = 4,
	rg1 = 5,
	rg2 = 6,
	rg3 = 7,
	rg4 = 8,
	rg5 = 9,
	rg6 = 10,
	rg7 = 11,

	rg8 = 12,
	rg9 = 13,
	rg10 = 14,
	rg11 = 15,
}
---@enum vmlua.INSTR
lib.eI = {
	SET = 0,
	MOV = 1,
	SSET = 2,
	SMOV = 3,
	SLOD = 4,
	PUSH = 5,
	POP = 6,
	GOTO = 7,
	GOTO_IF = 8,
	GOTO_NIF = 9,
	JUMP = 10,
	JUMP_IF = 11,
	JUMP_NIF = 12,
	HALT = 13,
	YIELD = 14,
	CALL = 15,
	RET = 16,
	ADD = 17,
	SUB = 18,
	MUL = 19,
	DIV = 20,
	EQU = 21,
	NEQ = 22,
	LT = 23,
	GT = 24,
	LTE = 25,
	GTE = 26,
	LUA = 27,
}

lib.eiREG = {};
for key, value in pairs(lib.eREG) do lib.eiREG[value] = key end
lib.eiI = {};
for key, value in pairs(lib.eI) do lib.eiI[value] = key end

---@param prc vmlua.Process?
---@param instr any[]
function lib.init_process(prc, instr)
	prc = prc or {}
	prc.registers = {}
	for _, value in pairs(lib.eREG) do
		prc.registers[value] = 0
	end
	prc.registers[lib.eREG.rpc] = 1
	prc.stack = {}
	prc.instr = instr
	return prc
end

---@param prc vmlua.Process
---@param fn function[]
function lib.run_process(prc, fn)
	local _regs, _stack, _instr_list, _rpc, _i = prc.registers, prc.stack, prc.instr, nil, nil;
	local dest, offst, value, from, pos, cond, val, line, left, right;

	local native_unpack = table.unpack
	local native_yield = coroutine.yield

	while true do
		_rpc = _regs[1]
		_i = _instr_list[_rpc]
		_rpc = _rpc + 1

		--#region INSTR
		if _i == 0 then --[[SET]]
			dest = _instr_list[_rpc]; value = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; _regs[dest] = value;
		elseif _i == 1 then --[[MOV]]
			dest = _instr_list[_rpc]; from = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; _regs[dest] = _regs[from];
		elseif _i == 2 then --[[SSET]]
			offst = _instr_list[_rpc]; value = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; _stack[_regs[3] + offst] = value;
		elseif _i == 3 then --[[SMOV]]
			offst = _instr_list[_rpc]; from = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; _stack[_regs[3] + offst] = _regs
					[from];
		elseif _i == 4 then --[[SLOD]]
			dest = _instr_list[_rpc]; offst = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; _regs[dest] = _stack
					[_regs[3] + offst];
		elseif _i == 5 then --[[PUSH]]
			from = _instr_list[_rpc];
			_regs[1] = _rpc + 1;
			_stack[_regs[2] + 1] = _regs[from];
			_regs[2] = _regs[2] + 1;
		elseif _i == 6 then --[[POP]]
			dest = _instr_list[_rpc];
			_regs[1] = _rpc + 1;
			val = _stack[_regs[2]];
			_stack[_regs[2]] = nil;
			_regs[2] = _regs[2] - 1;
			_regs[dest] = val;
		elseif _i == 7 then --[[GOTO]]
			pos = _instr_list[_rpc]; _regs[1] = _rpc + 1; _regs[1] = pos;
		elseif _i == 8 then --[[GOTO_IF]]
			cond = _instr_list[_rpc]; pos = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; if _regs[cond] == 1 then _regs[1] = pos; end;
		elseif _i == 9 then --[[GOTO_NIF]]
			cond = _instr_list[_rpc]; pos = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; if _regs[cond] == 0 then _regs[1] = pos; end;
		elseif _i == 10 then --[[JUMP]]
			line = _instr_list[_rpc]; _regs[1] = _rpc + 1; _regs[1] = _regs[1] + line;
		elseif _i == 11 then --[[JUMP_IF]]
			cond = _instr_list[_rpc]; line = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; if _regs[cond] == 1 then
				_regs[1] =
						_regs[1] + line;
			end;
		elseif _i == 12 then --[[JUMP_NIF]]
			cond = _instr_list[_rpc]; line = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; if _regs[cond] == 0 then
				_regs[1] =
						_regs[1] + line;
			end;
		elseif _i == 13 then --[[HALT]]
			_regs[1] = _rpc; break
		elseif _i == 14 then --[[YIELD]]
			from = _instr_list[_rpc]; _regs[1] = _rpc + 1; native_yield(_regs[from])
		elseif _i == 15 then --[[CALL]]
			dest = _instr_list[_rpc]; _regs[1] = _rpc
					+ 1; _stack[_regs[2] + 1] = _regs[1]; _regs[2] = _regs[2] + 1; _regs[1] = dest; _stack[_regs[2] + 1] = _regs
					[3]; _regs[2] = _regs[2] + 1; _regs[3] = _regs[2];
		elseif _i == 16 then --[[RET]]
			_regs[1] = _rpc; _regs[2] = _regs[3]; val = _stack[_regs[2]]; _stack[_regs[2]] = nil; _regs[2] = _regs[2] - 1; _regs[3] =
					val; val = _stack[_regs[2]]; _stack[_regs[2]] = nil; _regs[2] = _regs[2] - 1; _regs[1] = val;
		elseif _i == 17 then --[[ADD]]
			left = _instr_list[_rpc]; right = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; _regs[left] = _regs[left] +
					_regs[right];
		elseif _i == 18 then --[[SUB]]
			left = _instr_list[_rpc]; right = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; _regs[left] = _regs[left] -
					_regs[right];
		elseif _i == 19 then --[[MUL]]
			left = _instr_list[_rpc]; right = _instr_list[_rpc +
			1]; _regs[1] = _rpc + 2; _regs[left] = _regs[left] * _regs[right];
		elseif _i == 20 then --[[DIV]]
			left = _instr_list[_rpc]; right = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; _regs[left] = _regs[left] /
					_regs[right];
		elseif _i == 21 then --[[EQU]]
			left = _instr_list[_rpc]; right = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; _regs[left] = (_regs[left] == _regs[right]) and
					1 or 0;
		elseif _i == 22 then --[[NEQ]]
			left = _instr_list[_rpc]; right = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; _regs[left] = (_regs[left] ~= _regs[right]) and
					1 or 0;
		elseif _i == 23 then --[[LT]]
			left = _instr_list[_rpc]; right = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; _regs[left] = (_regs[left] < _regs[right]) and
					1 or 0;
		elseif _i == 24 then --[[GT]]
			left = _instr_list[_rpc]; right = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; _regs[left] = (_regs[left] > _regs[right]) and
					1 or 0;
		elseif _i == 25 then --[[LTE]]
			left = _instr_list[_rpc]; right = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; _regs[left] = (_regs[left] <= _regs[right]) and
					1 or 0;
		elseif _i == 26 then --[[GTE]]
			left = _instr_list[_rpc]; right = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; _regs[left] = (_regs[left] >= _regs[right]) and
					1 or 0;
		elseif _i == 27 then
			cond = _instr_list[_rpc];  -- fn index
			line = _instr_list[_rpc + 1]; -- arg count
			_regs[1] = _rpc + 2;

			val = {}
			for i = 1, line do
				val[i] = _stack[_regs[2]];
				_stack[_regs[2]] = nil;
				_regs[2] = _regs[2] - 1;
			end

			val = { fn[cond](native_unpack(val)) }
			for i = 1, #val do
				_regs[2] = _regs[2] + 1;
				_stack[_regs[2]] = val[i];
			end
		else
			error('Invalid instruction ' .. tostring(_i))
		end
		--#endregion

		-- local regs, stk = {}, {}
		-- for k, v in pairs(_regs) do
		-- 	table.insert(regs, string.format("%s:%s", lib.eiREG[k], tostring(v)))
		-- end
		-- local rsp = _regs[2] or 0
		-- for i = 1, rsp do
		-- 	val = tostring(_stack[i] or "nil")
		-- 	table.insert(stk, val)
		-- end
		-- print(string.format("[EXEC: %8s] REG: %s", lib.eiI[_i], table.concat(regs, "  ")))
		-- print(string.format("                 STACK: [%s]", #stk > 0 and table.concat(stk, ", ") or "[empty]"))
	end
end

---@param prcs vmlua.Process[]
---@param schedule integer[]
---@param fn function[]
function lib.run_concurrent_process(prcs, schedule, fn)
	local _regs, _stack, _instr_list, _rpc, _i = nil, nil, nil, nil, nil;

	local dest, offst, value, from, pos, cond, val, line, left, right;
	local _proc_index, _steps, _halt_counter, _proc_count, _prc = 0, 0, 0, #prcs, nil
	
	local native_unpack = table.unpack
	local native_yield = coroutine.yield

	while _halt_counter < _proc_count do
		_proc_index = _proc_index + 1
		if _proc_index > _proc_count then
			_proc_index = 1
		end
		_steps = schedule[_proc_index] or 0
		if _steps > 0 then
			_prc = prcs[_proc_index]
			_regs, _stack, _instr_list = _prc.registers, _prc.stack, _prc.instr;
			for _ = 1, _steps do
				_rpc = _regs[1]
				_i = _instr_list[_rpc]
				_rpc = _rpc + 1

				--#region INSTR
				if _i == 0 then --[[SET]]
					dest = _instr_list[_rpc]; value = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; _regs[dest] = value;
				elseif _i == 1 then --[[MOV]]
					dest = _instr_list[_rpc]; from = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; _regs[dest] = _regs[from];
				elseif _i == 2 then --[[SSET]]
					offst = _instr_list[_rpc]; value = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; _stack[_regs[3] + offst] = value;
				elseif _i == 3 then --[[SMOV]]
					offst = _instr_list[_rpc]; from = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; _stack[_regs[3] + offst] = _regs
							[from];
				elseif _i == 4 then --[[SLOD]]
					dest = _instr_list[_rpc]; offst = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; _regs[dest] = _stack
							[_regs[3] + offst];
				elseif _i == 5 then --[[PUSH]]
					from = _instr_list[_rpc];
					_regs[1] = _rpc + 1;
					_stack[_regs[2] + 1] = _regs[from];
					_regs[2] = _regs[2] + 1;
				elseif _i == 6 then --[[POP]]
					dest = _instr_list[_rpc];
					_regs[1] = _rpc + 1;
					val = _stack[_regs[2]];
					_stack[_regs[2]] = nil;
					_regs[2] = _regs[2] - 1;
					_regs[dest] = val;
				elseif _i == 7 then --[[GOTO]]
					pos = _instr_list[_rpc]; _regs[1] = _rpc + 1; _regs[1] = pos;
				elseif _i == 8 then --[[GOTO_IF]]
					cond = _instr_list[_rpc]; pos = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; if _regs[cond] == 1 then
						_regs[1] =
								pos;
					end;
				elseif _i == 9 then --[[GOTO_NIF]]
					cond = _instr_list[_rpc]; pos = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; if _regs[cond] == 0 then
						_regs[1] =
								pos;
					end;
				elseif _i == 10 then --[[JUMP]]
					line = _instr_list[_rpc]; _regs[1] = _rpc + 1; _regs[1] = _regs[1] + line;
				elseif _i == 11 then --[[JUMP_IF]]
					cond = _instr_list[_rpc]; line = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; if _regs[cond] == 1 then
						_regs[1] =
								_regs[1] + line;
					end;
				elseif _i == 12 then --[[JUMP_NIF]]
					cond = _instr_list[_rpc]; line = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; if _regs[cond] == 0 then
						_regs[1] =
								_regs[1] + line;
					end;
				elseif _i == 13 then --[[HALT]]
					_halt_counter = _halt_counter + 1;
					_regs[1] = _rpc; break
				elseif _i == 14 then --[[YIELD]]
					from = _instr_list[_rpc]; _regs[1] = _rpc + 1; native_yield(_regs[from])
				elseif _i == 15 then --[[CALL]]
					dest = _instr_list[_rpc]; _regs[1] = _rpc
							+ 1; _stack[_regs[2] + 1] = _regs[1]; _regs[2] = _regs[2] + 1; _regs[1] = dest; _stack[_regs[2] + 1] =
							_regs
							[3]; _regs[2] = _regs[2] + 1; _regs[3] = _regs[2];
				elseif _i == 16 then --[[RET]]
					_regs[1] = _rpc; _regs[2] = _regs[3]; val = _stack[_regs[2]]; _stack[_regs[2]] = nil; _regs[2] = _regs[2] - 1; _regs[3] =
							val; val = _stack[_regs[2]]; _stack[_regs[2]] = nil; _regs[2] = _regs[2] - 1; _regs[1] = val;
				elseif _i == 17 then --[[ADD]]
					left = _instr_list[_rpc]; right = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; _regs[left] = _regs[left] +
							_regs[right];
				elseif _i == 18 then --[[SUB]]
					left = _instr_list[_rpc]; right = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; _regs[left] = _regs[left] -
							_regs[right];
				elseif _i == 19 then --[[MUL]]
					left = _instr_list[_rpc]; right = _instr_list[_rpc +
					1]; _regs[1] = _rpc + 2; _regs[left] = _regs[left] * _regs[right];
				elseif _i == 20 then --[[DIV]]
					left = _instr_list[_rpc]; right = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; _regs[left] = _regs[left] /
							_regs[right];
				elseif _i == 21 then --[[EQU]]
					left = _instr_list[_rpc]; right = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; _regs[left] = (_regs[left] == _regs[right]) and
							1 or 0;
				elseif _i == 22 then --[[NEQ]]
					left = _instr_list[_rpc]; right = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; _regs[left] = (_regs[left] ~= _regs[right]) and
							1 or 0;
				elseif _i == 23 then --[[LT]]
					left = _instr_list[_rpc]; right = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; _regs[left] = (_regs[left] < _regs[right]) and
							1 or 0;
				elseif _i == 24 then --[[GT]]
					left = _instr_list[_rpc]; right = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; _regs[left] = (_regs[left] > _regs[right]) and
							1 or 0;
				elseif _i == 25 then --[[LTE]]
					left = _instr_list[_rpc]; right = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; _regs[left] = (_regs[left] <= _regs[right]) and
							1 or 0;
				elseif _i == 26 then --[[GTE]]
					left = _instr_list[_rpc]; right = _instr_list[_rpc + 1]; _regs[1] = _rpc + 2; _regs[left] = (_regs[left] >= _regs[right]) and
							1 or 0;
				elseif _i == 27 then
					cond = _instr_list[_rpc]; -- fn index
					line = _instr_list[_rpc + 1]; -- arg count
					_regs[1] = _rpc + 2;

					val = {}
					for i = 1, line do
						val[i] = _stack[_regs[2]];
						_stack[_regs[2]] = nil;
						_regs[2] = _regs[2] - 1;
					end

					val = { fn[cond](native_unpack(val)) }
					for i = 1, #val do
						_regs[2] = _regs[2] + 1;
						_stack[_regs[2]] = val[i];
					end
				else
					error('Invalid instruction ' .. tostring(_i))
				end
				--#endregion

				-- local regs, stk = {}, {}
				-- for k, v in pairs(_regs) do
				-- 	table.insert(regs, string.format("%s:%s", lib.eiREG[k], tostring(v)))
				-- end
				-- local rsp = _regs[2] or 0
				-- for i = 1, rsp do
				-- 	val = tostring(prc.stack[i] or "nil")
				-- 	table.insert(stk, val)
				-- end
				-- print(string.format("[EXEC: %8s] REG: %s", lib.eiI[_i], table.concat(regs, "  ")))
				-- print(string.format("                 STACK: [%s]", #stk > 0 and table.concat(stk, ", ") or "[empty]"))
			end
		end
	end
end

---Replaces labels and gotos with their offset values. Replaces registry names with their index. Replaces instruction names with their integer code.
---
---# Example
---
---```
---"CALL", "[label]",
---"HALT",
---":label:",
---"SET", "(eax)", 1,
---"RET",
---```
---
---Turns into:
---
---```
---lib.eI.CALL, 4,
---lib.eI.HALT,
---lib.eI.SET, lib.eREG.eax, 1,
---lib.eI.RET,
---```
---@param instr (string|number|vmlua.INSTR)[]
---@return number[] asm
function lib.preprocess_assembly(instr)
	local res = {}
	local label_maps = {}
	local pos = 1
	for _, value in ipairs(instr) do
		if type(value) == "string" and value:sub(1, 1) == ":" and value:sub(-1, -1) == ":" then
			label_maps[value:sub(2, -2)] = pos
		else
			res[pos] = value
			pos = pos + 1
		end
	end

	for i, value in ipairs(res) do
		if type(value) == "string" then
			if value:sub(1, 1) == "(" and value:sub(-1, -1) == ")" then
				res[i] = assert(lib.eREG[value:sub(2, -2)], "no such registry " .. tostring(value))
			elseif value:sub(1, 1) == "[" and value:sub(-1, -1) == "]" then
				res[i] = label_maps[value:sub(2, -2)]
			elseif lib.eI[value] ~= nil then
				res[i] = lib.eI[value]
			end
		end
	end

	return res
end

return lib
