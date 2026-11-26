# Nancy v0.1

Nancy 是一位住在你时间轴里的温柔生活节奏搭子。

## 工程结构

- `Packages/NancyCore`：iOS 与未来 macOS 端共享的无 UI 核心包（领域模型、生理日 04:00 边界、Proposal 安全校验、幂等执行账本、离线温柔兜底策略、硅基流动 OpenAI 兼容客户端）。
- `Apps/NancyiOS`：原生 iOS 18+ SwiftUI 应用，移植 Nancy 视觉设计系统（冰蓝光圈、深色毛玻璃、情绪环境光、无气泡话语领地），接入真实 EventKit、HealthKit、实时天气与硅基流动大模型。

## 本地运行与构建

```bash
# 1. 运行跨端核心测试
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  swift test --package-path Packages/NancyCore

# 2. 生成 Xcode 工程（如修改了 project.yml）
cd Apps/NancyiOS && xcodegen generate

# 3. 在 iOS 模拟器构建
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  xcodebuild -project Apps/NancyiOS/NancyiOS.xcodeproj \
  -scheme NancyiOS \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  build
```

## 安全说明

- 硅基流动 API Key 保存在系统 Keychain（在 App 右上角「记忆与设置」中填入并可一键测试连接），**严禁写入 Git 仓库**。
- Debug 调试也支持通过环境变量 `NANCY_SILICONFLOW_KEY` 临时注入。
