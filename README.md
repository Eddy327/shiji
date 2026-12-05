# 拾记（Shiji）

只给自己用的 iPhone 记事本 + 期限提醒 App。需求见 `../PRD.md`，开发计划见 `../DEVPLAN.md`。

## 结构

```
shiji/
├── project.yml              # XcodeGen 工程定义（唯一工程配置来源）
├── Core/                    # 纯逻辑 Swift Package，可在 macOS/Linux 上 swift test
│   ├── Package.swift
│   ├── Sources/ShijiCore/
│   └── Tests/ShijiCoreTests/
├── Sources/                 # iOS App 源码
│   ├── App/
│   └── Features/
├── Support/Info.plist       # 由 XcodeGen 依据 project.yml 生成
└── .github/workflows/build.yml
```

## 为什么用 XcodeGen

开发机是 Windows，没有 Xcode，无法手写或维护 `.xcodeproj`。
工程由 `project.yml` 在 CI 上即时生成，源码用目录通配，**新增 Swift 文件不需要改工程配置**。

## 本地能做的验证

- 本机没有 Swift 工具链，无法本地编译。以下命令在 macOS 或 CI 上执行：
  - `swift test --package-path Core` — 核心逻辑测试
  - `xcodegen generate` — 生成 Xcode 工程
  - `xcodebuild -project Shiji.xcodeproj -scheme Shiji -sdk iphoneos CODE_SIGNING_ALLOWED=NO build`

## CI

推送到 `main` 或提 PR 会触发：

1. `core-tests`：`swift test --package-path Core`
2. `build-ipa`：安装 XcodeGen → 生成工程 → 编译 Release 真机包 → 打包 `Shiji.ipa` → 上传 artifact

产物在 Actions 页面的 Artifacts 里下载，然后用 Sideloadly 签名安装到 iPhone。

## 里程碑状态

- [x] M0 打通链路（骨架 + CI + 空壳 App）
- [x] M1 地基（数据模型 + 设计系统）
- [x] M2 记录模块
- [x] M3 期限提醒
- [x] M4 归纳整理
- [x] M5 首页
- [x] M6 数据与设置
- [x] M7 打磨与验收（真机验收清单见 `ACCEPTANCE.md`）

## CI 报告

每次构建都会把测试与编译日志推到 `ci-report` 分支（失败也推），可用：

```bash
git fetch origin ci-report
git show FETCH_HEAD:status.txt
git show FETCH_HEAD:core-tests.log
git show FETCH_HEAD:build.log
```

