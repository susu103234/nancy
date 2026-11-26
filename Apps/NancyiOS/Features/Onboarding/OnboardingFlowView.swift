import NancyCore
import SwiftUI

struct OnboardingFlowView: View {
    @Environment(NancyAppStore.self) private var store

    private enum Stage: Int {
        case trailer = 0
        case setup = 1
        case sources = 2
    }

    private struct TrailerSlide: Identifiable {
        let id: Int
        let eyebrow: String
        let title: String
        let subtitle: String
        let metricHint: String
    }

    private let slides: [TrailerSlide] = [
        TrailerSlide(
            id: 0,
            eyebrow: "NANCY · PERSONAL RHYTHM",
            title: "日子很散，\n不该只靠硬撑。",
            subtitle: "接住你随口约好的事，把长期想推进的目标安稳放进今天。",
            metricHint: "不再面对空白的一天，也不用维护复杂的待办表。"
        ),
        TrailerSlide(
            id: 1,
            eyebrow: "AWARE OF YOUR REAL DAY",
            title: "懂你的状态，\n才会替你调节奏。",
            subtitle: "结合昨晚的睡眠、今天的天气与已有日程，状态满格时推一把，累了就轻拿轻放。",
            metricHint: "练完自动核销进度，不用打卡，没有红点焦虑。"
        ),
        TrailerSlide(
            id: 2,
            eyebrow: "QUIET BY DEFAULT",
            title: "只在需要时出现，\n永远站在你这边。",
            subtitle: "所有修改日程都会先征得你确认，随时可撤销。你永远握有最终控制权。",
            metricHint: "先放进几件你最近在乎的事，剩下的交给我。"
        ),
    ]

    private struct PresetSuggestion: Identifiable {
        let id = UUID()
        let title: String
        let kind: GoalKind
        let weeklyTarget: Int?
    }

    private let goalPresets: [PresetSuggestion] = [
        PresetSuggestion(title: "开发自己的产品", kind: .project, weeklyTarget: 4),
        PresetSuggestion(title: "健身房训练", kind: .fitness, weeklyTarget: 4),
        PresetSuggestion(title: "打网球", kind: .fitness, weeklyTarget: 2),
        PresetSuggestion(title: "户外跑步", kind: .fitness, weeklyTarget: 3),
        PresetSuggestion(title: "规律阅读 / 写作", kind: .habit, weeklyTarget: 4),
    ]

    @State private var stage: Stage = .trailer
    @State private var currentSlide = 0

    // Functional setup state
    @State private var userName = ""
    @State private var goals: [GoalItem] = []
    @State private var commitments: [CommitmentItem] = []
    @State private var customGoalText = ""
    @State private var customGoalKind: GoalKind = .project
    @State private var customCommitmentText = ""
    @State private var customCommitmentWhen = ""
    @State private var isFinishing = false

    var body: some View {
        VStack(spacing: 0) {
            switch stage {
            case .trailer:
                trailerStage
                    .transition(.opacity)
            case .setup:
                functionalSetupStage
                    .transition(.opacity.combined(with: .move(edge: .trailing)))
            case .sources:
                gentleSourcesStage
                    .transition(.opacity.combined(with: .move(edge: .trailing)))
            }
        }
        .animation(NancyMotion.surface, value: stage)
    }

    // MARK: - Stage 1: Cinematic Trailer

    private var trailerStage: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Button("跳过") {
                    withAnimation(NancyMotion.surface) {
                        stage = .setup
                    }
                }
                .font(NancyTypography.metadata)
                .foregroundStyle(NancyColor.textSecondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)

            Spacer(minLength: 24)

            PresenceOrb(state: .present, diameter: 46)
                .padding(.bottom, 28)

