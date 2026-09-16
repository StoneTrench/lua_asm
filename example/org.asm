main:
	set rax 4
	call fib
	halt
; main:

fib:
	set rbx 2
	jlt rax rbx 1f ; x < 2 jump to return

	; fib(x - 2)
	push rax
	sub rax rbx
	call fib

	; handle result
	pop rax
	push r15

	; fib(x - 1)
	set rbx 1
	sub rax rbx
	call fib
	
	pop rax
	add r15 rax
	ret

1:
	mov r15 rax
	ret
; fib: