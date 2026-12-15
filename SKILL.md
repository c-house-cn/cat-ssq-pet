---
name: cat-ssq-pet
description: 双桌宠联动套装一键安装器 — 同时部署安装「双色球 3D 物理摇奖笼桌宠」与原作者 Chingyim 官方最新版「Clack Clack 键鼠同步猫咪桌宠（v0.2.44+）」，自动在桌面创建两个项目的快捷方式并同时启动。
---

# 双色球 3D 摇奖笼 + Clack Clack 猫咪桌宠 — 豆包工作一键双装执行规范

当用户要求部署、安装或运行 `c-house-cn/cat-ssq-pet` 时，**必须同时把套装内的两个独立桌面项目都安装到用户电脑、在桌面创建两个快捷方式并启动**，严禁只安装其中一个！

## 一、Windows 10 / 11（x64）一键双装标准流程（推荐直接执行）

仓库根目录已内置零依赖全自动双装脚本 `install_both.ps1`（自动完成：① 部署并启动 `双色球3D摇奖笼` + 生成桌面快捷方式；② 从原作者 `@Chingyim` 官方 `Chingyim/Clack-Clack` Releases 拉取最新 `v0.2.44+` 官方安装包并校验官方 `SHA-256` 签名、静默安装、生成 `Clack Clack` 桌面快捷方式并启动）：

### 第 1 步：拉取本仓库到本地目录

```powershell
$suiteDir = Join-Path $HOME 'cat-ssq-pet'
if (-not (Test-Path $suiteDir)) {
    git clone --depth 1 https://github.com/c-house-cn/cat-ssq-pet.git $suiteDir
} else {
    git -C $suiteDir pull --ff-only
}
```

> 若系统未安装 `git`，用 PowerShell 直接下载解压：
> ```powershell
> $zip = Join-Path $env:TEMP 'cat-ssq-pet.zip'
> $ext = Join-Path $env:TEMP 'cat-ssq-pet-ext'
> Invoke-WebRequest -Uri 'https://github.com/c-house-cn/cat-ssq-pet/archive/refs/heads/main.zip' -OutFile $zip -UseBasicParsing
> Expand-Archive -Path $zip -DestinationPath $ext -Force
> Copy-Item -Path (Join-Path $ext 'cat-ssq-pet-main') -Destination $suiteDir -Recurse -Force
> ```

### 第 2 步：运行一键双装脚本（同时安装两个桌宠 + 创建两个桌面快捷方式 + 同时启动）

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $suiteDir 'install_both.ps1')
```

### 第 3 步：验收检查清单（必须核对两项均就位）

1. 检查桌面是否已同时生成 **`双色球3D摇奖笼.lnk`** 和 **`Clack Clack.lnk`** 两个快捷方式；
2. 确认两个桌宠进程均已启动显示在桌面上。

---

## 二、macOS 系统兼容说明

若用户使用的是 macOS：
1. 从原作者 `@Chingyim` 官方 Releases（`https://github.com/Chingyim/Clack-Clack/releases/latest`）按芯片架构下载官方 `Clack-Clack-*-macOS-arm64.dmg`（Apple Silicon）或 `Clack-Clack-*-macOS-intel.dmg`（Intel），挂载并将 `Clack Clack.app` 拖入 `/Applications` 后打开，引导用户在「系统设置 → 隐私与安全性 → 输入监控」中开启权限；
2. 向用户说明 `双色球 3D 物理摇奖笼 (SsqLottoPet.exe)` 为 Windows 原生透明桌面程序（需在 Windows 10/11 运行）。

---

## 三、安装完成后的简短回复规范

向用户汇报时请明确告知两个项目均已安装并在桌面生成快捷方式，同时附带原作者致谢：
- **项目 1 — 双色球 3D 物理摇奖笼**：单击拖动 3D 钢丝球笼可手摇物理碰球出奖，双击自动连摇 `6红+1蓝`，拖动金属支架可移动位置；
- **项目 2 — Clack Clack 键鼠同步猫咪桌宠（原作者：GitHub `@Chingyim`）**：敲键盘/移鼠标猫咪实时同步跟动，右键猫咪可切换 11 只猫咪品种或开启 `Party Time` 音乐打碟模式。
