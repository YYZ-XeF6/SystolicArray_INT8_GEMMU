"""gemmu 组合语义模型(已用板上实测数据点验证)

================ 语义(板上实测确认) ================
  - 输入:16 个 8-bit 值,按 4 个一组依次喂入;
  - 第 k 组 = 数据矩阵 D 的第 k 列,即  D[i][k] = v[4k + i];
  - 权重 W 按 row-major 写入(16 个字节);
  - 结果 R = D · W  (W 为单位阵时 R = D);
  - 结果按 row-major 顺序输出(每次完整结果 = 16 个值)。

================ 实测验证数据点 ================
  v = [1,2,3,4, 5,6,7,10, 11,12,13,14, 15,16,17,20], W = I
  预期输出 = [1,5,11,15, 2,6,12,16, 3,7,13,17, 4,10,14,20]
  与板上实测输出一致(见 self_test())。
"""

from __future__ import annotations

SIZE = 4  # gemmu 为 4x4

# ---------------------------------------------------------------- 数值辅助

def s8(x: int) -> int:
    """把 8-bit 原始位模式解释为有符号整数(Booth 乘法器按有符号处理)。"""
    x &= 0xFF
    return x - 0x100 if x & 0x80 else x


def u8(x: int) -> int:
    """把整数折回 8-bit 原始位模式(用于写 COE)。"""
    return x & 0xFF


def s18(x: int) -> int:
    """把累加结果折回 18-bit 有符号(硬件累加器为 18-bit)。"""
    x &= (1 << 18) - 1
    return x - (1 << 18) if x & (1 << 17) else x


# ---------------------------------------------------------------- 基本运算

def matmul(A, B):
    """4x4 矩阵乘(按有符号解释元素)。"""
    return [[s18(sum(s8(A[i][k]) * s8(B[k][j]) for k in range(SIZE)))
             for j in range(SIZE)]
            for i in range(SIZE)]


def feed_order(D):
    """把数据矩阵 D 转成"喂入顺序":第 k 组 = D 的第 k 列。

    返回长度 16 的列表,元素为 8-bit 原始值。
    """
    return [u8(D[i][k]) for k in range(SIZE) for i in range(SIZE)]


def matrix_from_feed(v):
    """把喂入顺序 v(长度 16)还原成数据矩阵 D:D[i][k] = v[4k+i]。"""
    assert len(v) == SIZE * SIZE
    return [[s8(v[4 * k + i]) for k in range(SIZE)] for i in range(SIZE)]


def weights_row_major(W):
    """把权重矩阵 W 展平成写入顺序(row-major,16 个字节)。"""
    return [u8(W[i][j]) for i in range(SIZE) for j in range(SIZE)]


# ---------------------------------------------------------------- 期望结果

def expected_from_matrix(D, W):
    """给定数据矩阵 D 与权重 W,返回期望输出(长度 16,按行序,18-bit 位模式整数)。"""
    R = matmul(D, W)
    return [r & ((1 << 18) - 1) for i in range(SIZE) for r in R[i]]


def expected_from_feed(v, W):
    """给定喂入顺序 v(长度 16)与权重 W,返回期望输出(长度 16)。"""
    return expected_from_matrix(matrix_from_feed(v), W)


def identity():
    return [[1 if i == j else 0 for j in range(SIZE)] for i in range(SIZE)]


# ---------------------------------------------------------------- 自检

def self_test():
    """用板上实测的数据点验证模型。"""
    v = [1, 2, 3, 4, 5, 6, 7, 10, 11, 12, 13, 14, 15, 16, 17, 20]
    got = expected_from_feed(v, identity())
    want = [1, 5, 11, 15, 2, 6, 12, 16, 3, 7, 13, 17, 4, 10, 14, 20]
    ok = got == want
    print("[self_test] board-measured data point")
    print("  feed   =", v)
    print("  want   =", want)
    print("  model  =", got)
    print("  result =", "PASS" if ok else "FAIL")
    return ok


if __name__ == "__main__":
    raise SystemExit(0 if self_test() else 1)
