# KY 工具包 · ZWCAD Mechanical 2026 Toolkit

> 面向 **中望机械 CAD 2026 中文版（Windows）** 的轻量级、零冲突绘图与铲齿散热器工艺辅助工具包。  
> A lightweight, zero-conflict AutoLISP productivity and skived-fin heatsink process toolkit for **ZWCAD Mechanical 2026 (Windows)**.

[![Version](https://img.shields.io/badge/Version-2.0.0-0969da?style=flat-square)](CHANGELOG.md)
[![Target](https://img.shields.io/badge/ZWCAD_Mechanical-2026_(Windows)-1f883d?style=flat-square)](README.md)
[![Runtime](https://img.shields.io/badge/Pure-AutoLISP_(Zero_DLL)-8250df?style=flat-square)](ky-toolkit.lsp)
[![Install](https://img.shields.io/badge/Install-No_Admin_Required-bf8700?style=flat-square)](install.ps1)
[![Verify Manifest](https://github.com/ybbms777/ky-cad2026-toolkit/actions/workflows/verify-manifest.yml/badge.svg)](https://github.com/ybbms777/ky-cad2026-toolkit/actions/workflows/verify-manifest.yml)
[![Regression Tests](https://github.com/ybbms777/ky-cad2026-toolkit/actions/workflows/regression-tests.yml/badge.svg)](https://github.com/ybbms777/ky-cad2026-toolkit/actions/workflows/regression-tests.yml)

**语言导航 / Language**: [简体中文](#简体中文) | [English](#english)

---

<a id="简体中文"></a>
## 简体中文

### 为什么需要 KY 工具包？

中望机械 CAD 2026 已经原生覆盖了智能标注（`D`）、形位公差、快速修剪/延伸（`TR`/`EX`）等通用机械功能；但在真实产线出图场景下，仍有四类高频、非标准但极其耗时的刚需：

1. **铲齿散热器工艺参数核算**（片数、齿根距公差区间排齿、阵列位移、铲切台阶高、角度推荐与末片斜面）；
2. **旧版非标图框套零件**（零件保持原位不动，图框按多块遮挡物智能避让并缩放贴合）；
3. **公司样品图多页属性联填**（客户编号 / 产品编号 / 产品料号三处同号异格式同步写入）；
4. **外协及历史旧图批量规范化**（不破坏原标注样式，局部统一字体、字高、颜色、标注线与机械符号）。

**KY 工具包 2.0.0** 专攻 2026 原生覆盖不到的公司工艺与旧图治理痛点，克制而精准，开箱即用。

---

### 核心亮点与优势

#### 1. 零冲突、零污染（Zero-Conflict & Non-Intrusive）
* **全命令 `KY` 命名空间**：全部 13 个命令统一以 `KY` 开头，绝不覆盖中望机械 2026 原生命令及 `ZWCADM.pgp` 快捷键（保留原生 `ZD` 折断符号、`GC` 公差查询、`FE` 截交、`JSQ` 工程计算器、`TR`/`EX` 剪延）。
* **不篡改 CAD 全局环境**：不修改 `ACADLSPASDOC`、`VIEWRES`、`zwcad.fmp`，不注入外部 `.NET` DLL 或全局鼠标钩子，零宿主稳定性风险。
* **可逆卸载**：运行 `取消自动加载.cmd` 即可干净移除启动组登记，图纸与字体零残留损坏。

#### 2. 四大专精模块，直击高频痛点
* **铲齿散热器工艺计算器（`KYJSQ` / `KYJSQP` / `KYJSQN`）**
  * 面板（DCL）边输边算，若面板环境不可用自动降级为命令行版（`KYJSQP`）。
  * 严格区分「齿根距（两端外边总距）」与「阵列总计（复制位移）」，支持单项上下公差开关与**完整整数片数区间搜索**，自动给出图纸标称片数、实际排齿片数、阵列「总计 / 介于」、铲切台阶高、角度建议及末片斜面。
  * 支持**图上直接量取**尺寸并**一键将结果写入图纸**，同图重复打开自动保留上次参数。
* **旧标题框智能避让缩放（`KYTK` / `KYBTK`）**
  * **零件绝对不动，只缩放并移动图框**。
  * 支持圈选标题栏、变更记录表等多块遮挡物，算法自动切分所有候选可用矩形，并结合零件长宽比自动挑选**留白最少**的方案。
  * 支持「精确贴合 / 常用标准比例（`S`）/ 四边自定义余量（`M`）/ 非等比强制填满（`F`，遇到圆弧/文字/块自动全量回滚保护）」，执行后单次 `U` 完整撤销。
* **样品图框属性三栏联填（`KYTKE` / `KYBKE`）**
  * 跨所有布局自动扫描识别属性图框，只输入一次料号数字（如 `001`），自动按规范联动填充：`客户编号 = KY-001`、`产品编号 = 样品-001`、`产品料号 = 01000001`。
  * 多页图纸支持批量修改与逐图框变更预览，默认保留原页码并支持按从左到右顺序按需重排页码。
* **工程旧图样式精细批量治理（`KYZF` / `KYZFD` / `KYBZ` / `KYBZD` / `KYFH`）**
  * 采用对象级 `ACAD` XDATA 局部覆盖，**不污染图纸原有标注样式**。
  * `KYZF`/`KYZFD` 批量切换宋体 / 华文细黑 / Arial、字高与文字颜色，自动保护公差小字与 `Ø` / 沉孔等工程符号不被破坏，沿用 `-ZF` 样式后缀无缝兼容旧图。
  * `KYBZ`/`KYBZD` 独立修改标注线颜色、箭头大小与线宽，与改文字完全解耦，互不覆盖。
  * `KYFH` 快速插入沉孔、深度、直径、沉头机械符号前缀（`ZGDT` 字体），保留原有数字字体和尺寸值。

#### 3. 免管理员一键部署 + 双源校验云更新
* **零管理员权限安装**：通过中望 CAD 原生「启动组」注册自动加载；缺失 `.shx` 直接装入 CAD 用户支持目录，缺失 `.ttf`/`.ttc` 通过 Windows Per-User 字体机制（`HKCU` + `AddFontResourceW` + `WM_FONTCHANGE`）安装并广播生效，普通办公电脑双击即可完成。
* **秒级增量云更新（`更新.cmd`）**：内置 **GitHub Raw + jsDelivr** 双源自动切换、CDN 缓存重试与逐文件 **SHA-256 指纹强校验**；仅下载变化文件（通常几 KB），替换前自动备份旧版到 `_backup\<时间戳>\`，且永不覆盖本地 `fonts\` 和日志。

#### 4. 工程化质量门禁
* **离线静态检查（`tests/static_check.py`）**：自动校验 LISP/PS1 UTF-8 BOM 与 CMD GBK CRLF 编码、全局括号与引号配平、强制 `KY` 命令前缀、模块清单与自检列表一致性。
* **自动化测试与 CI**：内置更新器控制流回归（`tests/lifecycle_regression.py`）、完整包白名单校验（`tests/package_test.ps1`）、2026 实机冒烟脚本（`tests/cad_smoke.ps1`），并由 GitHub Actions 自动核对 `version.json` 全部文件指纹、严防版权字体误入公开仓。

---

### 命令一览

| 命令 | 所属模块 | 功能说明 |
| --- | --- | --- |
| `KYJSQ` | `proccalc.lsp` | 铲齿散热器工艺计算器（DCL 实时面板，支持图上量取与写图） |
| `KYJSQP` | `proccalc.lsp` | 铲齿散热器工艺计算器（命令行交互版，面板不可用时自动降级） |
| `KYJSQN` | `proccalc.lsp` | 工艺计算器内置多组算例无界面自测入口 |
| `KYTK` / `KYBTK` | `frame.lsp` | 旧标题框按零件范围与遮挡物避让智能缩放套图（零件不动） |
| `KYTKE` / `KYBKE` | `tkblock.lsp` | 样品图图框属性编辑器（一次输料号数字，三栏联填 + 多页预览） |
| `KYZF` / `KYZFD` | `font.lsp` | 逐个 / 批量改文字与标注字体（宋体 / 华文细黑 / Arial）、字高和文字颜色 |
| `KYBZ` / `KYBZD` | `dimline.lsp` | 逐个 / 批量改标注线颜色、箭头大小、线宽（不影响文字） |
| `KYFH` | `symbols.lsp` | 为标注或多行文字添加机械符号前缀（1 沉孔 / 2 深度 / 3 直径 / 4 沉头） |
| `KYKITCHECK` | `ky-toolkit.lsp` | 查看工具包当前版本号、安装目录及全部命令列表 |

> **与原生功能分工**：智能标注（`D`）、形位公差、修剪/延伸（`TR`/`EX`）、栏选删除等通用能力请直接使用中望机械 CAD 2026 原生命令。详细操作图解与参数定义请查看 [使用说明.md](使用说明.md)。

---

### 快速开始

1. **首次安装（新同事）**
   * 获取含 `fonts\` 目录的完整安装包，解压到固定目录（请勿放在临时文件夹）。
   * 保存图纸并**关闭所有中望机械 CAD 2026 窗口**。
   * 双击 **`一键安装.cmd`**（无需管理员权限），自动完成启动组登记与缺失字体补装。
   * 重新打开中望机械 CAD 2026，新建或打开任意图纸，输入 `KYKITCHECK` 确认加载成功。
2. **日常升级**
   * 双击 **`更新.cmd`**，自动比对并增量下载新文件，旧版备份至 `_backup\`，重新打开图纸生效。
3. **取消自动加载**
   * 关闭 CAD 后双击 **`取消自动加载.cmd`**；仅移除启动组登记，保留本地工具包与已装字体。

---

### 目录结构、验证与发布

```text
ky-cad2026-toolkit/
├── ky-toolkit.lsp                 # 启动组入口，按注册表 Root 依次加载模块
├── modules/                       # 7 个核心 AutoLISP 模块（UTF-8 BOM）
│   ├── dimcore.lsp                # 标注 XDATA 公共基础
│   ├── frame.lsp / tkblock.lsp    # 图框缩放与样品属性编辑
│   ├── font.lsp / dimline.lsp     # 字体与标注线批量治理
│   ├── symbols.lsp / proccalc.lsp # 机械符号与铲齿工艺计算器
├── install.ps1 / update.ps1       # 免管理员安装卸载 / 双源增量云更新
├── publish.ps1                    # 作者发布器（静态检查 -> 清单 -> 推送 -> 完整 zip）
├── tests/                         # 离线静态检查、更新器回归、打包校验、2026 实机冒烟
└── version.json                   # 云更新清单（全部白名单分发文件 SHA-256）
```

* **离线验证（无需打开 CAD）**：
  ```powershell
  python tests\static_check.py
  python tests\lifecycle_regression.py
  powershell -NoProfile -ExecutionPolicy Bypass -File tests\package_test.ps1 -Repo . -Scratch "$env:TEMP\ky-pkg-test"
  ```
* **2026 实机冒烟验收**（安装完成后打开 CAD 新建空白图执行）：
  ```powershell
  powershell -NoProfile -ExecutionPolicy Bypass -File tests\cad_smoke.ps1
  ```
* **字体版权说明**：本公开仓库不含版权字体（`fonts/` 已加入 `.gitignore` 并在 CI 中强制拦截）；完整安装包由作者在本地合并 `fonts/` 后通过 `publish.ps1` 打包分发：
  ```powershell
  .\publish.ps1 -ZipDir D:\发布 -Note "本次改动说明"
  ```
* **旧版归档**：旧的中望 CAD 2020 版本停留在旧仓库的 `v1.2.53`，后续统一在本仓库维护 2026 主线。

---

<a id="english"></a>
## English

### Overview

**KY Toolkit (`ky-cad2026-toolkit`)** is a production AutoLISP toolkit tailored for **ZWCAD Mechanical 2026 (Simplified Chinese, Windows)**.

Rather than duplicating features already built into ZWCAD Mechanical 2026 (such as smart dimensioning `D`, native `TRIM`/`EXTEND`, and GD&T frames), KY Toolkit focuses strictly on high-frequency, domain-specific workflows: **skived-fin heatsink process calculations**, **obstacle-aware legacy title-block scaling**, **multi-sheet sample block attribute synchronization**, and **non-destructive batch styling for legacy DWGs**.

---

### Key Highlights & Advantages

* **Zero-Conflict & Non-Intrusive Architecture**
  * All 13 commands are prefixed with `KY`, preserving every native ZWCAD Mechanical 2026 command and PGP alias (`ZD`, `GC`, `FE`, `JSQ`, `TR`, `EX`).
  * Pure AutoLISP with **zero external `.NET` DLLs or global mouse hooks**; never mutates global CAD settings such as `ACADLSPASDOC`, `VIEWRES`, or `zwcad.fmp`.
  * Cleanly reversible via `取消自动加载.cmd` without touching user drawings or installed fonts.
* **Domain-Specific Productivity Modules**
  * **Skived-Fin Heatsink Process Calculator (`KYJSQ` / `KYJSQP` / `KYJSQN`)**: Real-time DCL calculator (with automatic CLI fallback) computing fin count, root-span tolerance search across full integer intervals, array pitch/total travel, skiving step height, recommended cutting angle, and end-fin bevel. Supports on-drawing distance picking and one-click text placement.
  * **Obstacle-Aware Title-Block Scaling (`KYTK` / `KYBTK`)**: Scales and fits legacy title frames around parts **without moving the part geometry**. Cuts candidate free rectangles around user-marked obstacles (title blocks, revision tables) and picks the minimum-whitespace fit, supporting exact fit, standard scales (`S`), per-side margins (`M`), and guarded non-uniform fill (`F`) with full rollback.
  * **Sample Title-Block Batch Editor (`KYTKE` / `KYBKE`)**: Scans attributed title blocks across all layouts; enter a numeric part code once (e.g. `001`) to update `KY-001`, `样品-001`, and `01000001` together with per-frame diff preview and optional page-number re-sequencing.
  * **Non-Destructive Legacy Styling (`KYZF` / `KYZFD` / `KYBZ` / `KYBZD` / `KYFH`)**: Applies per-entity `ACAD` XDATA overrides without altering global dimension styles—preserving embedded tolerance text and engineering symbols while keeping text styling and dimension-line styling independent.
* **Zero-Admin Installation & Verified Incremental Cloud Updates**
  * Registers autoloading via ZWCAD's native Startup Suite (`HKCU`), copies missing `.shx` fonts to the ZWCAD user `Support` folder, and installs missing `.ttf`/`.ttc` fonts per-user (`%LOCALAPPDATA%\Microsoft\Windows\Fonts` + `HKCU` + `AddFontResourceW` + `WM_FONTCHANGE`)—**no Administrator privileges required**.
  * `更新.cmd` performs incremental delta updates over dual mirrors (**GitHub Raw + jsDelivr**) with CDN cache retry, strict per-file **SHA-256 verification**, and automatic pre-update backups under `_backup\`.
* **Built-In Quality Gates & CI**
  * Offline static checks (`tests/static_check.py`) enforce UTF-8 BOM / GBK CRLF encoding invariants, balanced parentheses, `KY` command naming, and module manifest alignment.
  * Automated updater control-flow tests (`tests/lifecycle_regression.py`), distribution whitelist checks (`tests/package_test.ps1`), live ZWCAD 2026 smoke testing (`tests/cad_smoke.ps1`), and GitHub Actions manifest/font-leak guards.

---

### Command Reference

| Command | Module | Description |
| --- | --- | --- |
| `KYJSQ` | `proccalc.lsp` | Skived-fin heatsink process calculator (DCL dialog, live calculation, pick & write) |
| `KYJSQP` | `proccalc.lsp` | Command-line heatsink calculator (automatic fallback if DCL is unavailable) |
| `KYJSQN` | `proccalc.lsp` | Headless built-in benchmark cases for automated regression checks |
| `KYTK` / `KYBTK` | `frame.lsp` | Scale & fit legacy title frames around parts with obstacle avoidance (parts stay fixed) |
| `KYTKE` / `KYBKE` | `tkblock.lsp` | Sample title-block attribute editor (single code updates 3 fields + batch preview) |
| `KYZF` / `KYZFD` | `font.lsp` | Single / batch font, text height, and text color updates (SimSun / STXihei / Arial) |
| `KYBZ` / `KYBZD` | `dimline.lsp` | Single / batch dimension line color, arrow size, and lineweight overrides |
| `KYFH` | `symbols.lsp` | Insert inline mechanical symbol prefixes (counterbore / depth / diameter / countersink, `ZGDT`) |
| `KYKITCHECK` | `ky-toolkit.lsp` | Print toolkit version, install root, and registered command list |

---

### Quick Start

1. **First-Time Install**: Extract the full distribution package (which includes `fonts\`) to a permanent folder, close ZWCAD Mechanical 2026, and run `一键安装.cmd` (no Admin required). Reopen ZWCAD 2026 and run `KYKITCHECK`.
2. **Cloud Update**: Run `更新.cmd` anytime to pull only modified files with SHA-256 verification and automatic backup.
3. **Uninstall**: Close ZWCAD Mechanical 2026 and run `取消自动加载.cmd` to remove Startup Suite registration while preserving local files and fonts.

---

### Font Policy, Verification & Release

* **Font Policy**: Third-party fonts are excluded from this public repository (`.gitignore` + CI enforcement) and bundled locally into full offline installer archives only.
* **Offline Checks**:
  ```powershell
  python tests\static_check.py
  python tests\lifecycle_regression.py
  powershell -NoProfile -ExecutionPolicy Bypass -File tests\package_test.ps1 -Repo . -Scratch "$env:TEMP\ky-pkg-test"
  ```
* **Release (Maintainer Only)**:
  ```powershell
  .\publish.ps1 -ZipDir D:\Release -Note "Release summary"
  ```

See [使用说明.md](使用说明.md) for the complete Chinese user manual and [CHANGELOG.md](CHANGELOG.md) for version history.
