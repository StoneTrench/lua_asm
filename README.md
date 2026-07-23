# Instructions

Here's the [source](./lua/vm.lua), and here's an [example](./lua/example.lua). The rest is a semi-related parser written in go.

## Registers
| Opcode | Arguments   | Description     |
|:-------|:------------|:----------------|
| `SET`  | `reg` `val` | set reg to val  |
| `MOV`  | `to` `from` | copy from to to |

## Stack
| Opcode | Arguments   | Description                    |
|:-------|:------------|:-------------------------------|
| `PUSH` | `reg`       | push reg onto stack            |
| `POP`  | `reg`       | pop top of stack into reg      |
| `SSET` | `off` `val` | set stack[rbp + off] to val    |
| `SMOV` | `off` `reg` | set stack[rbp + off] to reg    |
| `SLOD` | `reg` `off` | load stack[rbp + off] into reg |

## Control Flow
| Opcode     | Arguments    | Description                |
|:-----------|:-------------|:---------------------------|
| `JUMP`     | `off`        | jump relative by off       |
| `JUMP_IF`  | `cond` `off` | jump relative if cond is 1 |
| `JUMP_NIF` | `cond` `off` | jump relative if cond is 0 |
| `GOTO`     | `pos`        | jump to pos                |
| `GOTO_IF`  | `cond` `pos` | jump to pos if cond is 1   |
| `GOTO_NIF` | `cond` `pos` | jump to pos if cond is 0   |


## Functions
| Opcode | Arguments | Description          |
|:-------|:----------|:---------------------|
| `CALL` | `pos`     | call function at pos |
| `HALT` |           | stop everything      |
| `RET`  |           | return from function |

## Math
| Opcode | Arguments | Description       |
|:-------|:----------|:------------------|
| `ADD`  | `a` `b`   | add b to a        |
| `SUB`  | `a` `b`   | subtract b from a |
| `MUL`  | `a` `b`   | multiply a by b   |
| `DIV`  | `a` `b`   | divide a by b     |

## Logic
| Opcode | Arguments | Description                 |
|:-------|:----------|:----------------------------|
| `EQU`  | `a` `b`   | set a to 1 if a == b else 0 |
| `NEQ`  | `a` `b`   | set a to 1 if a != b else 0 |
| `LES`  | `a` `b`   | set a to 1 if a < b else 0  |
| `GRT`  | `a` `b`   | set a to 1 if a > b else 0  |
| `LTE`  | `a` `b`   | set a to 1 if a <= b else 0 |
| `GTE`  | `a` `b`   | set a to 1 if a >= b else 0 |

## Binary
| Opcode | Arguments | Description    |
|:-------|:----------|:---------------|
| `NOT`  | `reg`     | reg = not(reg) |
| `AND`  | `a` `b`   | a = a & b      |
| `OR`   | `a` `b`   | a = a \| b     |
| `XOR`  | `a` `b`   | a = a ^ b      |


## Special
| Opcode  | Arguments     | Description                                        |
|:--------|:--------------|:---------------------------------------------------|
| `LUA`   | `idx` `count` | pop count items, run Lua function idx, push result |
| `YIELD` | `reg`         | pass reg value to Lua                              |