# fpga_test_cases —— gemmu 流水线式冒烟测试(COE 向量比对)

在已跑通的 bring-up 基础上,做**多组用例、按 id 流水、逐值比对期望结果**的冒烟测试。
用例与期望由 Python 生成,板侧从 ROM 读入并自动比对,结果通过串口输出。

---

## 1. gemmu 语义(已锁定,并用板上实测验证)

```
输入:16 个 8-bit 值,按 4 个一组依次喂入
      第 k 组 = 数据矩阵 D 的第 k 列,即  D[i][k] = v[4k + i]
权重:W 按 row-major 写入 16 字节
结果:R = D · W     (W 为单位阵时 R = D)
输出:按 row-major 顺序给出 16 个值
```

**验证数据点**(板上实测):

| 项 | 值 |
|---|---|
| feed | `1 2 3 4 5 6 7 10 11 12 13 14 15 16 17 20` |
| 期望输出 | `1 5 11 15 2 6 12 16 3 7 13 17 4 10 14 20` |
| 模型输出 | 同上 → **PASS** |

模型见 `gen/gemmu_model.py::self_test()`。

---

## 2. 目录

```
fpga_test_cases/
  gen/
    gemmu_model.py   语义模型(D·W)+ 自检
    vectors.py       用例定义(macro = 权重 + 若干任务)
    gen_coe.py       编译用例 → COE / MEM
  coe/               生成物(feed / macro / golden 三组,各 .coe 与 .mem)
  src/               (待写)板侧 RTL:case_test_top / campaign_ctrl / scoreboard
  README.md          本文件
```

> **公共模块不复制**:`clk_div / monitor / led_ctrl / watchdog / uart_tx` 继续用
> `../fpga_test/src/` 里的那一份,两个 Vivado 工程都引用同一路径。
> ⚠ Add Sources 时**不要勾选 "Copy sources into project"**,否则又会出现"改了不生效/旧副本"的问题。

---

## 3. 用例组织模型

```
macro = 1 组权重(4x4,row-major 16 字节)
      + N 个 data 任务(1 <= N <= 3,任务 t 使用 任务 id = t+1)
```

**流水线约束(来自 DUT 行为)**:

- 写权重 `inst=1` 会触发 `flush`,清空 `data_buffer / systolic_array / output_buffer`
  → **跨权重无法流水**;
- 所以:**macro 内部各任务背靠背喂入(这里才是流水)**;
  **macro 之间必须等上一组结果全部收齐**再写下一组权重。

每个任务产出 **16 个结果**,按 row-major;不同任务的结果按 `id` 区分。

---

## 4. 存储器格式(板侧加载)

| 存储 | 宽度 | 含义 |
|---|---|---|
| `feed_ram` | 16-bit | 喂入事件,每个事件一拍:`bit[10]=inst`,`bit[9:8]=id`,`bit[7:0]=data` |
| `macro_ram` | 32-bit | 每个 macro 一条:`bit[1:0]=task_count`,`bit[15:4]=feed_base`,`bit[27:16]=golden_base` |
| `golden_ram` | 18-bit | 期望结果,按 `macro → 任务 → 16 个值` 平铺 |

- `feed_base` / `golden_base` 是该 macro 在对应 ROM 中的起始下标;
- 每 macro 的喂入事件数 = `16 * (1 + task_count)`;
- 每 macro 的期望值数   = `16 * task_count`。

`*.coe` 供 Xilinx BRAM IP(Block Memory Generator)初始化;
`*.mem` 供 `$readmemh`(行为仿真 / 分布式 ROM)。

---

## 5. 生成用法

```bash
python fpga_test_cases/gen/gen_coe.py
```

输出编译摘要(macro 数、事件数、期望值数、每个 macro 的 base)+ 语义自检结果,
并在 `coe/` 生成六个文件。

改用例只需编辑 `gen/vectors.py` 后重新运行。

---

## 6. 现有用例

| # | 名称 | 权重 | 任务数 | 覆盖点 |
|---|---|---|---|---|
| M0 | `M0_identity` | 单位阵 | 3 | 基准:结果应等于数据矩阵;含递增/逆序/边界值 |
| M1 | `M1_non_id` | 非单位阵 | 2 | 乘法通路(W 有非 0/1 元素) |
| M2 | `M2_signed_w` | 含负权 | 2 | Booth 有符号乘法 |
| M3 | `M3_ones` | 全 1 | 1 | 累加通路 |

M0 的三个任务同时喂入,是"流水 + 按 id 区分结果"的核心验证。

---

## 7. 板侧计划(待写)

- `campaign_ctrl.sv`:遍历 macro 表 →
  按 `feed_base` 回放 `16*(1+task_count)` 个事件(每拍一个) →
  等 `scoreboard` 报"本 macro 结果收齐" → 下一个 macro;
- `scoreboard.sv`:收到 `valid_o=1` 时按 `id_o` 取该任务期望序列的下一条比对:
  `期望下标 = golden_base + (id-1)*16 + 该 id 已收条数`;
  失配则锁存首处失配 `(macro, id, 序号, 期望, 实际)` 并计数;
- 收齐 `16*task_count` 条即本 macro 通过;
- 报告:每个 macro 一行 + 结尾汇总(通过 macro 数 / 失配数 / 首处失配),LED 指示。
