local val

local __NONE = 0
local __HALT = 1
local __RBP = 1
local __RSP = 1
local __RPC = 1

local function native_yield(...) end
local function get_fn(i) end
local function call_fn(fn, ...) end

local function bool_to_num(b) return end
local function ret(a) end

local function add(a, b) return end
local function sub(a, b) return end
local function mul(a, b) return end
local function div(a, b) return end

local function eq(a, b) return end
local function neq(a, b) return end
local function lt(a, b) return end
local function gt(a, b) return end
local function lte(a, b) return end
local function gte(a, b) return end

local function reg_set(reg, val) end
local function reg_get(reg) return end
local function reg_inc(reg, n) end

local function stack_set(offst, val) end
local function stack_get(offst) return end
local function stack_push(reg) end
local function stack_pop() return end

function SET(dest, value)
	reg_set(dest, value)
	ret(__NONE)
end

function MOV(dest, from)
	reg_set(dest, reg_get(from))
	ret(__NONE)
end

function SSET(offst, value)
	stack_set(offst, value)
	ret(__NONE)
end

function SMOV(offst, from)
	stack_set(offst, reg_get(from))
	ret(__NONE)
end

function SLOD(dest, offst)
	reg_set(dest, stack_get(offst))
	ret(__NONE)
end

function PUSH(from)
	stack_push(reg_get(from))
	ret(__NONE)
end

function POP(dest)
	val = stack_pop()
	reg_set(dest, val)
	ret(__NONE)
end

function GOTO(pos)
	reg_set(__RPC, pos)
	ret(__NONE)
end

function GOTO_IF(cond, pos)
	if eq(reg_get(cond), 1) then
		reg_set(__RPC, pos)
	end
	ret(__NONE)
end

function GOTO_NIF(cond, pos)
	if eq(reg_get(cond), 0) then
		reg_set(__RPC, pos)
	end
	ret(__NONE)
end

function JUMP(line)
	reg_inc(__RPC, line)
	ret(__NONE)
end

function JUMP_IF(cond, line)
	if eq(reg_get(cond), 1) then
		reg_inc(__RPC, line)
	end

	ret(__NONE)
end

function JUMP_NIF(cond, line)
	if eq(reg_get(cond), 0) then
		reg_inc(__RPC, line)
	end
	ret(__NONE)
end

function HALT()
	ret(__HALT)
end

function YIELD(from)
	native_yield(reg_get(from))
	ret(__NONE)
end

function CALL(dest)
	stack_push(reg_get(__RPC))
	reg_set(__RPC, dest)
	stack_push(reg_get(__RBP))
	reg_set(__RBP, reg_get(__RSP))
	ret(__NONE)
end

function RET()
	reg_set(__RSP, reg_get(__RBP)) -- clear stack frame
	val = stack_pop()
	reg_set(__RBP, val) -- Set previous rbp
	val = stack_pop()
	reg_set(__RPC, val) -- ret(urn to call position)
	ret(__NONE)
end

function ADD(left, right)
	reg_set(left, add(reg_get(left), reg_get(right)))
	ret(__NONE)
end

function SUB(left, right)
	reg_set(left, sub(reg_get(left), reg_get(right)))
	ret(__NONE)
end

function MUL(left, right)
	reg_set(left, mul(reg_get(left), reg_get(right)))
	ret(__NONE)
end

function DIV(left, right)
	reg_set(left, div(reg_get(left), reg_get(right)))
	ret(__NONE)
end

function EQU(left, right)
	reg_set(left, bool_to_num(eq(reg_get(left), reg_get(right))))
	ret(__NONE)
end

function NEQ(left, right)
	reg_set(left, bool_to_num(neq(reg_get(left), reg_get(right))))
	ret(__NONE)
end

function LT(left, right)
	reg_set(left, bool_to_num(lt(reg_get(left), reg_get(right))))
	ret(__NONE)
end

function GT(left, right)
	reg_set(left, bool_to_num(gt(reg_get(left), reg_get(right))))
	ret(__NONE)
end

function LTE(left, right)
	reg_set(left, bool_to_num(lte(reg_get(left), reg_get(right))))
	ret(__NONE)
end

function GTE(left, right)
	reg_set(left, bool_to_num(gte(reg_get(left), reg_get(right))))
	ret(__NONE)
end


-- function LUA(cond, line) -- This is unfinished, I plan on making a more complex parser later
-- 	lua {
-- 			val = {}
-- 			for i = 1, line do
-- 				val[i] = _stack[_regs[2]];
-- 				_stack[_regs[2]] = nil;
-- 				_regs[2] = _regs[2] - 1;
-- 			end

-- 			val = { fn[cond](native_unpack(val)) }
-- 			for i = 1, #val do
-- 				_regs[2] = _regs[2] + 1;
-- 				_stack[_regs[2]] = val[i];
-- 			end
-- 	}
-- end
