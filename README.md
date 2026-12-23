# Assignment 2: Register and Memory Operations Analyzer

## A. Project Overview
This is a small NASM x86-64 program. It shows how registers, memory addressing, processor flags and bitwise operations work. It prints nothing, so all results are checked in the debugger.

What the program does:
- loads values into registers of different sizes and shows how the small parts change the big register
- reads array elements with different addressing modes
- does three arithmetic operations that set ZF, CF, SF and OF
- does AND, OR, XOR and NOT on one byte
- saves the results in `.bss` memory

## B. Register Organization

### General-purpose registers
RAX, RBX, RCX, RDX, RSI, RDI and R8-R15 are used for calculations and for keeping data. Each one has 64 bits, and I can also use only a part of it:

| 64 bits | 32 bits | 16 bits | bits 8-15 | bits 0-7 |
|---|---|---|---|---|
| RAX | EAX | AX | AH | AL |
| RBX | EBX | BX | BH | BL |
| RCX | ECX | CX | CH | CL |
| RDX | EDX | DX | DH | DL |

These are not separate registers. AL is just the lowest byte of RAX.

### Task 1: loading the variables
| Instruction | Register after it |
|---|---|
| `mov rax, [value_a]` | RAX = 100 (`0x64`) |
| `mov rbx, [value_b]` | RBX = 250 (`0xFA`) |
| `mov rcx, [value_c]` | RCX = 500 (`0x1F4`) |
| `mov al, [byte_data]` | AL = `0x3A`, so RAX changes from `0x64` to `0x3A` |
| `mov dx, [word_data]` | DX = `0x1234` |

![Task 1](docs/screenshots/01_register_assignment.png)

### Task 2: RAX experiment
Start value: RAX = `0x123456789ABCDEF0`, EAX = `0x9ABCDEF0`, AX = `0xDEF0`, AH = `0xDE`, AL = `0xF0`.

| Step | RAX after it | What changed |
|---|---|---|
| start | `0x123456789ABCDEF0` | - |
| `mov al, 0x55` | `0x123456789ABCDE55` | only the lowest 8 bits |
| `mov ax, 0x1122` | `0x123456789ABC1122` | only the lowest 16 bits |
| `mov eax, 0xAABBCCDD` | `0x00000000AABBCCDD` | the low 32 bits, and the upper 32 bits became 0 |

**Why does writing to EAX clear the upper half?** It is a rule of x86-64: every write to a 32-bit register fills the upper 32 bits with zeros. Because of this, the new value does not depend on the old value of RAX, and the CPU can work faster. Writes to 8-bit and 16-bit registers keep the old upper bits, as they did in older processors.

The other registers work the same way. The program does `mov bl, 0x55`, `mov bh, 0x66`, `mov cx, 0x1122` and `mov edx, 0xAABBCCDD`. Results: RBX = `0x123456789ABC6655`, RCX = `0x123456789ABC1122`, RDX = `0x00000000AABBCCDD`.

![Before the changes](docs/screenshots/02_rax_original.png)
![After AL](docs/screenshots/03_rax_after_al.png)
![After AX](docs/screenshots/04_rax_after_ax.png)
![After EAX](docs/screenshots/05_rax_after_eax.png)

### Special-purpose registers
| Register | Role |
|---|---|
| RIP | address of the next instruction |
| RFLAGS | flags (single bits) that describe the last result |
| RSP | address of the top of the stack |
| RBP | fixed point in the stack for the current function |
| CS | code segment, also tells the CPU the current mode and privilege level |
| DS | data segment |
| SS | stack segment |
| ES | extra data segment |

RAX, RBX, RCX, RDX, RSI, RDI and R8-R15 are for general calculations. RIP, RFLAGS and the segment registers have special jobs. RSP and RBP can technically be used in calculations, but they normally work with the stack. In 64-bit mode the bases of CS, DS, SS and ES are treated as 0, so they are almost not used for addresses. My program does not change them.

**How RIP changes:** after each instruction RIP grows by the length of that instruction in bytes. Lengths are different, so the step is different too. A jump, `call` or `ret` puts a new address in RIP. Values from my SASM screenshots:

| Stopped at line | RIP | RSP | RFLAGS |
|---|---|---|---|
| 73 | `0x401527` | `0x60fe20` | `0x246` |
| 75 | `0x401530` | `0x60fe20` | `0x246` |
| 77 | `0x40153b` | `0x60fe20` | `0x246` |
| 128 (after 3 - 5) | `0x4015e5` | `0x60fe20` | `0x293` |
| 153 (end) | `0x40163c` | `0x60fe20` | `0x246` |

