# Nancy · Cloud Sea Edition

Nancy 是一位住在你时间轴里的温柔生活节奏管家——以高空云海昼夜气象生态、通透烟熏玻璃材质与统一冰蓝视觉语言，接住你的碎片约定，把长期在乎的事安稳放进今天。

## 工程结构

- `Packages/NancyCore`：iOS 与 macOS 端共享的无 UI 核心包（领域模型、相处分寸/打扰频率、04:00 生理日边界、Proposal 安全校验、幂等执行账本、离线温柔兜底策略、硅基流动 OpenAI 兼容客户端）。
- `Apps/NancyiOS`：原生 iOS 18+ SwiftUI 应用：
  - `DesignSystem/`：
    - `CloudSeaWeatherBackdrop`：8 种云海时辰与气象场景（早霞丁达尔、午后晴空、晚霞余晖、月夜云海、多云、轻雾、白昼雨窗「玻璃雨滴折射」、静夜微雪），搭配全屏柔焦氛围延展与陀螺仪微视差。
    - `PresenceOrb` & `NancyBrandWordmark`：对齐 macOS 端 Nancy 的均匀轻薄冰蓝圆环（`#A3E0F5`）与 `SF Pro Rounded` 周期轻流光字标。
    - `NancyBottomMorphCapsule`：底部居中悬浮极简光环，点击后居中左右对称展开轻对话输入框，输入输出后沿同一块透明玻璃表面平滑向上推移延展为轻回复与完整对话抽屉。
    - `GlassSurface` & `FocalGlassSurface`：基于 `.ultraThinMaterial` 的通透烟熏水晶玻璃与流光冰蓝焦点卡。
  - `Features/Today/`：大面积双色开场判断（宋体问候 + 冰蓝核心判断 + 柔白正文）+ 独立错落透明玻璃 Bento 排版（「此刻最顺手」宽卡、「身体与节奏 / 傍晚留意」非对称双拼卡、「今日安排」时间轴卡、「长期在乎的事」`1 宽 + 2 并排`卡片组）。
  - `Features/Plan/`：本周安排（长期目标、Apple 健康自动核销、口头约定、今日系统日历）。
  - `Features/Me/`：我的 Nancy（相处分寸、打扰频率、透明可忘记忆账本、数据源授权、日历回执撤销、Keychain 硅基流动大脑配置）。
  - `App/NancyDemoDataset.swift`：内置无损可切换的模拟体验案例数据（随时可在右上角天气菜单一键载入或还原真实数据）。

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

- 硅基流动 API Key 保存在系统 Keychain（在「我的」中填入并可一键测试连接），**严禁写入 Git 仓库**。
- Debug 调试支持通过环境变量 `NANCY_SILICONFLOW_KEY` 运行时注入。
