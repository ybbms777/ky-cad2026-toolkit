<div align="center">

# KY CAD 2026 Toolkit · 中望机械 CAD 2026 KY 工具包

**Production-grade AutoLISP & PowerShell toolkit for ZWCAD Mechanical 2026 (Windows)**  
**面向中望机械 CAD 2026 中文版的生产级绘图与铲齿散热器工艺辅助工具包**

[![Version](https://img.shields.io/badge/version-2.0.0-blue.svg)](CHANGELOG.md)
[![Host](https://img.shields.io/badge/ZWCAD%20Mechanical-2026%20Chs-0ea5e9.svg)](#命令一览)
[![Platform](https://img.shields.io/badge/platform-Windows-0078d6.svg)](#快速开始)
[![No Admin](https://img.shields.io/badge/install-No%20Admin%20Required-16a34a.svg)](#免管理员一键部署与增量云更新)
[![Verify Manifest](https://github.com/ybbms777/ky-cad2026-toolkit/actions/workflows/verify-manifest.yml/badge.svg)](https://github.com/ybbms777/ky-cad2026-toolkit/actions/workflows/verify-manifest.yml)
[![Regression Tests](https://github.com/ybbms777/ky-cad2026-toolkit/actions/workflows/regression-tests.yml/badge.svg)](https://github.com/ybbms777/ky-cad2026-toolkit/actions/workflows/regression-tests.yml)
[![License](https://img.shields.io/badge/license-Internal%20Use-slate.svg)](LICENSE)

[**简体中文**](#简体中文) · [**English**](#english) · [**详细使用说明**](使用说明.md) · [**更新记录**](CHANGELOG.md)

</div>

---

<a id="简体中文"></a>

## 简体中文

### 项目定位

**KY CAD 2026 Toolkit** 是专为 **中望机械 CAD 2026 中文版（Windows）** 打造的工程效率工具包。  
它不是把旧插件原样搬进新版本，而是以 **2026 原生能力为基线做减法**：标注、公差、修剪延伸、栏选删除全面交还给 2026 原生功能；本工具包只聚焦 **2026 原生没有、或者公司特定工艺与旧图治理中最耗时易错的核心场景**。

---

### 核心亮点与优势

#### 1. 零冲突、零污染、零外部依赖
- **统一 `KY` 命令命名空间**：全部 13 个命令均以 `KY` 开头，绝不覆盖中望机械 CAD 2026 原生命令及 `ZWCADM.pgp` 常用别名（如折断符号 `ZD`、公差查询 `GC`、截交 `FE`、工程计算器 `JSQ`、原生 `TR`/`EX`）。
- **不碰全局系统变量**：不再修改 `ACADLSPASDOC`、`VIEWRES`、`zwcad.fmp`，避免影响机械版自带命令和图纸环境。
- **纯 AutoLISP 轻量化架构**：移除旧版外部 `.NET` DLL 与全局鼠标钩子，零宿主兼容风险、零弹窗卡顿，卸载后不留任何环境痕迹。

#### 2. 专补 2026 原生空白的四大核心能力

| 核心场景 | 对应命令 | 解决的痛点与工具优势 |
| --- | --- | --- |
| **铲齿散热器工艺计算器** | `KYJSQ` / `KYJSQP` / `KYJSQN` | 内置片厚、间距、步距、齿根距、齿宽、工艺台阶、角度推荐与末片斜面完整算法；支持单项上下公差勾选与**齿根距公差区间整数片数搜索**；支持**图上直接量取**和**一键写图**；DCL 面板不可用时自动降级为命令行版 `KYJSQP`，边输边算、切图不丢参数。 |
| **旧图框智能避让缩放** | `KYTK` / `KYBTK` | **零件完全不动，只缩移图框**；支持圈选多个标题栏/变更表遮挡物，自动切分多个候选可用区并按零件长宽比挑选**留白最少**的方案；支持精确贴合、常用标准比例切换与非等比强制填满（遇圆弧/文字/块自动全量回滚保护）。 |
| **样品图框属性三栏联填** | `KYTKE` / `KYBKE` | 跨布局自动扫描识别样品图框属性块；**只需输入一次料号数字**，自动同步写入客户编号（`KY-`）、产品编号（`样品-`）、产品料号（`01000`）三处；支持多页图框批量预览、逐字段按回车保留原值，以及可选按从左到右重排页码。 |
| **旧图文字与标注批量治理** | `KYZF` / `KYZFD`<br>`KYBZ` / `KYBZD`<br>`KYFH` | 基于对象级 `ACAD` `DSTYLE` XDATA 局部覆盖，**不动全局标注样式**；改字体（宋体 / 华文细黑 / Arial）时自动保留公差小字与工程符号，沿用 `-ZF` 样式后缀兼容历史图纸；改标注线（颜色/箭头/线宽）与改文字互不干扰；`KYFH` 一键插入沉孔/深度/直径/沉头（`ZGDT`）内联符号前缀。 |

#### 3. 免管理员一键部署与增量云更新
- **普通用户即可安装**：不再要求右键“以管理员身份运行”。`install.ps1` 将入口 [ky-toolkit.lsp](ky-toolkit.lsp) 登记到 CAD 当前配置的「启动组」，每张图纸打开自动加载；卸载仅移除启动组登记，保留文件与字体。
- **字体自动补全免权限阻塞**：`.shx` 字体直接安装到 CAD 用户支持目录（位于 `ZWCADSEARCHPATH` 内），`.ttf`/`.ttc` 字体自动注册为 Windows 当前用户字体（`HKCU` + `AddFontResourceW` + 广播 `WM_FONTCHANGE`），无需写入 `C:\Windows\Fonts`。
- **双源 SHA-256 增量云更新**：同事无需安装 Git，双击 `更新.cmd` 即可自动从 `GitHub Raw` 与 `jsDelivr` 双源拉取 `version.json`，**仅下载发生变化的文件**，逐文件校验 SHA-256（含 CDN 缓存刷新重试），替换前自动备份到 `_backup\`，出错不破坏本地版本。

#### 4. 工程级自动化质量门禁

| 检查维度 | 实现方式 | 保障效果 |
| --- | --- | --- |
| **静态语法与编码门禁** | `tests/static_check.py` | 校验全部 `.lsp`/`.ps1` 为 UTF-8 BOM、`.cmd` 为 GBK CRLF、LISP 圆括号与字符串闭合、100% `KY` 前缀无重名、入口模块清单与磁盘一致。 |
| **更新器控制流回归** | `tests/lifecycle_regression.py` | 离线隔离测试正常更新、目标文件被占用、备份失败、下载内容损坏 4 类场景，确保 `install.log` 不被覆盖、异常时原子保旧。 |
| **分发包白名单与防泄漏** | `tests/package_test.ps1` + GitHub Actions | 自动校验 `version.json` 全部文件 SHA-256 一致性，严格禁止 `.ttf/.ttc/.otf/.shx/.dwg/.zip` 等版权字体或图纸进入公开仓库。 |
| **2026 实机冒烟测试** | `tests/cad_smoke.ps1` | 通过 `ZWCAD.Application.2026` COM 接口验证启动组自动加载、13 个命令注册、原生别名未覆盖、SHX 字体可见及 `KYJSQN` 算例回归。 |

---

### 命令一览

| 分类 | 命令 | 功能说明 | 对应模块 |
| --- | --- | --- | --- |
| **工艺计算** | `KYJSQ` / `KYJSQP` / `KYJSQN` | 铲齿散热器工艺计算器（DCL 面板 / 命令行 / 内置算例自测） | `modules/proccalc.lsp` |
| **图框缩放** | `KYTK` / `KYBTK` | 旧标题框避让遮挡物后缩放并套到零件上（零件不动） | `modules/frame.lsp` |
| **图框属性** | `KYTKE` / `KYBKE` | 样品图图框三栏料号联填与多页批量更新 | `modules/tkblock.lsp` |
| **字体治理** | `KYZF` / `KYZFD` | 按公司预设（宋体 / 华文细黑 / Arial）逐个或批量改文字与标注字体 | `modules/font.lsp` |
| **标注线治理** | `KYBZ` / `KYBZD` | 逐个或批量改标注线颜色、箭头大小、线宽（不动文字） | `modules/dimline.lsp` |
| **机械符号** | `KYFH` | 为标注或多行文字插入沉孔 / 深度 / 直径 / 沉头前缀（`ZGDT`） | `modules/symbols.lsp` |
| **状态自检** | `KYKITCHECK` | 查看当前工具包版本、安装目录与已加载命令列表 | `ky-toolkit.lsp` |

> 常规标注、形位公差、修剪延伸、栏选删除请直接使用中望机械 CAD 2026 原生功能（如智能标注 `D`、形位公差 `ZWMFCFRAME`、原生 `TR`/`EX`、`ERASE` 栏选）。详细图文步骤请查阅 [使用说明.md](使用说明.md)。

---

### 快速开始

1. **首次安装（新同事）**
   - 将带 `fonts\` 的完整安装包解压到固定目录（避免放在临时文件夹）。
   - 保存图纸并**关闭中望机械 CAD 2026**（CAD 退出时会写回启动组注册表）。
   - 双击 `一键安装.cmd`（无需管理员权限），重新打开 CAD 后输入 `KYKITCHECK` 确认加载成功。
2. **日常更新**
   - 双击 `更新.cmd`，自动比对 `version.json` 仅拉取变更文件，旧文件保存在 `_backup\`。
3. **取消自动加载**
   - 关闭 CAD 后双击 `取消自动加载.cmd` 即可移除启动组登记，工具包文件与字体均保留。

---

### 仓库结构与质量验证

```text
ky-cad2026-toolkit/
├── ky-toolkit.lsp                 # 启动组入口：校验 2026 版本、按顺序加载 modules/*.lsp
├── modules/                       # 7 个 UTF-8 BOM AutoLISP 模块（dimcore 为共享 XDATA 基础）
├── install.ps1 / update.ps1       # 免管理员安装卸载 / 双源 SHA-256 增量云更新
├── publish.ps1                    # 作者发布器：静态检查 -> 清单 -> push -> 完整安装包
├── 一键安装.cmd / 更新.cmd / 取消自动加载.cmd / 发布.cmd
├── version.json                   # 云更新清单（含白名单分发文件 SHA-256 与版本说明）
├── tests/                         # static_check.py / lifecycle_regression.py / package_test.ps1 / cad_smoke.ps1
└── .github/workflows/             # verify-manifest.yml + regression-tests.yml
```

**本地离线测试：**

```powershell
python tests\static_check.py
python tests\lifecycle_regression.py
powershell -NoProfile -ExecutionPolicy Bypass -File tests\package_test.ps1 -Repo . -Scratch "$env:TEMP\ky-pkg-test"
```

**作者发布新版（本机保留 `fonts/` 目录）：**

```powershell
.\publish.ps1 -ZipDir D:\发布 -Note "本次改动说明"
```

### 字体版权与版本说明

- **字体策略**：本公开仓库不含版权字体（`fonts/` 已加入 `.gitignore` 并受 CI 检查保护），仅作为同事的云更新源；完整安装包内附带 22 个常用字体，首次安装时自动按需补装。
- **旧版说明**：面向 ZWCAD 2020 的历史版本已冻结在旧仓库 `v1.2.53`，后续统一在本仓库维护 2026 主线。

---

<a id="english"></a>

## English

### Overview

**KY CAD 2026 Toolkit** is a lightweight, production-focused AutoLISP & PowerShell toolkit built specifically for **ZWCAD Mechanical 2026 (Simplified Chinese, Windows)**.

Rather than porting legacy overrides into a modern CAD release, v2.0.0 adopts a **native-first design**: standard dimensioning, GD&T frames, trimming/extending, and fence-erasing stay with ZWCAD Mechanical 2026's built-in commands, while this toolkit concentrates exclusively on **company-specific manufacturing calculations, legacy drawing standardization, and title-block workflows** that native tools do not cover.

---

### Key Highlights & Advantages

#### 1. Zero-Conflict & Non-Intrusive by Design
- **Dedicated `KY` Command Namespace**: All 13 commands use the `KY` prefix (`KYJSQ`, `KYTK`, `KYTKE`, `KYZF`, `KYBZ`, `KYFH`, `KYKITCHECK`, etc.), preventing collisions with native ZWCAD Mechanical commands and `ZWCADM.pgp` aliases (`ZD`, `GC`, `FE`, `JSQ`, `TR`, `EX`).
- **No Global Environment Mutation**: Leaves `ACADLSPASDOC`, `VIEWRES`, and `zwcad.fmp` untouched.
- **Pure AutoLISP Runtime**: Eliminates legacy `.NET` DLLs and global mouse hooks—zero host instability and clean, trace-free uninstallation.

#### 2. Purpose-Built for Real Mechanical Drafting Bottlenecks

| Workflow | Commands | Capabilities & Advantages |
| --- | --- | --- |
| **Skived-Fin Heatsink Process Calculator** | `KYJSQ` / `KYJSQP` / `KYJSQN` | Computes fin count, fin-root pitch span, array travel/spacing, skiving step height, recommended cutting angle, and end-fin slope in one pass. Supports per-dimension tolerance toggles with integer fin-count search across the root-span tolerance band, direct on-drawing distance picking, one-click text placement, and automatic CLI fallback (`KYJSQP`) when DCL dialogs are unavailable. |
| **Smart Legacy Title-Block Scaling** | `KYTK` / `KYBTK` | Keeps part geometry completely stationary while scaling and positioning legacy title blocks around it. Supports marking multiple obstacle regions (title table, revision table), evaluates candidate free rectangles to pick the minimal-whitespace fit, and offers exact fit, standard drafting scales, and non-uniform fill with automatic rollback if unsupported entities (arcs/text/blocks) are present. |
| **Sample Title-Block Attribute Sync** | `KYTKE` / `KYBKE` | Scans sample title blocks across layouts, updates three linked fields (`KY-`, `样品-`, `01000` prefixes) from a single numeric entry, previews changes across multiple sheets, preserves unchanged fields on Enter, and optionally renumbers pages left-to-right. |
| **Legacy Text & Dimension Styling** | `KYZF` / `KYZFD`<br>`KYBZ` / `KYBZD`<br>`KYFH` | Applies per-entity `ACAD` `DSTYLE` XDATA overrides without altering drawing-wide dimension styles. Preserves tolerance sub-text and engineering symbols during batch font updates (`SimSun` / `STXihei` / `Arial`, retaining `-ZF` style suffix compatibility); styles dimension lines/arrows/lineweights independently from text; inserts `ZGDT` mechanical prefixes (counterbore, depth, diameter, countersink). |

#### 3. Admin-Free Deployment & Verified Cloud Updates
- **No Administrator Privileges Needed**: `install.ps1` registers [ky-toolkit.lsp](ky-toolkit.lsp) in the active ZWCAD Mechanical 2026 Startup Suite (`HKCU`), copies missing `.shx` files to the user's CAD `Support` folder (in `ZWCADSEARCHPATH`), and installs missing `.ttf`/`.ttc` fonts per-user (`%LOCALAPPDATA%\Microsoft\Windows\Fonts` + `HKCU` + `AddFontResourceW` + `WM_FONTCHANGE`).
- **Dual-Source Incremental Cloud Updater**: Users update via `更新.cmd` without Git installed. `update.ps1` queries both `GitHub Raw` and `jsDelivr`, downloads only changed files listed in `version.json`, verifies every file against SHA-256 (with CDN propagation retries), and backs up replaced files into `_backup\`.

#### 4. Automated Engineering Quality Gates
- **Static Gate (`tests/static_check.py`)**: Enforces UTF-8 BOM on `.lsp`/`.ps1`, GBK CRLF on `.cmd`, balanced parentheses and closed strings, strict `KY` command naming, and loader/module parity.
- **Updater Lifecycle Tests (`tests/lifecycle_regression.py`)**: Verifies clean updates, locked targets, locked backups, and corrupted payloads in isolated fixtures.
- **Manifest & Packaging CI (`.github/workflows/`)**: Automatically validates SHA-256 hashes for every file in `version.json`, tests release zip allowlists (`tests/package_test.ps1`), and blocks copyrighted font binaries or CAD drawings from ever entering the public repository.
- **Live ZWCAD 2026 Smoke Test (`tests/cad_smoke.ps1`)**: Validates Startup Suite autoloading, all 13 `KY*` commands, untouched native commands, SHX font resolution, and `KYJSQN` regression outputs against a running `ZWCAD.Application.2026` instance.

---

### Command Reference

| Category | Commands | Description | Module |
| --- | --- | --- | --- |
| **Process Calc** | `KYJSQ` / `KYJSQP` / `KYJSQN` | Skived-fin heatsink calculator (DCL UI / CLI / self-test) | `modules/proccalc.lsp` |
| **Title Frame** | `KYTK` / `KYBTK` | Scale legacy title frame around fixed part geometry | `modules/frame.lsp` |
| **Block Editor** | `KYTKE` / `KYBKE` | Linked 3-field part-number update for sample title blocks | `modules/tkblock.lsp` |
| **Font Styling** | `KYZF` / `KYZFD` | Single / batch text & dimension font, height, and color styling | `modules/font.lsp` |
| **Dim Lines** | `KYBZ` / `KYBZD` | Single / batch dimension line color, arrow size, and lineweight | `modules/dimline.lsp` |
| **Symbols** | `KYFH` | Insert `ZGDT` mechanical symbol prefixes into dimensions / MTEXT | `modules/symbols.lsp` |
| **Diagnostics** | `KYKITCHECK` | Print toolkit version, install path, and registered commands | `ky-toolkit.lsp` |

---

### Quick Start & Verification

1. **First-time Install**: Extract the full release zip (which bundles `fonts\`) to a permanent folder, close ZWCAD Mechanical 2026, and run `一键安装.cmd` (no admin required). Open CAD and run `KYKITCHECK`.
2. **Incremental Update**: Run `更新.cmd` anytime to pull only modified files from this repository.
3. **Uninstall Autoload**: Close CAD and run `取消自动加载.cmd` (keeps toolkit files and installed fonts).

**Offline Checks:**

```powershell
python tests\static_check.py
python tests\lifecycle_regression.py
powershell -NoProfile -ExecutionPolicy Bypass -File tests\package_test.ps1 -Repo . -Scratch "$env:TEMP\ky-pkg-test"
```

**Maintainer Release (requires local `fonts/` directory):**

```powershell
.\publish.ps1 -ZipDir D:\Release -Note "Release summary"
```

> **Font & Legacy Policy**: Third-party fonts (`fonts/`) are excluded from this public repository via `.gitignore` and CI guards; they are bundled only in offline full installation archives for internal use (see [LICENSE](LICENSE)). The legacy ZWCAD 2020 line is frozen at `v1.2.53` in the archived repository.
