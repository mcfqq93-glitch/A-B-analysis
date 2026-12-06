"""SQL 版清洗与 pandas 版 clean_ab_data() 口径一致。"""
import sys
from pathlib import Path

import pytest

pytest.importorskip("duckdb")
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))
from abtest.data import clean_ab_data, load_raw  # noqa: E402
from abtest.sql_clean import connect  # noqa: E402


@pytest.fixture(scope="module")
def con():
    return connect()


@pytest.fixture(scope="module")
def pdf():
    return clean_ab_data(*load_raw(), verbose=False)


def test_cleaning_log(con):
    log = con.sql("SELECT * FROM cleaning_log").df().iloc[0]
    assert log["raw_rows"] == 294_478
    assert log["mismatched_rows_removed"] == 3_893
    assert log["duplicate_user_rows_removed"] == 1
    assert log["missing_country"] == 0
    assert log["clean_rows"] == 290_584


def test_same_rows_as_pandas(con, pdf):
    sql = con.sql("SELECT user_id, \"group\", converted, country FROM clean ORDER BY user_id").df()
    pdf = pdf.sort_values("user_id")[["user_id", "group", "converted", "country"]].reset_index(drop=True)
    assert sql["user_id"].tolist() == pdf["user_id"].tolist()
    assert sql["group"].tolist() == pdf["group"].tolist()
    assert sql["converted"].tolist() == pdf["converted"].tolist()
    assert sql["country"].tolist() == pdf["country"].tolist()


def test_group_summary_matches_report(con):
    g = con.sql("SELECT * FROM group_summary").df().set_index("group")
    assert (g.loc["control", "users"], g.loc["control", "conversions"]) == (145_274, 17_489)
    assert (g.loc["treatment", "users"], g.loc["treatment", "conversions"]) == (145_310, 17_264)


def test_mismatches_come_from_duplicated_users(con):
    m = con.sql("SELECT * FROM mismatch_origin").df()
    assert m["rows_per_user"].tolist() == [2]
    assert m["mismatched_rows"].sum() == 3_893
