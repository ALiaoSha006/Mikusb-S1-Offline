# MikuSB S1 尘白禁区 完全离线单机 部署前置脚本

> English: Helper scripts to make the MikuSB S1 single-player package run **fully offline** (no internet, not even on first launch). See the Chinese sections below; commands and file names are universal.

针对 B 站视频 [BV11Qyrz9EE4《尘白禁区PC单机修复记录【完】》](https://www.bilibili.com/video/BV11Qyrz9EE4/) 提供的 **MikuSB S1 整合包 + 对应游戏本体**。让整套环境在**完全无网络**的虚拟机里也能正常进游戏，不再卡「服务端未开放」。

---

## 一、原理

### 问题根源

整合包自带的补丁 DLL（MikuSB-Patch.dll）通过 IAT hook 把 SDK 域名 xgsdk.xoyo.games 重定向到本机 127.0.0.1，但**漏掉了一个域名**：

```
https://xgdata.xoyo.games:893/bisdk/batchpush
```

这是 SDK 的**埋点上报**请求（统计数据用，不参与游戏逻辑）。两种环境的表现：

| 环境 | 表现 | 原因 |
|------|------|------|
| 有网络 | 正常进游戏 | 该域名能解析，请求快速返回（成功或被拒都无所谓） |
| 无网络 | 一直转圈 → 「服务端未开放」 | DNS 解析失败（`libcurl error 6: Could not resolve host`），SDK 阻塞等待，**连带把登录流程卡死** |

关键点：服务端其实已经把登录、账号、服务器列表全部在本地生成好了，**不存在需要联网获取的数据**。唯一的拦路虎就是这个漏网的埋点请求在断网时解析失败。

### 解决思路

服务端自带一个 SOCKS5 代理（`Proxy.dll`，监听 `18888` 端口），配置里有个开关 `Loader.SetAllProxy`：

- 默认 `false`：SDK 只走补丁 hook 过的域名，漏网的 `xgdata` 直连公网 → 断网就卡死
- 设为 `true`：服务端给游戏进程注入环境变量 `ALL_PROXY=socks5h://127.0.0.1:18888`，**SDK 所有 HTTP/HTTPS 请求（含漏网域名）全部走本地代理** → 彻底不碰外网，断网也能进

---

## 二、运行环境

**已在以下环境完整验证（全程断网）：**

| 项目 | 配置 |
|------|------|
| 虚拟化软件 | VMware Workstation 17 |
| 客户机系统 | Windows 10 x64（独立虚拟机） |
| 网络状态 | 虚拟机网络适配器断开，物理机无网络，**全程零网络** |
| 整合包 | MikuSB S1 v1.2（来源：B 站 BV11Qyrz9EE4） |
| 部署结构 | `Game\`、`Engine\`、`S1\` 三者同级目录 |

**重要前提：** 游戏客户端与服务端都在**同一台虚拟机**内，不需要宿主机做端口转发或改 hosts。整合包自带的回环地址（`43.153.191.68`、`10.128.16.213`）按说明书添加即可。

---

## 三、使用方法

### 前置准备：先按视频部署好整合包与游戏本体

本仓库只提供**让整合包全离线运行的辅助脚本**，**不包含 MikuSB S1 整合包和游戏本体**。请先完成以下准备：

1. **获取文件**：按 B 站视频 [BV11Qyrz9EE4《尘白禁区PC单机修复记录【完】》](https://www.bilibili.com/video/BV11Qyrz9EE4/) 的说明（简介 / 置顶评论）获取 **MikuSB S1 整合包** 与**对应版本的游戏本体**。具体下载渠道与版本搭配以视频作者给出的为准，本仓库不提供也不代为分发。
2. **按视频教程和说明文档完成基础部署**，重点核对这几项（细节以视频和整合包说明书为准）：
   - 目录结构：`Game\`、`Engine\`、`S1\` 三者同级放置
   - 修改 `S1\Config\Config.json` 中的 `Loader.GamePath`，指向真实的 `Game\Binaries\Win64\Game.exe`。**默认值是占位符 `C:\Path\To\...`，不改会报 `Game executable not found`，游戏根本启动不了**
   - 按整合包说明书把回环地址 `43.153.191.68/32`、`10.128.16.213/24` 添加到 `Loopback Pseudo-Interface 1`
   - 确认 `S1\Patch\MikuSB-Patch.dll` 存在（补丁 DLL 缺失同样会卡登录）
3. **先确认能正常进到登录界面**，再回到本仓库做离线配置。本仓库解决的是"断网 服务端未开放 进不去"这一步，不替代整合包的基础部署。

完成以上三步后，再按下面的脚本顺序操作。

### 运行顺序速查

两个 bat 性质不同：`enable_offline_mode.bat` 是**配置脚本**（只跑一次），`fresh_vm_offline_test.bat` 是**验证脚本**（可选，跑的时候需要你在中途开服进游戏）。

**首次部署 —— 完整顺序：**

```
① enable_offline_mode.bat   ← 管理员运行，输入 S1 路径（只跑这一次）
② 整合包「一键启动.cmd」    ← 启动服务端，输入 game 进游戏
```

**想顺便验证离线效果 —— 可选插入一步：**

```
① enable_offline_mode.bat   ← 管理员运行，输入 S1 路径（只跑一次）
② fresh_vm_offline_test.bat ← 管理员运行，输入 S1 路径
   （脚本会提示你：此时去运行「一键启动.cmd」并输入 game 进游戏，
     进游戏后回到脚本窗口按任意键，它开始抓连接和日志）
③ 整合包「一键启动.cmd」    ← 在脚本提示时运行
```

**日常启动 —— 不用跑任何 bat：**

```
① 整合包「一键启动.cmd」 → 输入 game
```

### 还原配置

如果需要恢复联网或复原原始配置：

```bat
enable_offline_mode.bat remove
```

它会从 `Config.json.offline.bak` 还原原始配置。

---

## 四、来源与免责声明


本仓库的脚本是为以下开源项目准备的离线部署配套：

- **[MikuLeaks/MikuSB](https://github.com/MikuLeaks/MikuSB)** —— 开源 C#/.NET 服务端模拟器，用于本地协议与网络实验研究（`SdkServer`、`GameServer` 与可选的本地 HTTP/HTTPS 代理）。
- **[xianfishart/MikuSB-S1](https://github.com/xianfishart/MikuSB-S1)** —— 个人维护的 MikuSB 服务端修改版（本地 S1 环境）。上游项目：[dubstream3/MikuSB](https://github.com/dubstream3/MikuSB)。

- 整合包与游戏本体来源：B 站视频 [BV11Qyrz9EE4《尘白禁区PC单机修复记录【完】》](https://www.bilibili.com/video/BV11Qyrz9EE4/)
- 验证环境：VMware Workstation 17 / Windows 10 x64，全程断网通过

本仓库仅包含辅助脚本，**不提供游戏本体或整合包文件**。仅供个人学习与技术研究，请支持正版。使用者需自行遵守相关软件与服务条款。
