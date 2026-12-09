# 恢复与出包：三条硬性前提（详细版）

这份文件说明「用备份重新生成 ipa」时必须满足的三个条件，以及踩过的坑和报错原文。

---

## 一、GitHub 仓库必须是 public

### 现象
私有仓库 + 免费账号跑 Actions，任务在 0 秒内被取消，运行页注解：

```
The configuration 'macos-14-arm64-us-xl' is not supported
The configuration 'macos-14-arm64-us-default' is not supported
```

工作流日志里没有任何编译步骤，`Set up job` 都没开始。

### 原因
GitHub 免费账号的 **macOS 构建机只对 public 仓库开放**；私有仓库要付费计划（Pro/Team）才有对应的 runner 配置。
另外 `macos-14` 现在会解析成 arm64 的付费配置，所以工作流里固定用 `runs-on: macos-15-intel`（Intel x64，免费可用）。

### 做法
仓库 → Settings → General → 拉到底 → Danger Zone → **Change visibility → Make public**。

### 影响
- 源码、固件、CI 配置对所有人可见。固件本来就来自公开的上游项目，不含个人信息。
- 不想公开就只能：升级 Pro，或在自己的 Mac 上构建。

---

## 二、Token 的权限要够，且用对类型

### 两种 token

| 类型 | 需要的权限 | 说明 |
|---|---|---|
| Classic（`ghp_…`，40 位） | 勾 **repo** + **workflow** | 最省事，能自动建仓库 |
| Fine-grained（`github_pat_…`，约 93 位） | Contents **Read and write**、Workflows **Read and write**、Actions **Read** | 只授权单个仓库，风险更小 |

- **workflow** 权限不能少：只要推送内容涉及 `.github/workflows/`，缺它就会被拒。
- 想让我自动建仓库，fine-grained 还需要 **Administration: Read and write**；否则先在网页建空仓库。

### 常见报错

| 报错 | 原因 |
|---|---|
| `401 Bad credentials` | token 复制不全 / 已被撤销 / 已过期 |
| `403 refusing to allow a Personal Access Token to create or update workflow` | 缺 `workflow` 权限 |
| `remote: Permission to … denied` | 账号或仓库选错，或 token 没有该仓库权限 |
| `Repository creation failed … name already exists` | 仓库已存在，脚本会继续用现有仓库 |

### 用完就撤
GitHub → Settings → Developer settings → Tokens → 删除。不要把 token 贴在聊天记录、截图或公开仓库里。

---

## 三、手机（iSH）上编译不了 iOS App

### 为什么
iSH 是跑在 iPhone 上的 **Alpine Linux（musl / aarch64）**：

```
$ which xcodebuild   → 缺失
$ which xcrun        → 缺失
$ which codesign     → 缺失
$ uname -m           → aarch64 Linux
```

iOS App 必须用 Apple 的 SDK 编译，链接 UIKit / SwiftUI / CoreBluetooth 这些**只存在于 macOS SDK 里**的框架。
Linux 上没有可用的 iOS SDK，交叉编译也拿不到这些框架；ipa 里的可执行文件必须是 Mach-O，还要签名。

### 两条可行路径

**A. GitHub Actions（推荐，不需要 Mac）**

`restore.sh` 会自动完成：建库 → 推送 → 等 `macos-15-intel` 构建（约 3–5 分钟）→ 下载 ipa。
构建过程：预检（22 个固件哈希逐字节比对）→ xcodegen → xcodebuild → 打包 → 发布。

**B. 自己的 Mac**

```bash
brew install xcodegen
xcodegen generate
open NinebotDebug.xcodeproj    # 选自己的 Team，Run 或 Archive
```

### 不要尝试的方案
- Linux 上装 Swift 工具链再“编译 iOS”：没有 iOS SDK，链接不了 UIKit/CoreBluetooth
- 用 Android 工具链或 Java 直接打包：平台完全不同，ipa 不是 zip 改后缀

---

## 四、顺带说明：ipa 到手后还要签名

未签名的 ipa 不能直接装进未越狱的 iPhone，必须用你的 Apple ID 重签：

| 工具 | 需要 |
|---|---|
| Sideloadly | 一台电脑 + Apple ID |
| AltStore / SideStore | 先装 AltServer，之后可在手机上续签 |
| ESign / 轻松签 | 一个签名证书 |

免费 Apple ID 的限制：**7 天过期**、最多 3 个自签 App、无法使用需要付费账号的权限。
本项目只用蓝牙权限，不需要付费 entitlement。

---

## 五、恢复后怎么确认没问题

1. 打开 App → 「关于」→ **协议自检**，三行都应该是 PASS：
   - TEA 重加密：385020 → 385024 字节，明文OK，与原包一致
   - Encryption2 初帧：13 字节，往返 一致
   - Encryption2 会话帧：MAC 有效，明文 一致
2. 「固件方案」里能看到对应车型的列表，每项显示 OK（共 22 个内置固件）。
3. 连接车辆 → 读身份 → 能看到 14/15 位 SN。

任一项不对，先不要刷固件，把日志发出来排查。
