"""用 DuckDB 执行 sql/ 下的清洗与汇总脚本，结果与 pandas 版 clean_ab_data() 对齐。

运行:  python -m abtest.sql_clean   （需先 pip install duckdb，并把 src 加入 PYTHONPATH）
"""
from __future__ import annotations

from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SQL_DIR = ROOT / "sql"


def connect(root: Path | str = ROOT):
    """在仓库根目录下依次执行 01_clean.sql 和 02_analysis.sql，返回 DuckDB 连接。"""
    import os

    import duckdb

    con = duckdb.connect()
    old = os.getcwd()
    os.chdir(root)  # SQL 里的 CSV 路径相对仓库根目录
    try:
        for name in ("01_clean.sql", "02_analysis.sql"):
            con.execute((SQL_DIR / name).read_text(encoding="utf-8"))
    finally:
        os.chdir(old)
    return con


def main() -> None:
    con = connect()
    for title, query in [
        ("清洗日志", "SELECT * FROM cleaning_log"),
        ("错配记录来源", "SELECT * FROM mismatch_origin"),
        ("分组汇总", "SELECT * FROM group_summary"),
        ("分国家汇总", "SELECT * FROM country_summary"),
    ]:
        print(f"\n== {title} ==")
        print(con.sql(query))


if __name__ == "__main__":
    main()
