local Err_t = require "Err_t"
local native_insert = table.insert
local native_subs = string.sub
local native_str_pack = _G.string.pack

local lib = {}

local function ends_with(s, suffix)
	if s == nil then
		return false
	end
	if suffix == nil then
		return true
	end
	return native_subs(s, #s - #suffix + 1) == suffix
end

---@param asm_code string
---@param config LVMConfig_t
---@return string byte_code
---@return Err_t? err
function lib.assemble(asm_code, config)
	-- split an sanitize

	local asm_labels_to_lines = {}
	local asm_line_to_instr = {} ---@type LVMConfig_t.Instruction[]
	local asm_lines = {}
	local asm_line_to_pos = {}
	local byte_cntr = 0
	local ln_cntr = 0
	for m_line in asm_code:gmatch("[^\r\n]+") do
		local line = m_line:gsub(";.*", "")

		local line_arr = {}
		for lex in line:gmatch("%S+") do
			line_arr[#line_arr + 1] = lex
		end

		if #line_arr == 1 and ends_with(line_arr[1], ":") then
			local l = native_subs(line_arr[1], 1, -2)
			local l_tbl = asm_labels_to_lines[l] or {}
			l_tbl[#l_tbl + 1] = ln_cntr
			asm_labels_to_lines[l] = l_tbl

			line_arr = {}
		end

		if #line_arr > 0 then
			local instr, err = config:get_instr_by_name(line_arr[1])
			if err then
				return "", err
			end
			asm_line_to_instr[ln_cntr] = instr
			asm_lines[ln_cntr] = line_arr
			asm_line_to_pos[ln_cntr] = byte_cntr
			byte_cntr = byte_cntr + instr.sizeof
			ln_cntr = ln_cntr + 1
		end
	end

	-- convert lines to integer arrays
	local asm_int_array = {}
	for ln = 0, (ln_cntr - 1) do
		local line = asm_lines[ln]
		local instr = asm_line_to_instr[ln]
		local res = {} ---@type number[]

		for i, p_type in ipairs(instr.param_types) do
			local param = line[i + 1]
			if p_type == config.ETypes.reg then
				local op_code, err = config:get_reg_opcode(param)
				if err ~= nil then
					return "", err
				end
				res[i] = op_code
			elseif p_type == config.ETypes.pos then
				local raw_pos = tonumber(param)
				if raw_pos == nil then
					raw_pos = tonumber(native_subs(param, 1, -2))
					if raw_pos == nil then
						-- we know its a string
						local raw_ln = asm_labels_to_lines[param]
						if raw_ln == nil then
							return "",
									Err_t.new("Failed to parse position argument, no such label (%s:). At line %d", param, ln + 1)
									:append_trace()
						end
						raw_pos = asm_line_to_pos[raw_ln[#raw_ln]]
					else
						local raw_ln = asm_labels_to_lines[tostring(raw_pos)]
						raw_pos = nil
						if raw_ln == nil then
							return "",
									Err_t.new("Failed to parse position argument, no such label (%s:). At line %d", param, ln + 1)
									:append_trace()
						end
						-- its a 1f or 1b

						local suffix = native_subs(param, -1, -1)
						if suffix == "f" then
							for j = 1, #raw_ln, 1 do
								local l = raw_ln[j]
								if l > ln then
									raw_pos = asm_line_to_pos[l]
								end
							end
						elseif suffix == "b" then
							for j = #raw_ln, 1, -1 do
								local l = raw_ln[j]
								if l < ln then
									raw_pos = asm_line_to_pos[l]
								end
							end
						else
							return "",
									Err_t.new("Invalid suffix argument to position: %d. At line: %d", suffix, ln + 1)
									:append_trace()
						end
					end
				end

				if raw_pos == nil then
					return "", Err_t.new("Failed to parse position argument at line: %d", ln + 1):append_trace()
				end
				if raw_pos ~= math.floor(raw_pos) then
					return "", Err_t.new("Position was not an integer at line: %d", ln + 1):append_trace()
				end

				res[i] = raw_pos
			else
				res[i] = tonumber(param)
			end
		end

		asm_int_array[ln] = res
	end

	local byte_code = {}

	for ln = 0, (ln_cntr - 1) do
		local line = asm_int_array[ln]
		local instr = asm_line_to_instr[ln]
		local bytes = native_str_pack(instr.fmt, instr.op_code, table.unpack(line))
		if #bytes ~= instr.sizeof then
			return "", Err_t.new("Invalid size of instrucion produced")
		end
		byte_code[ln + 1] = bytes
	end

	local res = table.concat(byte_code, "")
	-- my code is so much better than that ai slop was

	return res
end

return lib
