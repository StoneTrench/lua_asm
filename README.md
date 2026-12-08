# Instructions

| OpCode | Mnemonic | Usage                  | Description                                   |
|--------|----------|------------------------|-----------------------------------------------|
| 0      | `mov`    | `mov dst src`          | Copy value from `src` to `dst`                |
| 1      | `set`    | `set reg val`          | Set `reg` to immediate value `val`            |
| 2      | `add`    | `add dst src`          | Add `src` to `dst` (`dst = dst + src`)        |
| 3      | `sub`    | `sub dst src`          | Subtract `src` from `dst` (`dst = dst - src`) |
| 4      | `jlt`    | `jlt left right pos`   | Jump to `pos` if `left` < `right`             |
| 5      | `jgt`    | `jgt left right pos`   | Jump to `pos` if `left` > `right`             |
| 6      | `jlte`   | `jlte left right pos`  | Jump to `pos` if `left` <= `right`            |
| 7      | `jgte`   | `jgte left right pos`  | Jump to `pos` if `left` >= `right`            |
| 8      | `jequ`   | `jequ left right pos`  | Jump to `pos` if `left` == `right`            |
| 9      | `jneq`   | `jneq left right pos`  | Jump to `pos` if `left` != `right`            |
| 10     | `push`   | `push src`             | Push `src` onto the stack                     |
| 11     | `pop`    | `pop dst`              | Pop top of stack into `dst`                   |
| 12     | `call`   | `call func`            | Call function at address/name `func`          |
| 13     | `ret`    | `ret`                  | Return from current function                  |
| 14     | `halt`   | `halt`                 | Stop execution                                |

# Registries

| Code | Symbol | Description                    |
|------|--------|--------------------------------|
| 0    | `rip`  | Instruction pointer            |
| 1    | `rsp`  | Stack pointer                  |
| 2    | `rbp`  | Base / frame pointer           |
| 3    | `rax`  | Accumulator / return value     |
| 4    | `rbx`  | Base register (callee-saved)   |
| 5    | `rcx`  | Counter / 4th argument         |
| 6    | `rdx`  | Data / 3rd argument            |
| 7    | `r7`   | General-purpose scratch        |
| 8    | `r8`   | General-purpose / 5th argument |
| 9    | `r9`   | General-purpose / 6th argument |
| 10   | `r10`  | General-purpose scratch        |
| 11   | `r11`  | General-purpose scratch        |
| 12   | `r12`  | General-purpose (callee-saved) |
| 13   | `r13`  | General-purpose (callee-saved) |
| 14   | `r14`  | General-purpose (callee-saved) |
| 15   | `r15`  | General-purpose (callee-saved) |

> **Note:** Register preservation is **not** handled automatically by the backend. The `callee-saved` label is strictly an ABI convention, any function that uses `rbx` or `r12`–`r15` must manually emit its own `push`/`pop` save and restore sequence, and any caller that needs a value to survive a `call` must save it manually.
