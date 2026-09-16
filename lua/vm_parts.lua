-- local __RPC = 0;
-- local __RSP = 1;
-- local __RBP = 2;
-- local __EAX = 3;

-- local __RG0 = 4;
-- local __RG1 = 5;
-- local __RG2 = 6;
-- local __RG3 = 7;
-- local __RG4 = 8;
-- local __RG5 = 9;
-- local __RG6 = 10;
-- local __RG7 = 11;

-- local __RG8 = 12;
-- local __RG9 = 13;
-- local __RG10 = 14;
-- local __RG11 = 15;

-- local _rpc;
-- local _rsp;
-- local _rbp;
-- local _eax;

-- local _rg0;
-- local _rg1;
-- local _rg2;
-- local _rg3;
-- local _rg4;
-- local _rg5;
-- local _rg6;
-- local _rg7;

-- local _rg8;
-- local _rg9;
-- local _rg10;
-- local _rg11;

-- local _stack = {}
-- -- local _instr_list = {}
-- -- local _regs = {}

-- local native_yield = coroutine.yield

-- local function bool_to_num(b) return b and 1 or 0 end

-- local function reg_set(reg, val)
-- 	if reg == __RPC then
-- 		_rpc = val
-- 	elseif reg == __RSP then
-- 		_rsp = val
-- 	elseif reg == __RBP then
-- 		_rbp = val
-- 	elseif reg == __EAX then
-- 		_eax = val
-- 	elseif reg == __RG0 then
-- 		_rg0 = val
-- 	elseif reg == __RG1 then
-- 		_rg1 = val
-- 	elseif reg == __RG2 then
-- 		_rg2 = val
-- 	elseif reg == __RG3 then
-- 		_rg3 = val
-- 	elseif reg == __RG4 then
-- 		_rg4 = val
-- 	elseif reg == __RG5 then
-- 		_rg5 = val
-- 	elseif reg == __RG6 then
-- 		_rg6 = val
-- 	elseif reg == __RG7 then
-- 		_rg7 = val
-- 	elseif reg == __RG8 then
-- 		_rg8 = val
-- 	elseif reg == __RG9 then
-- 		_rg9 = val
-- 	elseif reg == __RG10 then
-- 		_rg10 = val
-- 	elseif reg == __RG11 then
-- 		_rg11 = val
-- 	else
-- 		error("Nonexistent register")
-- 	end
-- end
-- local function reg_get(reg)
-- 	if reg == __RPC then
-- 		return _rpc
-- 	elseif reg == __RSP then
-- 		return _rsp
-- 	elseif reg == __RBP then
-- 		return _rbp
-- 	elseif reg == __EAX then
-- 		return _eax
-- 	elseif reg == __RG0 then
-- 		return _rg0
-- 	elseif reg == __RG1 then
-- 		return _rg1
-- 	elseif reg == __RG2 then
-- 		return _rg2
-- 	elseif reg == __RG3 then
-- 		return _rg3
-- 	elseif reg == __RG4 then
-- 		return _rg4
-- 	elseif reg == __RG5 then
-- 		return _rg5
-- 	elseif reg ==  __RG6 then
-- 		return _rg6
-- 	elseif reg ==  __RG7 then
-- 		return _rg7
-- 	elseif reg ==  __RG8 then
-- 		return _rg8
-- 	elseif reg ==  __RG9 then
-- 		return _rg9
-- 	elseif reg ==  __RG10 then
-- 		return _rg10
-- 	elseif reg ==  __RG11 then
-- 		return _rg11
-- 	else
-- 		error("Nonexistent register")
-- 	end
-- end
-- local function reg_inc(reg, n)
-- 	reg_set(reg, reg_get(reg) + n)
-- end

-- local function stack_set(offst, val)
-- 	_stack[reg_get(__RBP) + offst] = val
-- end
-- local function stack_get(offst)
-- 	return _stack[reg_get(__RBP) + offst]
-- end
-- local function stack_push(val)
-- 	reg_inc(__RSP, 1)
-- 	_stack[reg_get(__RSP)] = val
-- end
-- local function stack_pop()
-- 	val = _stack[_rsp]
-- 	_rsp = _rsp - 1
-- 	return val
-- end

-- -------------------------- REGISTERS --------------------------
-- function MOV(dest, from)
-- 	reg_set(dest, reg_get(from))
-- end

