# Nancy v0.2 · Nocturnal Ocean Moonlight Edition

Nancy 是一位住在你时间轴里的温柔生活节奏管家——用夜色深海与冰蓝光圈的克制视觉语言，接住你的碎片约定，把长期目标安稳放进今天。

## 工程结构

- `Packages/NancyCore`：iOS 与未来 macOS 端共享的无 UI 核心包（领域模型、相处分寸/打扰频率、04:00 生理日边界、Proposal 安全校验、幂等执行账本、离线温柔兜底策略、硅基流动 OpenAI 兼容客户端）。
- `Apps/NancyiOS`：原生 iOS 18+ SwiftUI 应用：
  - `DesignSystem/`：夜海微澜实景背景 (`MoonlightOceanBackdrop`)、拉丝金属字标 (`MetallicNancyWordmark`)、呼吸冰蓝光环 (`PresenceOrb`)、流光冰蓝主卡 (`FocalGlassSurface`)、双丝线静谧工作态 (`WorkingSilkWavesView`)。
  - `Features/Onboarding/`：电影宣传片式开场 + 功能性需求添加 + 温柔可选感官连接。
  - `Features/Today/`：无大盒套盒的 5 层今日首页（宋体问候与日程主判断 → 3 项裸排体征 → 可展开安静回执 → 带空档可视化槽与双丝线工作态的主建议卡 → 竖向发光「今日潮汐」→ 横向丝绸波浪「生活脉搏」）。
  - `Features/Steward/`：中央凸起光环唤起的无气泡半屏管家抽屉（`StewardDrawerView`），实时联动首页卡片与约定/记忆捕获。
  - `Features/Plan/`：本周节奏（长期目标 + Apple 健康自动核销 + 口头约定 + 今日系统日历）。
  - `Features/Me/`：我的 Nancy（相处分寸、打扰频率、透明可忘记忆账本、数据源授权、日历回执撤销、Keychain 硅基流动大脑配置）。

## 本地构建与测试

```bash
# 1. 跨端核心测试
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  swift test --package-path Packages/NancyCore

# 2. 重新生成 Xcode 工程（修改 project.yml 或增删文件后）
cd Apps/NancyiOS && xcodegen generate

# 3. 模拟器构建与测试
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  xcodebuild -project Apps/NancyiOS/NancyiOS.xcodeproj \
  -scheme NancyiOS \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  test
```

## 安全规范

- 硅基流动 API Key 保存在系统 Keychain（在底部「我的」中填入并可一键测试连接），**严禁写入 Git 仓库**。
- Debug 调试也支持通过环境变量 `NANCY_SILICONFLOW_KEY` 运行时注入。
