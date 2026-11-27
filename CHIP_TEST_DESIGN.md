# gemmu 芯片级验证设计（ZYNQ-7020 板级 bring-up & 功能验证 · v2 COE 方案）

> 状态：设计 v2（定稿，待补板级参数）。被测对象为已流片回板的真芯片，
> 测试平台为 ZYNQ-7020，激励与自检全部在 PL 内实现。
> 本文档为后续编写 chip_test/ 下 RTL、COE 与约束的依据。
>
> v2 相对 v1 的变化：去掉 PL 内 shadow 参考，改为 **COE 喂输入 +
> 离线 python 模型生成标准结果(期望 COE) + 纯 PL 串口输出比对结果**。
> 依据：前端 RTL 已过 testbench，本验证只关心“真芯片是否按已验证行为工作”。

## 1. 目标与定位

前端 RTL 已通过 Icarus/Questa testbench 验证，故本阶段不再重复验证 RTL 逻辑本身，
而是**直接验证真芯片的具体功能是否与预期一致**。将“测试 bench”搬运到
ZYNQ-7020 PL：

- 输入用 **写死的 COE 文件**初始化到 BRAM，喂给真芯片。
- 真芯片结果与**离线 python 矩阵模型算出的标准结果**比对。
- 结果通过 **纯 PL UART_TX** 串口输出，辅以 **LED**（全过绿 / 有 fail 红）。

### 已验证的 DUT 行为（激励与比对写法依据）

- 接口为裸握手，无 backpressure / 无总线；`top_module` 每拍采样
  `inst_i / id_i / data_i`。
  - 写权重：`inst_i=1`，连续 16 拍，每拍一个 8-bit 元素，row-major；
    **ctrl 自数地址**，测试端不必给地址。
  - 喂数据：`inst_i=0, id_i ∈ {01,10,11}`，数据列主序，每 4 拍一组
    （data_buffer 攒满一列输出一次），共 16 拍一个 4×4。
  - `id=00` = 空闲。
- **数据遍历次序（项目约定，勿忘）**：gemmu 的**输入与输出都是"先遍历列、
  再遍历行"的次序**送入/送出（同一组内下标按列递增：[…][0]→[…][1]→…）。
  上板 driver 按此次序灌输入、scoreboard 按此理解输出。
  ⚠ 具体下标语义（到底哪个维度是"列/行"）在写 python 期望模型时再对照 RTL 锁定。
- 权重行地址由 `ctrl` 在喂数据过程中自增（`data_counter` 回绕时
  `weight_r_addr+1`），测试端只保证「16 权重 → 16 数据（带非零 id）」顺序。
- 结果是延迟 + 乱序出现：systolic 是 16 步归约型脉动阵，`output_buffer`
  再按行吐 `result_o/valid_o/id_o`。结果按 `id_o` 区分、按固定流水延迟到达。

> ⚠ 待办（python 模型前置必做）：**推导并锁定 gemmu 真实矩阵语义**
> ——结果究竟等于哪种矩阵乘、数据/权重打包方向、有符号扩展方式、16 步归约
> 与到达顺序。语义未锁定前不要写期望生成器，否则“全绿但全错”。

## 2. 总体两条链路

```
【离线 gen/(你电脑上跑一次)】
  定义测试用例(权重 + data 任务 + id)
        │ vectors.py
        ▼
  输入 COE(权重 + 数据) ──────────────┐
        │                              │ python 矩阵模型
        ▼                              ▼
  期望 COE(每个 case 每个 id 的标准结果)  ←  + 每 id 期望条数小表
        │
        ▼
┌────────────────────────────────────────────┐
│ 上板 ZYNQ-7020 PL (chip_test/)               │
│   COE → BRAM 初始化(stim_ram / golden_ram)   │
│   campaign_ctrl 逐 case 串行执行             │
│   driver 灌真片 → monitor 采样               │
│   scoreboard 按 id 查期望比对                │
│   stats + uart_tx(纯PL) 打 PASS/FAIL        │
│   led_ctrl 全过绿 / 有fail红                │
└────────────────────────────────────────────┘
```

## 3. 用例(数据)组织模型

- 一个 **case** = 1 组权重(16 字节)+ 若干 data 任务(每任务 16 字节、
  **case 内 id 互不相同**，如 01/02/03)。
- **串行执行**：`campaign_ctrl` 跑完一个 case，必须等 `scoreboard` 报告
  “该 case 所有 id 结果收齐、比对完”，才进下一个 case（给足排水时间）。
- 每 case 结束 **reset per-id 期望指针** → 跨 case id 允许重复，
  无需处理 case 间输出交错。
- 期望 COE 按 `(case, id, 到达序号)` 存；scoreboard 每采到 `valid(id)`
  就取该 id 下一条期望比对。

## 4. 参考/标准结果生成（离线，重点风险）

