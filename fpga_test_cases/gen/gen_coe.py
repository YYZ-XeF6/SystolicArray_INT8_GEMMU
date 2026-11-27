"""把 vectors.py 的用例编译成板侧要加载的三块存储器:

  1) feed_ram   喂入事件流   每个事件 1 拍,16-bit:
                  bit[10]   = inst   (1=写权重, 0=喂数据)
                  bit[ 9:8] = id     (写权重时无意义)
                  bit[ 7:0] = data   (8-bit 原始值)
  2) macro_ram  每个 macro 一条,32-bit:
                  bit[ 1: 0] = task_count
                  bit[15: 4] = feed_base   (该 macro 第一个事件在 feed_ram 的下标)
                  bit[27:16] = golden_base (该 macro 第一个期望结果在 golden_ram 的下标)
  3) golden_ram 期望结果,每个 18-bit(按 macro → 任务 → 16 个值 的顺序平铺)

同时输出两种格式:
  *.coe —— Xilinx BRAM IP(Block Memory Generator)初始化
  *.mem —— Verilog $readmemh(便于 iverilog/Vivado 行为仿真)

用法:  python fpga_test_cases/gen/gen_coe.py
"""

from __future__ import annotations

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import gemmu_model as gm
import vectors

OUT_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "coe")

# 位段
FEED_INST_BIT = 10
FEED_ID_LSB   = 8
FEED_DATA_LSB = 0

MACRO_TCNT_LSB   = 0
MACRO_FEED_LSB   = 4
MACRO_GOLDEN_LSB = 16


# ------------------------------------------------------------------ 构建

def build():
    """返回 (feed_words, macro_words, golden_words, 统计信息)。"""
    feed_words = []
    macro_words = []
    golden_words = []
    info = []

    feed_base = 0
    golden_base = 0

    for m_idx, macro in enumerate(vectors.MACROS):
        W = macro["W"]
        tasks = macro["tasks"]
        assert 1 <= len(tasks) <= 3, f"{macro['name']}: 任务数须在 1..3"

        my_feed_base = feed_base
        my_golden_base = golden_base

        # --- 写权重:16 个事件,inst=1,row-major ---
        for wv in gm.weights_row_major(W):
            feed_words.append((1 << FEED_INST_BIT) | (0 << FEED_ID_LSB) | wv)

        # --- 每个任务:16 个事件,inst=0,任务 t 用 id = t+1 ---
        for t, D in enumerate(tasks):
            task_id = t + 1
            for dv in gm.feed_order(D):
                feed_words.append((0 << FEED_INST_BIT) | (task_id << FEED_ID_LSB) | dv)

        # --- 期望结果:按任务顺序平铺(每任务 16 个,row-major) ---
        for D in tasks:
            golden_words.extend(gm.expected_from_matrix(D, W))

        feed_base += 16 * (1 + len(tasks))
        golden_base += 16 * len(tasks)

        # --- macro 表 ---
        macro_words.append(
            (len(tasks) << MACRO_TCNT_LSB)
            | (my_feed_base << MACRO_FEED_LSB)
            | (my_golden_base << MACRO_GOLDEN_LSB)
        )

        info.append(dict(idx=m_idx, name=macro["name"], tasks=len(tasks),
                         feed_base=my_feed_base, golden_base=my_golden_base))

    return feed_words, macro_words, golden_words, info


# ------------------------------------------------------------------ 写文件

def write_coe(path, words, width_bits):
    digits = (width_bits + 3) // 4
    with open(path, "w", encoding="ascii") as f:
        f.write("memory_initialization_radix=16;\n")
        f.write("memory_initialization_vector=\n")
        lines = [format(w & ((1 << width_bits) - 1), "0{}x".format(digits))
                 for w in words]
        f.write(",\n".join(lines))
        f.write(";\n")


def write_mem(path, words, width_bits):
    digits = (width_bits + 3) // 4
    with open(path, "w", encoding="ascii") as f:
        for w in words:
            f.write(format(w & ((1 << width_bits) - 1), "0{}x".format(digits)) + "\n")


# ------------------------------------------------------------------ main

def main() -> int:
    feed, macro, golden, info = build()

    os.makedirs(OUT_DIR, exist_ok=True)
    write_coe(os.path.join(OUT_DIR, "feed.coe"),   feed,   16)
    write_mem(os.path.join(OUT_DIR, "feed.mem"),   feed,   16)
    write_coe(os.path.join(OUT_DIR, "macro.coe"),  macro,  32)
    write_mem(os.path.join(OUT_DIR, "macro.mem"),  macro,  32)
    write_coe(os.path.join(OUT_DIR, "golden.coe"), golden, 18)
    write_mem(os.path.join(OUT_DIR, "golden.mem"), golden, 18)

    print("=== gemmu smoke test vector compilation ===")
    print(f"macros        : {len(macro)}")
    print(f"feed events   : {len(feed)}")
    print(f"golden values : {len(golden)}")
    print()
    print(f"{'idx':>3}  {'name':<16} {'tasks':>5} {'feed_base':>9} {'golden_base':>11}")
    for r in info:
        print(f"{r['idx']:>3}  {r['name']:<16} {r['tasks']:>5} "
              f"{r['feed_base']:>9} {r['golden_base']:>11}")
    print()
    print("output dir:", os.path.normpath(OUT_DIR))
    print("  feed.coe/.mem   16-bit   feed event stream")
    print("  macro.coe/.mem  32-bit   per macro: task_count | feed_base | golden_base")
    print("  golden.coe/.mem 18-bit   expected results (macro -> task -> 16 values)")

    # 自检:模型对板上实测数据点
    print()
    gm.self_test()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
