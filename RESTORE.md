# 从备份重建 ipa

前提：一个空的 GitHub 仓库（**public**，否则免费账号没有 macOS 构建机）+ 一个有 `repo`/`workflow` 权限的 token。

```bash
unzip No9Debug-backup-*.zip
cd NinebotDebug-iOS
./restore.sh <github_token> my-repo my-name
```

脚本会：初始化 git → 建/推仓库 → 等 Actions（预检 + xcodegen + 编译）
→ 把 `NinebotDebug-unsigned.ipa` 下载到 `/var/minis/shared/`。

## 有 Mac 的话

```bash
brew install xcodegen
xcodegen generate
open NinebotDebug.xcodeproj    # 选自己的 Team，Run 或 Archive
```

## 两个必须知道的点

1. 这台 iPhone 上的 iSH **不能**编译 iOS，必须有 macOS（本机或 GitHub Actions）
2. 备份里的 `.git` 是空的/不存在，恢复后提交历史从零开始，代码与固件不受影响
