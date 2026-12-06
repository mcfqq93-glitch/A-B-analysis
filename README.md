# 电商落地页改版 A/B 评估

[![tests](https://github.com/mcfqq93-glitch/A-B-analysis/actions/workflows/tests.yml/badge.svg)](https://github.com/mcfqq93-glitch/A-B-analysis/actions/workflows/tests.yml)
![Python](https://img.shields.io/badge/python-3.10%2B-blue)
![License](https://img.shields.io/badge/license-MIT-green)
[![在线试用](https://static.streamlit.io/badges/streamlit_badge_black_white.svg)](https://ab-analysis.streamlit.app/)

**在线试用计算器：https://ab-analysis.streamlit.app/**

> **一句话结论**：新版落地页没有带来转化提升，建议不上线、不延长实验，把资源转向下一轮改版假设。

## 1. 业务问题

一家电商公司重新设计了落地页，希望提升下单转化率。产品团队需要回答三个问题：

1. 新页面能不能上线？
2. 如果结果不显著，要不要延长实验继续观察？
3. 下一轮改版该往哪个方向做？

数据来自约 **29 万名用户**的随机实验（2017-01-02 至 01-24，Udacity 公开数据集），每个用户被随机分到旧页面（对照组）或新页面（实验组），记录是否下单。

## 2. 结论与决策

| 指标 | 旧页面 | 新页面 | 差异 |
|---|---|---|---|
| 用户数 | 145,274 | 145,310 | 分流均衡（SRM p = 0.95） |
| 转化率 | 12.04% | 11.88% | −0.16 个百分点，p = 0.19 |
| 相对提升 95% 置信区间 | | | [−3.2%, +0.7%] |

**决策：不上线，不延长实验。**

- **不上线**：新页面转化率没有显著提升，点估计还略低。
- **不延长**：实验能检测到的最小效果是 0.34 个百分点（相对 2.8%）。置信区间上界只对应 +0.66% 的相对提升，已经低于"值得上线"的门槛（假设为相对 +2%）。继续收集数据，结论也几乎不会变成"值得上线"，还会增加机会成本和中途偷看导致误判的风险。
- **结论稳健**：换一种清洗规则、改用 Bootstrap 或置换检验、按美国 / 英国 / 加拿大分别看，结论都一致。

<p align="center">
  <img src="reports/figures/02_effect_ci.png" width="720" alt="新旧页面转化率差异及 95% 置信区间">
</p>

## 3. 下一轮迭代建议

数据里能看到的现象：

- **差距从第一周到第三周都很稳定**（每周约 −0.15 个百分点）。如果是用户对新设计"不习惯"，差距应该随时间缩小；如果是"新鲜感"，提升应该在第一周最明显。两种情况都没有出现，说明新页面本身没有解决用户的转化障碍。
- **三个国家都没有显著提升**，交互检验 p = 0.29，找不到"只对某类用户有效"的细分人群，不建议只在某个国家上线。

公开数据没有页面内容、点击路径和用户属性，所以下面是**待验证的假设**，用于设计下一轮实验：

| 假设 | 下一轮怎么验证 | 需要补充的数据 |
|---|---|---|
| 改版改的是视觉，没有触及用户犹豫的真正原因（价格、信任、运费） | 先做漏斗拆解和用户访谈，找到流失最多的环节，再针对该环节设计改版 | 页面浏览 → 加购 → 下单的漏斗埋点 |
| 新老用户对改版的反应相反，互相抵消 | 按新老用户分层随机，预先登记分群分析 | 用户注册时间、历史购买 |
| 只看转化率，漏掉了客单价变化 | 把客单价、加购率设为次要指标，加载时长设为护栏指标 | 订单金额、页面性能日志 |

## 4. 分析方法

| 问题 | 方法 | 结果 |
|---|---|---|
| 数据可信吗？ | SQL / pandas 清洗错配与重复记录（含敏感性分析）、SRM 卡方检验、国家分布平衡检查 | 删除 3,893 行错配记录（全部来自出现两次的用户），换清洗规则结论不变；SRM p = 0.95 |
| 实验够灵敏吗？ | 功效分析与 MDE | 80% 功效下 MDE = 0.34pp（相对 2.8%） |
| 新页面更好吗？ | 双比例 z 检验 / 卡方检验 | 11.88% vs 12.04%，p = 0.19 |
| 效果有多大？ | Wald 置信区间 + Delta 方法相对提升区间 | 绝对 [−0.39, +0.08]pp；相对 [−3.2%, +0.7%] |
| 结论稳健吗？ | Bootstrap、置换检验 | 与 z 检验一致 |
| 对某些国家有效吗？ | 分群 + Holm/BH 多重比较校正 + 逻辑回归交互检验 | 各国均不显著；交互项 p = 0.29 |
| 怎样让以后的实验更灵敏？ | CUPED 方差缩减（模拟数据演示） | 方差 ↓57%，等价于样本量 ×2.35 |
| 为什么不能中途看结果就停？ | A/A 实验模拟 | 偷看 20 次，假阳性率从 5% 升到 23% |

**数据清洗有 SQL 和 pandas 两个版本**，口径一致，由单元测试保证两边结果逐行相同：

- [`sql/01_clean.sql`](sql/01_clean.sql)：剔除错配记录（`WHERE`）、按用户保留首次曝光（`ROW_NUMBER() OVER`）、关联国家（`LEFT JOIN`）
- [`sql/02_analysis.sql`](sql/02_analysis.sql)：错配来源排查、分组 / 分国家 / 每日汇总
- [`src/abtest/data.py`](src/abtest/data.py)：pandas 版，供 notebook 使用

所有统计方法在 [`src/abtest/stats.py`](src/abtest/stats.py) 中按公式实现，并用单元测试与 scipy / statsmodels 交叉验证。

<details>
<summary><b>更多图表</b></summary>

| | |
|---|---|
| ![每日流量与转化](reports/figures/01_daily_traffic_conversion.png) | ![功效曲线](reports/figures/02_power_curve.png) |
| ![分国家效果](reports/figures/03_segment_effects.png) | ![CUPED 模拟](reports/figures/03_cuped_simulation.png) |
| ![Bootstrap 与置换检验](reports/figures/02_bootstrap_permutation.png) | ![偷看问题](reports/figures/03_peeking.png) |

</details>

## 5. A/B 测试计算器（Streamlit）

把上面的方法做成一个网页工具，产品和运营同学不写代码也能自助使用：

- **实验前**：输入基线转化率、想检测的最小提升、每日流量，得到每组样本量和预计实验天数。
- **实验后**：输入两组用户数和转化数，得到分流检查、显著性、置信区间和中文解读；再填入业务上值得上线的最小提升，直接给出“上线 / 不上线 / 继续实验”的结论卡片。
- **载入示例**：两个页签都可一键载入示例场景（本项目真实数据等），第一次用也知道该填什么。

**在线试用：https://ab-analysis.streamlit.app/**　本地运行：`streamlit run app/streamlit_app.py`

<p align="center">
  <img src="docs/img/03_card_real_data.jpg" width="720" alt="用本项目真实数据得到的上线结论卡片">
</p>

开发过程（每个需求的提示词、AI 第一版的对错、我的修改与验证）记录在 [docs/dev_log.md](docs/dev_log.md)。

## 项目结构

```
├── sql/                   # SQL 版清洗与汇总（DuckDB 直接查询 CSV）
├── notebooks/
│   ├── 01_data_quality_eda.ipynb          # 数据清洗、SRM、时间趋势、协变量平衡
│   ├── 02_core_hypothesis_testing.ipynb   # 功效分析、z 检验、置信区间、Bootstrap、上线决策
│   └── 03_advanced_methods.ipynb          # CUPED、分群与多重比较、交互检验、偷看模拟
├── src/abtest/
│   ├── stats.py        # 统计方法（按公式实现）
│   ├── data.py         # pandas 版清洗
│   ├── sql_clean.py    # 执行 sql/ 脚本
│   ├── simulate.py     # CUPED 与偷看问题的模拟
│   └── plotting.py     # 图表样式
├── app/streamlit_app.py   # 样本量规划 + 结果显著性计算器
├── docs/dev_log.md        # 计算器 v2 的开发日志与截图
├── tests/                 # 单元测试（统计方法交叉验证、SQL 与 pandas 口径一致性）
├── data/                  # 原始数据与模拟数据（见 data/README.md）
└── reports/figures/       # notebook 生成的图表
```

## 快速开始

```bash
git clone https://github.com/mcfqq93-glitch/A-B-analysis.git
cd A-B-analysis
python -m venv .venv && source .venv/bin/activate   # Windows: .venv\Scripts\activate
pip install -r requirements.txt

pytest -q                                   # 运行单元测试
PYTHONPATH=src python -m abtest.sql_clean   # 运行 SQL 清洗并打印汇总（Windows: set PYTHONPATH=src）
jupyter notebook notebooks/                 # 按 01 → 02 → 03 顺序阅读
streamlit run app/streamlit_app.py          # 启动计算器
```

## 局限

- 数据只有一个主指标，缺少护栏指标（加载时间、退款率）和用户属性（新老用户、设备）。
- 实验期约 3 周，无法评估长期效应。
- 公开数据没有实验前指标，CUPED 只能用可复现的模拟数据演示，并用 400 次重复模拟验证无偏性。

## 数据来源

Udacity *Analyze A/B Test Results* 项目数据集（`ab_data.csv`、`countries.csv`），详见 [data/README.md](data/README.md)。

---

**English summary.** Analysis of a 290k-user e-commerce landing-page A/B test. Data cleaning in both SQL (DuckDB) and pandas, kept identical by tests; SRM, power/MDE, two-proportion z-test, delta-method relative CI, bootstrap/permutation checks, country segments with Holm/BH and an interaction test, a CUPED demo, and a peeking simulation. Recommendation: do not launch and do not extend; the 95% CI rules out any relative lift above +0.7%. A Streamlit calculator turns the methods into a self-serve tool.