            TabView(selection: $currentSlide) {
                ForEach(slides) { slide in
                    VStack(spacing: 18) {
                        Text(slide.eyebrow)
                            .font(NancyTypography.micro)
                            .tracking(2.4)
                            .foregroundStyle(NancyColor.iceSoft)

                        Text(slide.title)
                            .font(.system(size: 30, weight: .medium, design: .rounded))
                            .multilineTextAlignment(.center)
                            .lineSpacing(6)
                            .foregroundStyle(NancyColor.textPrimary)

                        Text(slide.subtitle)
                            .font(NancyTypography.body)
                            .multilineTextAlignment(.center)
                            .lineSpacing(5)
                            .foregroundStyle(NancyColor.textSecondary)
                            .padding(.horizontal, 28)

                        Text(slide.metricHint)
                            .font(NancyTypography.metadata)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(NancyColor.ice.opacity(0.75))
                            .padding(.top, 6)
                            .padding(.horizontal, 32)
                    }
                    .tag(slide.id)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 290)

            HStack(spacing: 8) {
                ForEach(slides) { slide in
                    Capsule()
                        .fill(currentSlide == slide.id ? NancyColor.ice : NancyColor.hairline.opacity(2.4))
                        .frame(width: currentSlide == slide.id ? 22 : 6, height: 5)
                        .animation(NancyMotion.quick, value: currentSlide)
                }
            }
            .padding(.top, 10)

            Spacer()

            Button {
                if currentSlide < slides.count - 1 {
                    withAnimation(NancyMotion.surface) {
                        currentSlide += 1
                    }
                } else {
                    withAnimation(NancyMotion.surface) {
                        stage = .setup
                    }
                }
            } label: {
                HStack(spacing: 8) {
                    Text(currentSlide < slides.count - 1 ? "继续" : "放进我的第一批安排")
                        .font(NancyTypography.action)
                    Image(systemName: "arrow.right")
                        .font(.system(size: 13, weight: .semibold))
                }
                .foregroundStyle(NancyColor.textPrimary)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(NancyColor.surface.opacity(0.85), in: Capsule())
                .overlay(
                    Capsule().stroke(NancyColor.ice.opacity(0.32), lineWidth: 0.9)
                )
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 24)
            .padding(.bottom, 30)
        }
    }

    // MARK: - Stage 2: Functional Setup

    private var functionalSetupStage: some View {
        VStack(spacing: 14) {
            HStack(spacing: 10) {
                PresenceOrb(state: .listening)
                VStack(alignment: .leading, spacing: 2) {
                    Text("先放进几件你在乎的事")
                        .font(NancyTypography.sectionTitle)
                        .foregroundStyle(NancyColor.textPrimary)
                    Text("选几项灵感，或者随手写一句，以后随时都能改。")
                        .font(NancyTypography.micro)
                        .foregroundStyle(NancyColor.textSecondary)
                }
                Spacer()
            }
            .padding(.horizontal, 18)
            .padding(.top, 10)

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // 1. Name
                    GlassSurface(cornerRadius: 20) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("怎么称呼你")
                                .font(NancyTypography.metadata)
                                .foregroundStyle(NancyColor.iceSoft)
                            TextField(
                                "",
                                text: $userName,
                                prompt: Text("比如 Steven，留空也没关系")
                                    .foregroundStyle(NancyColor.textTertiary)
                            )
                            .font(NancyTypography.body)
                            .foregroundStyle(NancyColor.textPrimary)
                            .submitLabel(.done)
                        }
                        .padding(16)
                    }

                    // 2. Goals (Projects & Fitness)
                    GlassSurface(cornerRadius: 20) {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("长期想推进 & 运动节奏")
                                    .font(NancyTypography.metadata)
                                    .foregroundStyle(NancyColor.iceSoft)
                                Spacer()
                                if !goals.isEmpty {
                                    Text("已选 \(goals.count)")
                                        .font(NancyTypography.micro)
                                        .foregroundStyle(NancyColor.ice)
                                }
                            }

                            // Quick presets
                            FlowChipGrid(items: goalPresets) { preset in
                                let isAdded = goals.contains { $0.title == preset.title }
                                Button {
                                    togglePreset(preset)
                                } label: {
                                    HStack(spacing: 5) {
                                        Image(systemName: isAdded ? "checkmark" : "plus")
                                            .font(.system(size: 10, weight: .semibold))
                                        Text(preset.title)
                                            .font(NancyTypography.metadata)
                                    }
                                    .foregroundStyle(isAdded ? NancyColor.ice : NancyColor.textPrimary.opacity(0.82))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(
                                        (isAdded ? NancyColor.ice.opacity(0.14) : Color.white.opacity(0.05)),
                                        in: Capsule()
                                    )
                                    .overlay(
                                        Capsule().stroke(
                                            isAdded ? NancyColor.ice.opacity(0.4) : NancyColor.hairline,
                                            lineWidth: 0.7
                                        )
                                    )
                                }
                                .buttonStyle(.plain)
                            }

                            // Custom goal input
                            HStack(spacing: 8) {
                                Menu {
                                    ForEach(GoalKind.allCases) { kind in
                                        Button(kind.displayTitle) {
                                            customGoalKind = kind
                                        }
                                    }
                                } label: {
                                    Text(customGoalKind.displayTitle)
                                        .font(NancyTypography.micro)
                                        .foregroundStyle(NancyColor.ice)
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 7)
                                        .background(NancyColor.ice.opacity(0.1), in: Capsule())
                                }

                                TextField(
                                    "",
                                    text: $customGoalText,
                                    prompt: Text("自定义一项，如：每周学 3 次英语")
                                        .foregroundStyle(NancyColor.textTertiary)
                                )
                                .font(NancyTypography.body)
                                .foregroundStyle(NancyColor.textPrimary)
                                .onSubmit { addCustomGoal() }

                                if !customGoalText.trimmingCharacters(in: .whitespaces).isEmpty {
                                    Button {
                                        addCustomGoal()
                                    } label: {
                                        Image(systemName: "plus.circle.fill")
                                            .foregroundStyle(NancyColor.ice)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.top, 4)

                            if !goals.isEmpty {
                                Divider().overlay(NancyColor.hairline)
                                VStack(spacing: 8) {
                                    ForEach(goals) { goal in
                                        HStack {
                                            Image(systemName: goal.kind.systemImage)
                                                .font(.system(size: 12))
                                                .foregroundStyle(NancyColor.iceSoft)
                                            Text(goal.title)
                                                .font(NancyTypography.body)
                                                .foregroundStyle(NancyColor.textPrimary)
                                            if let target = goal.weeklyTargetCount {
                                                Text("· 每周 \(target) 次")
                                                    .font(NancyTypography.micro)
                                                    .foregroundStyle(NancyColor.textSecondary)
                                            }
                                            Spacer()
                                            Button {
                                                goals.removeAll { $0.id == goal.id }
                                            } label: {
                                                Image(systemName: "xmark")
                                                    .font(.system(size: 11, weight: .medium))
                                                    .foregroundStyle(NancyColor.textTertiary)
                                                    .frame(width: 28, height: 28)
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }
                            }
                        }
                        .padding(16)
                    }

                    // 3. Upcoming Commitments
                    GlassSurface(cornerRadius: 20) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("近期随口约好的事（可选）")
                                .font(NancyTypography.metadata)
                                .foregroundStyle(NancyColor.iceSoft)

                            HStack(spacing: 8) {
                                TextField(
                                    "",
                                    text: $customCommitmentText,
                                    prompt: Text("如：和老友吃饭")
                                        .foregroundStyle(NancyColor.textTertiary)
                                )
                                .font(NancyTypography.body)
                                .foregroundStyle(NancyColor.textPrimary)

                                TextField(
                                    "",
                                    text: $customCommitmentWhen,
                                    prompt: Text("周三晚")
                                        .foregroundStyle(NancyColor.textTertiary)
                                )
                                .font(NancyTypography.body)
                                .foregroundStyle(NancyColor.ice)
                                .frame(width: 74)
                                .onSubmit { addCommitment() }

                                Button {
                                    addCommitment()
                                } label: {
                                    Image(systemName: "plus.circle.fill")
                                        .foregroundStyle(
                                            customCommitmentText.trimmingCharacters(in: .whitespaces).isEmpty
                                                ? NancyColor.textTertiary
                                                : NancyColor.ice
                                        )
                                }
                                .buttonStyle(.plain)
                            }

                            if !commitments.isEmpty {
                                ForEach(commitments) { item in
                                    HStack {
                                        Text(item.title)
                                            .font(NancyTypography.body)
                                            .foregroundStyle(NancyColor.textPrimary)
                                        Spacer()
                                        Text(item.whenHint)
                                            .font(NancyTypography.micro)
                                            .foregroundStyle(NancyColor.iceSoft)
                                        Button {
                                            commitments.removeAll { $0.id == item.id }
                                        } label: {
                                            Image(systemName: "xmark")
                                                .font(.system(size: 11))
                                                .foregroundStyle(NancyColor.textTertiary)
                                                .frame(width: 24, height: 24)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                        .padding(16)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 18)
            }
            .scrollDismissesKeyboard(.interactively)

            Button {
                commitPendingInputs()
                withAnimation(NancyMotion.surface) {
                    stage = .sources
                }
            } label: {
                Text("下一步")
                    .font(NancyTypography.action)
                    .foregroundStyle(NancyColor.textPrimary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(NancyColor.surface.opacity(0.88), in: Capsule())
                    .overlay(Capsule().stroke(NancyColor.ice.opacity(0.34), lineWidth: 0.9))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
    }

    // MARK: - Stage 3: Gentle Optional Sources

    private var gentleSourcesStage: some View {
        VStack(spacing: 16) {
            Spacer(minLength: 16)

            PresenceOrb(state: .present, diameter: 32)

            VStack(spacing: 8) {
                Text("连接真实生活信号")
                    .font(NancyTypography.hero)
                    .foregroundStyle(NancyColor.textPrimary)

                Text("全部可选，不连也能正常使用。随时可以在右上角开关。")
                    .font(NancyTypography.metadata)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(NancyColor.textSecondary)
                    .padding(.horizontal, 28)
            }

            VStack(spacing: 12) {
                sourceCard(
                    icon: "calendar",
                    title: "系统日历",
                    detail: "读取固定日程避免撞车；任何写入都会先请你确认并支持撤销。",
                    state: store.calendarPermission
                ) {
                    Task { await store.connectCalendar() }
                }

                sourceCard(
                    icon: "heart.text.square",
                    title: "Apple 健康",
                    detail: "看昨晚睡眠帮你调节奏；手表或健身记录会自动核销本周运动。",
                    state: store.healthPermission
                ) {
                    Task { await store.connectHealth() }
                }

                sourceCard(
                    icon: "cloud.sun",
                    title: "当地天气",
                    detail: "阵雨或降温前提前知会一声，不再盲目出门。",
                    state: store.weatherPermission
                ) {
                    Task { await store.connectWeather() }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)

            Spacer()

            Button {
                finishOnboarding()
            } label: {
                HStack(spacing: 8) {
                    if isFinishing {
                        ProgressView()
                            .tint(NancyColor.ice)
                    }
                    Text(isFinishing ? "正在为你准备今天..." : "进入今天")
                        .font(NancyTypography.action)
                }
                .foregroundStyle(NancyColor.textPrimary)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(NancyColor.ice.opacity(0.14), in: Capsule())
                .overlay(Capsule().stroke(NancyColor.ice.opacity(0.42), lineWidth: 0.9))
            }
            .buttonStyle(.plain)
            .disabled(isFinishing)
            .padding(.horizontal, 20)
            .padding(.bottom, 26)
        }
    }

    private func sourceCard(
        icon: String,
        title: String,
        detail: String,
        state: PermissionState,
        action: @escaping () -> Void
    ) -> some View {
        GlassSurface(cornerRadius: 20) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(state == .authorized ? NancyColor.ice : NancyColor.textSecondary)
                    .frame(width: 34, height: 34)

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(NancyTypography.judgement)
                        .foregroundStyle(NancyColor.textPrimary)
                    Text(detail)
                        .font(NancyTypography.micro)
                        .foregroundStyle(NancyColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 8)

                if state == .authorized {
                    Text("已连接")
                        .font(NancyTypography.micro)
                        .foregroundStyle(NancyColor.positive)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(NancyColor.positive.opacity(0.12), in: Capsule())
                } else if state == .unavailable {
                    Text("暂不可用")
                        .font(NancyTypography.micro)
                        .foregroundStyle(NancyColor.textTertiary)
                } else {
                    Button("连接", action: action)
                        .font(NancyTypography.metadata)
                        .foregroundStyle(NancyColor.ice)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(NancyColor.ice.opacity(0.12), in: Capsule())
                        .buttonStyle(.plain)
                }
            }
            .padding(14)
        }
    }

    // MARK: - Helpers

    private func togglePreset(_ preset: PresetSuggestion) {
        if let idx = goals.firstIndex(where: { $0.title == preset.title }) {
            goals.remove(at: idx)
        } else {
            goals.append(
                GoalItem(
                    title: preset.title,
                    kind: preset.kind,
                    weeklyTargetCount: preset.weeklyTarget
                )
            )
        }
    }

    private func addCustomGoal() {
        let trimmed = customGoalText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        goals.append(
            GoalItem(
                title: trimmed,
                kind: customGoalKind,
                weeklyTargetCount: customGoalKind == .fitness ? 3 : nil
            )
        )
        customGoalText = ""
    }

    private func addCommitment() {
        let trimmed = customCommitmentText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let when = customCommitmentWhen.trimmingCharacters(in: .whitespacesAndNewlines)
        commitments.append(
            CommitmentItem(title: trimmed, whenHint: when.isEmpty ? "近期" : when)
        )
        customCommitmentText = ""
        customCommitmentWhen = ""
    }

    private func commitPendingInputs() {
        addCustomGoal()
        addCommitment()
    }

    private func finishOnboarding() {
        guard !isFinishing else { return }
        isFinishing = true
        Task {
            await store.completeOnboarding(
                name: userName,
                goals: goals,
                commitments: commitments
            )
            isFinishing = false
        }
    }
}

private struct FlowChipGrid<Item: Identifiable, Content: View>: View {
    let items: [Item]
    @ViewBuilder let content: (Item) -> Content

    var body: some View {
        FlowLayout(spacing: 8) {
            ForEach(items) { item in
                content(item)
            }
        }
    }
}

private struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? 320
        var x: CGFloat = 0
        var y: CGFloat = 0
        var lineHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, x > 0 {
                x = 0
                y += lineHeight + spacing
                lineHeight = 0
            }
            lineHeight = max(lineHeight, size.height)
            x += size.width + spacing
        }
        return CGSize(width: maxWidth, height: y + lineHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var lineHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX, x > bounds.minX {
                x = bounds.minX
                y += lineHeight + spacing
                lineHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            lineHeight = max(lineHeight, size.height)
            x += size.width + spacing
        }
    }
}