-- function SET(dest, value)
-- 	reg_set(dest, value)
-- end

-- -------------------------- STACK --------------------------
-- function PUSH(from)
-- 	stack_push(reg_get(from))
-- end

-- function POP(dest)
-- 	reg_set(dest, stack_pop())
-- end

-- -------------------------- ARITHMETIC --------------------------
-- function ADD(left, right)
-- 	reg_set(left, reg_get(left) + reg_get(right))
-- end

-- function SUB(left, right)
-- 	reg_set(left, reg_get(left) - reg_get(right))
-- end

-- function MUL(left, right)
-- 	reg_set(left, reg_get(left) * reg_get(right))
-- end

-- function DIV(left, right)
-- 	reg_set(left, reg_get(left) / reg_get(right))
-- end

-- -------------------------- LOGIC --------------------------
-- function EQU(left, right)
-- 	reg_set(left, bool_to_num(reg_get(left) == reg_get(right)))
-- end

-- function NEQ(left, right)
-- 	reg_set(left, bool_to_num(reg_get(left) ~= reg_get(right)))
-- end

-- function LT(left, right)
-- 	reg_set(left, bool_to_num(reg_get(left) < reg_get(right)))
-- end

-- function GT(left, right)
-- 	reg_set(left, bool_to_num(reg_get(left) > reg_get(right)))
-- end

-- function LTE(left, right)
-- 	reg_set(left, bool_to_num(reg_get(left) <= reg_get(right)))
-- end

-- function GTE(left, right)
-- 	reg_set(left, bool_to_num(reg_get(left) >= reg_get(right)))
-- end

-- -------------------------- BINARY --------------------------
-- function NOT(left)
-- 	reg_set(left, ~reg_get(left))
-- end

-- function AND(left, right)
-- 	reg_set(left, reg_get(left) & reg_get(right))
-- end

-- function BOR(left, right)
-- 	reg_set(left, reg_get(left) | reg_get(right))
-- end

-- function XOR(left, right)
-- 	reg_set(left, reg_get(left) ~ reg_get(right))
-- end

-- -------------------------- STACK EXTRA --------------------------
-- function SSET(offst, value)
-- 	stack_set(offst, value)
-- end

-- function SMOV(offst, from)
-- 	stack_set(offst, reg_get(from))
-- end

-- function SLOD(dest, offst)
-- 	reg_set(dest, stack_get(offst))
-- end

-- -------------------------- CONTROL FLOW --------------------------
-- function GOTO(pos)
-- 	reg_set(__RPC, pos)
-- end

-- function GOTO_IF(cond, pos)
-- 	if reg_get(cond) == 1 then
-- 		reg_set(__RPC, pos)
-- 	end
-- end

-- function GOTO_NIF(cond, pos)
-- 	if reg_get(cond) == 0 then
-- 		reg_set(__RPC, pos)
-- 	end
-- end

-- function JUMP(line)
-- 	reg_inc(__RPC, line)
-- end

-- function JUMP_IF(cond, line)
-- 	if reg_get(cond) == 1 then
-- 		reg_inc(__RPC, line)
-- 	end
-- end

-- function JUMP_NIF(cond, line)
-- 	if reg_get(cond) == 0 then
-- 		reg_inc(__RPC, line)
-- 	end
-- end

-- -------------------------- FUNCTIONS --------------------------
-- function CALL(dest)
-- 	stack_push(reg_get(__RPC))
-- 	reg_set(__RPC, dest)
-- 	stack_push(reg_get(__RBP))
-- 	reg_set(__RBP, reg_get(__RSP))
-- end

-- function RET()
-- 	reg_set(__RSP, reg_get(__RBP)) -- clear stack frame
-- 	reg_set(__RBP, stack_pop())   -- Set previous rbp
-- 	reg_set(__RPC, stack_pop())   -- ret(urn to call position)
-- end

-- -------------------------- SPECIAL --------------------------
-- function LUA(cond, line)
-- 	local val = {}
-- 	for i = 1, line do
-- 		val[i] = stack_pop()
-- 	end

-- 	val = { _fn[cond](native_unpack(val)) }
-- 	for i = 1, #val do
-- 		stack_push(val[i])
-- 	end
-- end

-- function YIELD(from)
-- 	native_yield(reg_get(from))
-- end

-- function HALT(...)
-- 	raw("break")
-- end