From line 73 to 75 RIP grows by 9 bytes, and from 75 to 77 by 11 bytes. RSP stays the same, because there is no `push` or `pop` between these lines. RFLAGS changes only after arithmetic and logical instructions.

![End of the program](docs/screenshots/15_program_end.png)

## C. Addressing Modes

### Register and immediate
| Instruction | Destination | Source | Type of source |
|---|---|---|---|
| `mov rax, rbx` | RAX | RBX | register |
| `mov rcx, 100` | RCX | 100 | immediate |
| `mov rdx, 0x1234` | RDX | 0x1234 | immediate |

A register operand is a value that is already in the CPU and can change. An immediate operand is a constant written inside the instruction.

### Memory
The array is `numbers dq 10, 20, 30, 40, 50`. The formula for the address is:

**address = base + index * scale + displacement**

- **base** - register with the start address (RBX here)
- **index** - register with the element number (RCX here)
- **scale** - size of one element: 1, 2, 4 or 8. Here it is 8, because `dq` is 8 bytes
- **displacement** - constant number of bytes added to the address

| Mode | Operand | Offset from the start | Element | Value | Saved in |
|---|---|---|---|---|---|
| Direct | `[numbers]` | 0 | numbers[0] | 10 | `direct_first` |
| Register indirect | `[rbx]` | 0 | numbers[0] | 10 | `indirect_first` |
| Based-indexed | `[rbx + rcx*8]`, RCX = 2 | 16 | numbers[2] | 30 | `indexed_third` |
| Based-indexed | `[rbx + rcx*8]`, RCX = 3 | 24 | numbers[3] | 40 | `indexed_fourth` |
| Base + displacement | `[rbx + 8]` | 8 | numbers[1] | 20 | `disp_second` |
| Base + index + displacement | `[rbx + rcx*8 + 8]`, RCX = 1 | 16 | numbers[2] | 30 | `disp_third` |
| Base + index + displacement | `[rbx + rcx*8 + 16]`, RCX = 2 | 32 | numbers[4] | 50 | `disp_fifth` |

`lea rbx, [numbers]` puts the **address** of the array in RBX. `mov rax, [numbers]` reads the **value** at that address.

After the last access RAX = 50 (`0x32`), RBX = `0x40302b` (address of the array) and RCX = 2 (index). So the address is `0x40302b + 2*8 + 16 = 0x40304b`.

![Registers after the last array access](docs/screenshots/06_addressing_registers.png)

All values saved in memory:

![Array elements in memory](docs/screenshots/06_addressing_memory.png)

## D. Processor Flags
- **ZF** = 1 when the result is zero
- **CF** = 1 when an unsigned operation has a carry or a borrow
- **SF** = the highest bit of the result
- **OF** = 1 when a signed result does not fit

| Operation | Result | ZF | CF | SF | OF |
|---|---|---|---|---|---|
| 25 - 25 | 0 | 1 | 0 | 0 | 0 |
| 3 - 5 (16-bit) | 0xFFFE | 0 | 1 | 1 | 0 |
| 127 + 1 (8-bit) | 0x80 | 0 | 0 | 1 | 1 |

The debugger shows only the flags that are equal to 1. For example, `[ CF AF SF IF ]` means CF = 1 and SF = 1, while ZF and OF are 0.

The same can be read from the hex value of `eflags`. CF is bit 0, ZF is bit 6, SF is bit 7 and OF is bit 11:

| Operation | eflags in SASM | Flags equal to 1 |
|---|---|---|
| 25 - 25 | `0x246` | PF, ZF, IF |
| 3 - 5 | `0x293` | CF, AF, SF, IF |
| 127 + 1 | `0xa92` | AF, SF, IF, OF |

**25 - 25.** The result is 0, so ZF = 1. There is no borrow and no overflow.

![ZF](docs/screenshots/07_flag_zf.png)

**3 - 5: carry flag.** For unsigned numbers 3 is smaller than 5, so the CPU has to borrow and CF = 1. The result wraps around: 65536 - 2 = 65534 = `0xFFFE`.

**3 - 5: sign flag.** `0xFFFE` is `1111 1111 1111 1110`. The highest bit is 1, so SF = 1. As a signed number it is -2. This is a correct signed answer, so OF = 0.