- **来源**：独立 python 矩阵模型（非仿真 dump）。模型必须逐 bit 复刻 gemmu
  语义（见 §1 ⚠ 待办）。**语义未锁定前不得产出期望 COE。**
- **交叉校验建议**（强推，一次即可）：python 模型算出的结果，用
  `testbench/` 里现有用例或一次 Icarus 运行对拍；对不上立刻回头改模型或
  重新审视对 gemmu 语义的判断——这一步能把“手写模型错”的风险一次性摁住。
- 可额外留 1~2 个**可手算锚点**（单位阵权重 + 单1数据），期望手写死，用于
  板上冒烟时肉眼/波形确认链路。

## 5. 上板 PL 架构（无 shadow）

```
chip_tester_top
├─ clkgen / reset_ctrl      # 时钟(ODDR 出芯片clk)+ 复位
├─ campaign_ctrl            # 逐 case 串行执行的调度状态机
├─ stim_ram                 # COE 初始化的输入 BRAM(权重 + 数据任务)
├─ golden_ram               # COE 初始化的期望 BRAM + 每case每id期望条数
├─ driver                   # 依 campaign_ctrl 把 inst/id/data 摆到芯片引脚
├─ monitor                  # IOB 采样真片 valid_o/id_o/result_o
├─ scoreboard               # 按 id 逐条取期望比对,统计 pass/fail
├─ stats                    # 计数 + 首处失配锁存(宏,id,期望,实际,拍序)
├─ uart_tx / led_ctrl       # 纯PL串口详情 + LED
└─ watchdog                 # case 超时判卡死
```

### 关键模块职责
- **driver**：状态 IDLE → `WEIGHT_LOAD`(16 拍 inst=1) →
  `DATA_FEED`(逐任务 16 拍 inst=0,id 非零) → 交回 campaign_ctrl 等待收齐。
- **scoreboard**：只看 `valid_o` 脉冲 → `id_o` 定位 case 内该 id 的期望
  序列 → 取第 `recv_cnt` 条比对 → recv_cnt++。不依赖绝对拍号，免疫流水延迟。
- **watchdog**：某 case 启动后超过 X 千周期仍未收齐 → 判卡死，报异常。
- **report**：串口打印每 case / 汇总 PASS-FAIL 与首处失配；LED 收尾指示。

## 6. 分阶段推进（bring-up 优先，链路与数值解耦）

| 阶段 | 目的 | 判别 | 依赖 |
|---|---|---|---|
| P0 平台预仿真 | 用前端RTL当DUT + 期望COE，验证上板比对逻辑自洽 | Icarus 全过 | 纯 RTL |
| P1 板上时钟复位 | 板子/时钟/复位正常 | LED locked+复位+时钟 | 板级参数 |
| P2 最小 case 冒烟 | 灌一个最小 case 能出 valid 且结果≈锚点 | LED 绿 / UART | P1 |
| P3 全量 COE 回归 | 逐 case 逐 id 比对全过 | UART 详情 + LED 全绿 | P2 |

## 7. COE / 目录组织（新建 chip_test/）

```
chip_test/
  gen/
    vectors.py        # 定义测试用例(权重+data任务+id)
    model.py          # gemmu python 矩阵语义模型 → 标准结果
    gen_coe.py        # 输出 输入COE + 期望COE + 条数表
    check_vs_sim.py   # (可选) 用前端RTL对拍校验模型
  coe/                # 生成的 .coe 输出
  constraints/
    chip_test.xdc     # 引脚/时钟/IOB/串口TX 约束
  src/
    chip_tester_top.sv
    clkgen.sv  reset_ctrl.sv
    campaign_ctrl.sv  driver.sv
    stim_ram.sv  golden_ram.sv
    monitor.sv  scoreboard.sv  stats.sv
    uart_tx.sv  led_ctrl.sv  watchdog.sv
  tb/
    tb_chip_tester_top.sv    # P0 平台预仿真
```

## 8. 待补 / 待确认（用户提供）

- [ ] gemmu 真实矩阵语义推导并确认（python 模型前置）
- [ ] 板级参数：板载晶振频率、芯片预期时钟频率
- [ ] 连线通道 / 引脚方案（PMOD / FMC / 自做板）
- [ ] 串口 TX 所在引脚与波特率（纯 PL UART，默认 115200）
- [ ] 测试向量规模（多少 case、每 case 多少任务）——决定 BRAM 深度

## 9. 落地节奏建议

1. **先锁定 gemmu 语义**（§1 ⚠），写 `gen/model.py` 并用 Icarus 对拍校验。
2. 产出 `gen_coe.py` 与首批 COE（含 1 个冒烟锚点 case）。
3. P0：写 PL 骨架 + `tb_chip_tester_top.sv`，Icarus 预仿真跑通比对逻辑。
4. P1~P2：板级参数到位后定 clkgen/复位/LED 冒烟，跑通最小 case。
5. P3：全量 COE 回归，UART + LED 收尾。
