# DataPilot Samples

Sample projects for **DataPilot**, the multi-axis OLAP platform from [Keymnt](https://www.keymnt.com) — built around dimensions, not tables.

![DataPilot pivot view with chart and map](images/showcase-pivot.png)

## What is DataPilot?

DataPilot is a Multi-Axis OLAP platform for multidimensional analysis, enterprise reporting, dashboards, presentations, and context-aware AI. Instead of rows, columns and isolated reports, it is built on:

- **Multi-Axis Hypercube** — analyze data across multiple dimensions simultaneously
- **Composite Axis** — combine dimensions into reusable analytical perspectives
- **Measure As Dimension** — treat measures as first-class analytical dimensions
- **Analysis Context** — define analytical structures once, reuse them across dashboards, reports, slides and AI workflows

## Quick start

1. Download DataPilot Free Preview from [keymnt.com/downloads](https://www.keymnt.com/downloads)
2. Clone this repository
3. Open a sample: in DataPilot choose **File > Open** and select any `.vdp` project below
4. Explore the pivots, dashboards, scorecards and reports it contains

Windows users can also launch the guided retail sample with its helper script:

```powershell
retail\Open-Retail.ps1 -VdpDesk "C:\Program Files\DataPilot\VdpDesk.exe"
```

## Sample catalog

| Industry | Project | Demonstrates |
| --- | --- | --- |
| Education | `showcase/education/Education Outcomes.vdp` | Enrollment, tuition value, instruction cost, plan attainment |
| Energy | `showcase/energy/Energy Dispatch & Reliability.vdp` | Dispatch operations, SLA attainment, asset availability |
| Finance | `showcase/finance/Finance Planning & Variance.vdp` | Plan vs. actual, variance bridge, cost allocation |
| Healthcare | `showcase/healthcare/Healthcare Service Operations.vdp` | Service access, utilization, outcome tracking |
| HR | `showcase/hr/Workforce Planning.vdp` | Headcount, attrition, workforce cost planning |
| Manufacturing | `showcase/manufacturing/Manufacturing Operations.vdp` | Plant flow, capacity, quality and production cost |
| Marketing | `showcase/marketing/Marketing Performance.vdp` | Campaign funnel, channel performance, spend efficiency |
| Retail | `showcase/retail/Retail Trading Review.vdp` | Trading review: revenue, target tracking, regional map |
| SaaS | `showcase/saas/SaaS Growth & Retention.vdp` | MRR growth, retention ladder, churn analysis |
| Telecom | `showcase/telecom/Telecom Network & Service.vdp` | Network operations, service quality, customer metrics |
| Retail (guided) | `retail/Retail-Monthly-Executive-Review.vdp` | Minimal end-to-end sample: scorecard, dashboard, pivot |

Each showcase project contains the same analytical pattern at different business domains: executive scorecards, interactive dashboards, multi-axis pivots, and parameterized reports — all sharing one analysis context.

## Repository layout

```
retail/          guided retail sample + data generators
showcase/        ten industry projects (one folder per industry)
images/          screenshots used in this README
```

Every industry folder contains:

- `*.vdp` — the DataPilot project (compound storage)
- `*.vdp_files/` — project contents (datasets, pivots, reports, scorecards, dashboards)
- `Data/` — source data (CSV, SQLite, images)
- `manifest.json` — asset counts for the project

## Synthetic data

All data in this repository is **synthetic** — generated programmatically, with no real customers, transactions or personal information. Company names, regions and figures are fictional.

The retail sample ships with its generators so you can rebuild or extend the data:

```bash
cd retail
node Tools/build-retail.mjs Data/Retail.sqlite Data   # requires Node.js 22+ (node:sqlite)
```

## 中文快速开始

1. 从 [keymnt.com/downloads](https://www.keymnt.com/downloads) 下载 DataPilot 免费预览版
2. 克隆本仓库，在 DataPilot 中选择 **文件 > 打开**，打开任意 `.vdp` 项目
3. 每个行业示例都包含计分卡、仪表板、多维透视表和参数化报表，且共用同一分析上下文

示例数据全部由程序生成，不含任何真实客户或个人信息。

## Links

- Website: [https://www.keymnt.com](https://www.keymnt.com)
- Downloads: [https://www.keymnt.com/downloads](https://www.keymnt.com/downloads)
- Portal: [https://portal.keymnt.com](https://portal.keymnt.com)
- Support: [support@keymnt.com](mailto:support@keymnt.com)

## Notice

DataPilot, Keymnt and the sample projects in this repository are provided for evaluation and demonstration purposes. DataPilot is a commercial product; see the website for licensing terms. "DataPilot" and "Keymnt" are trademarks of Keymnt.
