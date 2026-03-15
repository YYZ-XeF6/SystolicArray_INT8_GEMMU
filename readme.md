# IO

## data_buffer

data_buffer 是 1 × 4 的寄存器，存储输入的一行数据，每周期输入一个数据，同时带进来一个 valid，满 4 个后，下一个周期输出一行数据。

写 data_buffer 时不能读 data_buffer，不能写 weight_buffer，两者写操作互斥。data_buffer 的 valid 由输入的 valid 决定，攒满一行之后输出 valid 变为有效，输出 data_buffer 中的数据，输出后 valid 无效，直到下一行数据写入 data_buffer。

## weight_buffer

weight_buffer 是 4 × 4 的寄存器，存储输入的可复用权重。每周期输入一个权重，直到写满。

写 weight_buffer 时不能读 weight_buffer，不能写 data_buffer，也不能计算。写 weight_buffer 具有最高优先级，写 weight_buffer 时 flush 其他所有操作，weight_buffer 的 valid 无效，读取时 valid 有效。



### ISA

2bit instr
2'b00 stall
全局 stall，所有操作暂停，保持当前状态不变，直到下一条指令，应当只在调试时使用，优先级仅次于 reset。

2'b01 weight
写入权重，写 weight 会刷掉 data, systolic array 和 output 的所有寄存器，优先级高于 data。

2'b10 data
写入数据，同时进行计算，相当于"执行"指令。

2'b11 reset
重置寄存器，清空数据和权重，优先级最高，应当只在开机或遇到错误时使用。

2bit id_i
2'b00 for invalid

2bit id_i

最激进的方案，data_buffer 可以 1 × 4 