![CF and SF](docs/screenshots/08_flag_cf_sf.png)

**127 + 1.** A signed byte can hold numbers from -128 to 127. 128 does not fit, so the result `0x80` is read as -128. Two positive numbers gave a negative one, so OF = 1. The highest bit is 1, so SF = 1.

![OF](docs/screenshots/09_flag_of.png)

**Signed overflow and unsigned carry.** The CPU does not know if my numbers are signed or unsigned, so it sets both flags. CF is for unsigned numbers and OF is for signed numbers. In 127 + 1 the unsigned answer 128 fits in a byte (maximum 255), so CF = 0, but the signed answer does not fit, so OF = 1. In 3 - 5 it is the opposite.

This is why the combinations are different: each flag checks a different thing about the same result.

## E. Bitwise Operations
| Operation | Operand A | Operand B | Result |
|---|---|---|---|
| AND | 0x3C | 0x0F | 0x0C |
| OR | 0x3C | 0x0F | 0x3F |
| XOR | 0x3C | 0x0F | 0x33 |
| NOT | 0x3C | - | 0xC3 |

The same in binary:

| | A | B | Result | Bits equal to 1 in the result |
|---|---|---|---|---|
| AND | `0011 1100` | `0000 1111` | `0000 1100` | 2, 3 |
| OR | `0011 1100` | `0000 1111` | `0011 1111` | 0, 1, 2, 3, 4, 5 |
| XOR | `0011 1100` | `0000 1111` | `0011 0011` | 0, 1, 4, 5 |
| NOT | `0011 1100` | - | `1100 0011` | 0, 1, 6, 7 |

- **AND** gives 1 only if both bits are 1. It is used to keep some bits and clear the others.
- **OR** gives 1 if at least one bit is 1. It is used to turn bits on.
- **XOR** gives 1 if the bits are different. Here A and B differ in bits 0, 1, 4 and 5. It is used to switch bits.
- **NOT** has only one operand and flips every bit.

**Flags.** AND, OR and XOR set ZF and SF from the result and always make CF and OF equal to 0. NOT does not change any flags: the processor is designed this way, because NOT only flips bits, so there is no carry or overflow to report. RFLAGS is `0x206` both after XOR and after NOT.

In the debugger, look at the last two hex digits of RAX, because the result is in AL. The upper part keeps old data from the flag experiments (for example `0xff0c` means AL = `0x0C`).

![AND](docs/screenshots/10_and.png)
![OR](docs/screenshots/11_or.png)
![XOR](docs/screenshots/12_xor.png)
![NOT](docs/screenshots/13_not.png)

Results saved in memory:

![Results in memory](docs/screenshots/14_results_memory.png)

## F. Instructions to Compile and Run
Source file: `src/register_analyzer.asm`

1. Open SASM. In Settings > Build choose mode **x64** and assembler **NASM**.
2. Open `src/register_analyzer.asm` (File > Open).
3. Press Build. There should be no errors.
4. Press Run. The program finishes normally and prints nothing.
5. To check the values, put breakpoints on the lines below, press Debug and open Debug > Show registers and Debug > Show memory.

| Line | What to check |
|---|---|
| 67 | registers after Task 1 |
| 73, 75, 77, 87 | RAX: start value, after AL, after AX, after EAX |
| 122 | array elements in memory |
| 124, 128, 132 | flags after 25 - 25, 3 - 5, 127 + 1 |
| 137, 141, 145, 149 | AL after AND, OR, XOR, NOT |
| 153 | all results in memory |

## G. Reflection
In this assignment I learned that RAX, EAX, AX and AL are not separate registers. They are parts of one register. If I change AL or AX, the rest of RAX stays the same, but if I write to EAX, the upper 32 bits become zero. I also learned how to find an array element in memory: I take the start of the array and add index * 8, because each element is 8 bytes. For example, `numbers[2]` is 16 bytes from the start. Flags give information about the last result: whether it is zero, negative, or did not fit in the register. A program uses them to make decisions, for example `je` or `jne` jumps after `cmp`.

Bitwise operations work with single bits: AND keeps only the bits I need, OR turns bits on, XOR switches bits, and NOT flips all of them. They can be used to store settings or permissions (read, write) in one byte, and in simple encryption. Two things were difficult for me. It was not easy to choose the right size (`b`, `w`, `d`) in the SASM Memory window, and at first I did not understand how to calculate the address `[rbx + rcx*8 + 16]`.
