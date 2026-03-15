from __future__ import annotations

import argparse
import ctypes
import os
import shutil
import subprocess
import sys
from pathlib import Path

"""
    usage: python run_testbench.py [--root <project_root>] [--module <mod1,mod2,...>]
"""


def run_cmd(cmd: list[str], cwd: Path) -> tuple[int, str]:
    proc = subprocess.run(
        cmd,
        cwd=str(cwd),
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        encoding="utf-8",
        errors="replace",
    )
    return proc.returncode, proc.stdout


def parse_module_filter(raw: str | None) -> set[str] | None:
    if raw is None:
        return None
    items = [x.strip() for x in raw.split(",") if x.strip()]
    if not items:
        return None
    # allow both "data_buffer" and "data_buffer_tb"
    normalized: set[str] = set()
    for item in items:
        normalized.add(item.removesuffix("_tb"))
    return normalized


def get_short_path(path: Path) -> str:
    """Return short (8.3) path on Windows, else absolute string."""
    s = str(path)
    if os.name != "nt":
        return s

    buf = ctypes.create_unicode_buffer(260)
    result = ctypes.windll.kernel32.GetShortPathNameW(s, buf, len(buf))
    if result == 0 or result > len(buf):
        return s
    return buf.value


def discover_testbenches(testbench_dir: Path, module_filter: set[str] | None) -> list[Path]:
    tbs = sorted(testbench_dir.glob("*_tb.sv"))
    if module_filter is None:
        return tbs
    picked: list[Path] = []
    for tb in tbs:
        mod = tb.stem.removesuffix("_tb")
        if mod in module_filter:
            picked.append(tb)
    return picked


def run_one_testbench(root: Path, src_dir: Path, tb: Path, out_dir: Path, iverilog_path: str, vvp_path: str) -> tuple[bool, int]:
    out = out_dir / f"{tb.stem}.out"
    out_dir.mkdir(parents=True, exist_ok=True)

    mod_name = tb.stem.removesuffix("_tb")
    mod_src = src_dir / f"{mod_name}.sv"
    if not mod_src.exists():
        print(f"[FAIL] Missing module source for {tb.name}: {mod_src.name}")
        return False, 7

    compile_cmd = [
        iverilog_path,
        "-g2012",
        "-I",
        str(src_dir),
        "-o",
        str(out),
        str(mod_src),
        str(tb),
    ]
    rc, log = run_cmd(compile_cmd, root)
    print(f"=== Compile: {tb.name} ===")
    print(log, end="")
    if rc != 0:
        print(f"[FAIL] Compile failed for {tb.name} (exit={rc}).")
        return False, rc

    sim_cmd = [vvp_path, str(out)]
    rc, log = run_cmd(sim_cmd, root)
    print(f"=== Simulate: {tb.name} ===")
    print(log, end="")
    if rc != 0:
        print(f"[FAIL] Simulation failed for {tb.name} (exit={rc}).")
        return False, rc

    passed = "[PASS]" in log
    if passed:
        print(f"[OK] {tb.name} passed.")
        return True, 0

    print(f"[WARN] {tb.name} finished, but PASS marker not found.")
    return False, 1


def main() -> int:
    parser = argparse.ArgumentParser(description="Compile and run testbenches under testbench/.")
    parser.add_argument(
        "--root",
        type=Path,
        default=Path(__file__).resolve().parent,
        help="Project root path (default: script directory).",
    )
    parser.add_argument(
        "--module",
        type=str,
        default=None,
        help="Only run specified module(s), comma-separated. Example: --module data_buffer,ctrl",
    )
    args = parser.parse_args()

    root = args.root.resolve()
    src_dir = root / "src"
    tb_dir = root / "testbench"
    out_dir = root / "out"

    if not src_dir.exists() or not tb_dir.exists():
        print("[ERROR] Missing src/ or testbench/ directory.")
        print(f"        src dir: {src_dir}")
        print(f"        tb  dir: {tb_dir}")
        return 2

    iverilog_path = shutil.which("iverilog")
    if iverilog_path is None:
        print("[ERROR] iverilog not found in PATH.")
        return 3

    vvp_path = shutil.which("vvp")
    if vvp_path is None:
        print("[ERROR] vvp not found in PATH.")
        return 4

    iverilog_path = get_short_path(Path(iverilog_path))
    vvp_path = get_short_path(Path(vvp_path))

    src_files = sorted(src_dir.glob("*.sv"))
    if not src_files:
        print(f"[ERROR] No SystemVerilog source found in: {src_dir}")
        return 5

    module_filter = parse_module_filter(args.module)
    tbs = discover_testbenches(tb_dir, module_filter)
    if not tbs:
        if module_filter is None:
            print(f"[ERROR] No *_tb.sv found in: {tb_dir}")
        else:
            req = ", ".join(sorted(module_filter))
            print(f"[ERROR] No matching testbench for module(s): {req}")
            print(f"        expected pattern: <module>_tb.sv in {tb_dir}")
        return 6

    print(f"[INFO] Discovered {len(tbs)} testbench(es).")

    passed = 0
    failed = 0
    last_rc = 0
    for tb in tbs:
        ok, rc = run_one_testbench(root, src_dir, tb, out_dir, iverilog_path, vvp_path)
        if ok:
            passed += 1
        else:
            failed += 1
            last_rc = rc
        print("-")

    print(f"[SUMMARY] total={len(tbs)}, passed={passed}, failed={failed}")
    if failed == 0:
        print("[OK] All testbenches passed.")
        return 0

    print("[FAIL] Some testbenches failed.")
    return last_rc if last_rc != 0 else 1


if __name__ == "__main__":
    sys.exit(main())
