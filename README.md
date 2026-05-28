
# Instructions

Here's the [source](./lua/vm.lua), and here's an [example](./lua/example.lua). The rest is a semi-related parser written in go.

- `SET <to reg> <value raw>`
- `MOV <to reg> <from reg>`

- `SSET <base_offset raw> <value raw>`
- `SMOV <base_offset raw> <from reg>`
- `SLOD <to reg> <base_offset raw>`
- `PUSH <from reg>`
- `POP <to reg>`

- `GOTO <pos raw>`
- `GOTO_IF <cond reg> <pos raw>`
- `GOTO_NIF <cond reg> <pos raw>`
- `JUMP <d raw>`
- `JUMP_IF <cond reg> <d raw>`
- `JUMP_NIF <cond reg> <d raw>`

- `HALT`
- `YIELD <from reg>`

- `CALL <pos raw>`
- `RET`

- `ADD <left_save reg> <right reg>`
- `SUB <left_save reg> <right reg>`
- `MUL <left_save reg> <right reg>`
- `DIV <left_save reg> <right reg>`

- `EQU <left_save reg> <right reg>`
- `NEQ <left_save reg> <right reg>`
- `LES <left_save reg> <right reg>`
- `GRT <left_save reg> <right reg>`
- `LTE <left_save reg> <right reg>`
- `GTE <left_save reg> <right reg>`

- `LUA <fn_index raw> <arg_count raw>` Pops `arg_count` elements from the stack, and calls `fn_index` function with them, storing the result into the stack.