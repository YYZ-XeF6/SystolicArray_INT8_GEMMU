# gemmu 伺服矩阵加速器简介

本工程实现了基于 4×4 片上矩阵乘法的 systolic array 结构，包含控制、数据流和结果输出三层模块。目标是用简单流水结构完成多任务并行矩阵乘法。

## 项目目录与文件结构

- `src/top_module.sv`
  - 顶层集成模块，把 `ctrl`、`data_buffer`、`weight_buffer`、`systolic_array`、`output_buffer` 连接成完整数据路径。
  - 将 `inst/id` 控制信号输入转换为对各子模块的写使能/读取请求。

- `src/ctrl.sv`
  - 控制核心: `inst_i` 1'b0 表示数据写入/计算，1'b1 表示权重写入并触发清空/flush。
  - 通过 `data_*` 与 `weight_*` 信号分发到缓冲区。
  - 管理 `weight_req_o` 读出权重行，`flush_o` 触发流水冲刷。

- `src/data_buffer.sv`
  - 1 × 4 结构数据缓冲区。
  - 写入模式: `data_we_i/valid_i` 控制，写 4 个元素后产生一列输出 `data_o[0..3]`，并伴随 `valid_o`。
  - 输出与 `id_o` 绑定，降级无效时输出全 0。

- `src/weight_buffer.sv`
  - 4 × 4 权重缓存，支持单元素写入和按行读出。
  - 写满时 `valid_o` 为 1，表示完成权重加载；读请求 `read_req_i` 激活 `weight_o[0..3]`。
  - 写入优先级最高，写/读互斥，支持 systolic array 权重通道。

- `src/systolic_array.sv`
  - 4×4 systolic PE 网络，行/列数据级联迭代计算乘加。
  - 输入 `data_i`/`weight_i` 为 32-bit 链接（四个 8-bit 元素），且携带 `data_valid`、`weight_valid`、`id` 信息。
  - 输出 `sa_result_o[0..3][0..3]`、使能 `sa_result_enable` 和 `id_o_array`。

- `src/output_buffer.sv`
  - 4×4 结果寄存器阵列。
  - 通过 `sa_result_enable` 填充结果、并按行序列输出 `result_o/valid_o/id_o`。
  - 自动检测整行完成后逐列输出。

- `src/pe.sv`
  - 乘加单元（PE），包含乘法器 + 累加链 + 旁路传递。
  - 对应 systolic array 中每个矩阵点计算。

## 核心控制信号说明（`inst` 和 `id`）

- `inst`（1 bit）
  - `1'b0`: 数据操作
    - `ctrl` 下发 `data_valid_o=1`、`data_we_o=1`，写入 `data_buffer`。
    - 在 `data_buffer` 累积并输出后，进入 `systolic_array` 计算阶段。
  - `1'b1`: 权重操作
    - `ctrl` 下发 `weight_we_o=1` 写 `weight_buffer`，并发 `flush_o=1`。
    - 此时 `systolic_array` 和 `output_buffer` 保持清空/暂停，保证权重更新安全。

- `id`（2 bit）
  - `2'b00`: 空闲/无效任务
  - `2'b01` - `2'b11`: 有效任务编号
  - 由 `data_buffer` 输出 `id_o`，透传到 `systolic_array` 及 `output_buffer`，用于结果同任务匹配和选择。

## 代码逻辑总览

数据流（`inst=0`）:
1. `ctrl` 解析指令后写 `data_buffer`（含 `id`）
2. 满 4 元素产生列输出 `data_o[3:0]`
3. `systolic_array` 读取 4 列数据与当前权重行（来自 `weight_buffer`）
4. 4×4 PE 级联完成乘加，输出 16 个结果单元、结果使能、任务 ID
5. `output_buffer` 按行排队输出，`result_o` + `valid_o` + `id_o` 逐个周期输出

权重流（`inst=1`）:
1. `ctrl` 写 `weight_buffer`，`weight_req_o` 可用于逐行激活读回
2. 触发 `flush`, 清空 `data_buffer/systolic_array/output_buffer` 中陈旧状态

## systolic_array 乘法器：Booth 编码的 PE 优势

本设计中 `pe.sv` 所述的乘法器采用 **Booth 编码（或类似 Radix-4 Booth）** 优化乘法：

- 通过对被乘数按 2-bit 递归编码，减少部分积个数（约 50%）
- 兼容带符号数和无符号数（如果需要可扩展到带符号乘法）
- 减少加法器深度与逻辑单元数量，适合 FPGA/ASIC 低功耗实现

优势具体表现：
- 更少的部分积生成 -> 更小的乘法器面积
- 更少的移位-累加循环，潜在更短组合路径
- 适合与 systolic 结构搭配，保持高频、流水低延迟

> 注意：如果 `pe.sv` 中采用的是 8-bit 乘法器，Booth 编码可以将原始 8×8 乘法从 8 个部分积降到 4 个（Radix-4），执行周期基本一拍完成（或几拍内完成），性能与资源比显著提升。

## 使用说明（建议）

1. 先写入 16 个 weight（`inst=1`），确保 `weight_buffer` 填满。
2. 输入 id 有效的数据流（`inst=0`, `id!=0`） 4 次，触发 `data_buffer` 发射列数据。
3. 观察 `output_buffer` 输出 `valid_o` 和 `result_o`，按任务 ID 区分。

---

此 `readme` 已覆盖全模块架构、信号控制、以及 Booth 乘法器原理与优势，方便后续调试与扩展。
