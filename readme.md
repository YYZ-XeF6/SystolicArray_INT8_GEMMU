# TPU_IO

> TPU模块的IO部分

本部分对TPU的输入输出进行了编写，实现了数据输入、存储、输出，与上位机通信的功能

TPU作为一个单一计算单元，故不考虑引入通信协议与上位机进行数据传输，以及自纠错等功能

## 功能输入部分

这部分即是引入外部时钟信号和复位信号，与数据IO区分开

## 数据输入部分

输入部分由以下信号线组成：

- input
  - data_i[7:0]
  - start
- output
  - finish

其中data_i为8位并行的数据信号，start为输入开启信号，finish为1位输出完成反馈信号

时钟上升沿检测，start信号开始信号帧，第一帧信号帧为矩阵编号Id，视为一个uint8数据，用于区分Weight（8’hff）和不同的Data，随后16帧为数据帧，最后一帧输入完成后，输出finish信号

具体逻辑如下：

```mermaid
stateDiagram-v2

state Input <<choice>>
Idle --> Input : start = 1
Input --> Weight_Input : Id = 8'hff
Input --> Data_Input :Id != 8'hff

traverse : traverse,row 0->3,column 0->3

state Weight_Input{
	Weight_Valid=0 --> traverse
	traverse --> Weight_Valid=1
}

state Data_Input{
	Data_Valid=0 --> traverse
	traverse --> Data_Valid=1
}

Weight_Input --> Input : start=1
Data_Input --> Input : start=1

Weight_Input --> Finish : finish = 1
Data_Input --> Finish : finish = 1

Finish --> Idle
	
```

在输入状态下，输入的int8数据被按遍历顺序填入Input Buffer中

- 当为权重输入时，相应buffer标志位Weight_Valid被置零，Data buffer和计算器内数据被重置，待写入结束后，标志位才会被重置为1，重新开始计算
- 当为数据输入时，寻找buffer对应标志位Data_Valid（1/2）为0的buffer，进行写入，待写入结束后，标志位被置为1，计算器可访问此buffer并开始计算
- 当任何矩阵的输入结束后，输出信号finish将会被置1，向上位机发送传输完成的标志



```mermaid
```

​	
### ISA

2bit instr
2'b00 stall
2'b01 weight
2'b10 data
2'b11 reset

2bit id_i
2'b00 for invalid

2bit id_i

最激进的方案，data_buffer 可以 1 × 4 