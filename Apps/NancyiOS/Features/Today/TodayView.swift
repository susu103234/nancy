import NancyCore
import SwiftUI

struct TodayView: View {
    @Environment(NancyAppStore.self) private var store
    @State private var isQuietExpanded = false
    @State private var expandedTideItemID: String?
    @State private var eveningNote = ""
    @State private var showEveningInput = false

    private struct TideRow: Identifiable {
        let id: String
        let timeLabel: String
        let title: String
        let subtitle: String
        let sourceDetail: String
        let badge: String?
        let accent: Color
        let isPulseActive: Bool
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                if let banner = store.statusBanner {
                    statusBanner(banner)
                }

                editorialGreetingSection
                bareMetricsHorizonStrip
                quietStewardLine

                if let brief = store.dailyBrief, let proposal = brief.proposedAction {
                    focalProposalSection(proposal)
                } else if store.shouldShowEveningWrap {
                    eveningWrapCard
                }

                if store.shouldShowEveningWrap, store.dailyBrief?.proposedAction != nil {
                    eveningWrapCard
                }

                livingTideScheduleSection
                lifePulseSection
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 118)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
    }

    // MARK: - 1. Editorial Greeting & Schedule-First Judgment

    @ViewBuilder
    private var editorialGreetingSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text(store.todayDisplayDate)
                    .font(NancyTypography.metadata)
                    .tracking(1.2)
                    .foregroundStyle(NancyColor.iceSoft.opacity(0.90))

                Rectangle()
                    .fill(NancyColor.ice.opacity(0.35))
                    .frame(width: 14, height: 0.8)

                Text(store.tideMoodLabel)
                    .font(NancyTypography.metadata)
                    .foregroundStyle(NancyColor.ice)
            }

            if let brief = store.dailyBrief {
                let animate = store.shouldAnimateBrief(brief)

                NancyTextReveal(
                    text: brief.greeting,
                    font: NancyTypography.editorialGreeting,
                    color: NancyColor.textPrimary,
                    characterInterval: .milliseconds(20),
                    animates: animate
                )
                .shadow(color: NancyColor.canvas.opacity(0.75), radius: 14, y: 2)

                Text(brief.headline)
                    .font(NancyTypography.judgement)
                    .foregroundStyle(NancyColor.ice)
                    .shadow(color: NancyColor.canvas.opacity(0.70), radius: 10, y: 1)

                Text(brief.body)
                    .font(NancyTypography.body)
                    .lineSpacing(6)
                    .foregroundStyle(NancyColor.textBody)
                    .fixedSize(horizontal: false, vertical: true)
                    .shadow(color: NancyColor.canvas.opacity(0.65), radius: 12, y: 1)
                    .padding(.top, 2)
                    .onAppear {
                        if animate {
                            store.markBriefAnimated(brief)
                        }
                    }
            } else if store.isRefreshingBrief {
                HStack(spacing: 10) {
                    ProgressView()
                        .tint(NancyColor.ice)
                    Text("Nancy 正在梳理今天的节奏...")
                        .font(NancyTypography.body)
                        .foregroundStyle(NancyColor.textSecondary)
                }
                .padding(.vertical, 18)
            } else {
                Text("早呀\(store.profile.name.isEmpty ? "" : "，\(store.profile.name)")。")
                    .font(NancyTypography.editorialGreeting)
                    .foregroundStyle(NancyColor.textPrimary)

                Button {
                    Task { await store.generateDailyBrief(force: true) }
                } label: {
                    Text("生成今日节奏判断 ↗")
                        .font(NancyTypography.action)
                        .foregroundStyle(NancyColor.ice)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.top, 14)
    }

    // MARK: - 2. Bare 3-Metric Horizon Strip (Robin-inspired, fading vertical hairlines)

    private var bareMetricsHorizonStrip: some View {
        HStack(alignment: .top, spacing: 0) {
            metricColumn(
                label: "昨晚睡眠",
                value: store.sleepMetricValue,
                sub: store.sleepMetricSub,
                valueColor: NancyColor.textPrimary,
                subColor: (store.healthSnapshot?.sleepDurationMinutes ?? 999) < 390
                    ? NancyColor.warning.opacity(0.88)
                    : NancyColor.textSecondary
            )

            fadingVerticalDivider

            metricColumn(
                label: "今日固定",
                value: store.eventsMetricValue,
                sub: store.eventsMetricSub,
                valueColor: NancyColor.textPrimary,
                subColor: NancyColor.textSecondary
            )
            .padding(.leading, 12)

            fadingVerticalDivider

            metricColumn(
                label: "本周运动",
                value: store.workoutMetricValue,
                sub: store.workoutMetricSub,
                valueColor: NancyColor.ice,
                subColor: NancyColor.positive.opacity(0.88)
            )
            .padding(.leading, 12)
        }
        .padding(.vertical, 13)
        .overlay(alignment: .top) {
            Rectangle().fill(NancyColor.hairline).frame(height: 0.75)
        }
        .overlay(alignment: .bottom) {
            Rectangle().fill(NancyColor.hairline).frame(height: 0.75)
        }
    }

    private func metricColumn(
        label: String,
        value: String,
        sub: String,
        valueColor: Color,
        subColor: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(NancyTypography.micro)
                .foregroundStyle(NancyColor.textSecondary)
            Text(value)
                .font(NancyTypography.editorialMetric)
                .foregroundStyle(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(sub)
                .font(.system(size: 10, weight: .regular))
                .foregroundStyle(subColor)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var fadingVerticalDivider: some View {
        Rectangle()
            .fill(
                LinearGradient(
                    colors: [.clear, NancyColor.ice.opacity(0.22), .clear],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .frame(width: 0.8, height: 42)
            .padding(.top, 4)
    }

    // MARK: - 3. Expandable Quiet Steward Receipt

    private var quietStewardLine: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                withAnimation(NancyMotion.quick) {
                    isQuietExpanded.toggle()
                }
            } label: {
                HStack(spacing: 8) {
                    Circle()
                        .fill(NancyColor.ice)
                        .frame(width: 5.5, height: 5.5)
                        .shadow(color: NancyColor.ice.opacity(0.8), radius: 5)

                    Text(store.quietSummaryLine)
                        .font(NancyTypography.metadata)
                        .foregroundStyle(NancyColor.textSecondary)
                        .lineLimit(1)

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(NancyColor.iceSoft.opacity(0.75))
                        .rotationEffect(.degrees(isQuietExpanded ? 90 : 0))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if isQuietExpanded {
                GlassSurface(cornerRadius: 18) {
                    VStack(alignment: .leading, spacing: 7) {
                        quietNoteRow(
                            lead: "克制原则",
                            body: "没有冲突或低精力信号时，Nancy 不额外推送提醒打断你。"
                        )
                        quietNoteRow(
                            lead: "当前感官",
                            body: sensorSummaryText
                        )
                    }
                    .padding(14)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    private func quietNoteRow(lead: String, body: String) -> some View {
        HStack(alignment: .top, spacing: 6) {
            Text("· \(lead)：")
                .font(NancyTypography.micro)
                .foregroundStyle(NancyColor.ice)
            Text(body)
                .font(NancyTypography.micro)
                .foregroundStyle(NancyColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var sensorSummaryText: String {
        var parts: [String] = []
        parts.append(store.calendarPermission == .authorized ? "日历已连（\(store.timedEventsToday.count) 项）" : "日历未连")
        parts.append(store.healthPermission == .authorized ? "Apple 健康已连" : "健康未连")
        if let weather = store.weatherSnapshot {
            parts.append("天气 \(weather.compactChip)")
        }
        return parts.joined(separator: " · ")
    }

    // MARK: - 4. Jewelry-Grade Focal Proposal / Working Silk-Waves Card

    private func focalProposalSection(_ proposal: ProposedCalendarAction) -> some View {
        let receipt = store.receipt(for: proposal.id)
        let isExecuted = receipt?.status == .executed
        let isWorking = store.activeWorkingProposalID == proposal.id
        let isDeferred = store.isProposalDeferred(proposal.id)
        let isExecuting = store.executingProposalID == proposal.id

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("此刻最值得留心的")
                    .font(NancyTypography.editorialSection)
                    .foregroundStyle(NancyColor.textPrimary)
                Spacer()
                Text(isWorking ? "WORKING" : isExecuted ? "SCHEDULED" : "PROPOSAL · 1")
                    .font(NancyTypography.micro)
                    .tracking(1.1)
                    .foregroundStyle(NancyColor.iceSoft.opacity(0.78))
            }

            FocalGlassSurface(cornerRadius: 24) {
                VStack(alignment: .leading, spacing: 0) {
                    if isWorking {
                        // Nancy's iconic dual asymmetric ice-blue silk waves working state
                        HStack {
                            Text("WORKING · 静谧推进中")
                                .font(NancyTypography.micro)
                                .tracking(1.4)
                                .foregroundStyle(NancyColor.ice)
                            Spacer()
                            Text("不显示倒计时")
                                .font(NancyTypography.micro)
                                .foregroundStyle(NancyColor.textSecondary)
                        }
                        .padding(.bottom, 8)

                        WorkingSilkWavesView()
                            .frame(height: 48)
                            .padding(.vertical, 4)

                        Divider().overlay(NancyColor.hairline).padding(.vertical, 10)

                        HStack {
                            Text("正在安静推进 · \(proposal.eventTitle)")
                                .font(NancyTypography.metadata)
                                .foregroundStyle(NancyColor.textPrimary.opacity(0.88))
                                .lineLimit(1)
                            Spacer()
                            Button("休息一下") {
                                withAnimation(NancyMotion.surface) {
                                    store.stopWorking()
                                }
                            }
                            .font(NancyTypography.micro)
                            .foregroundStyle(NancyColor.ice)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(NancyColor.ice.opacity(0.14), in: Capsule())
                            .buttonStyle(.plain)
                        }
                    } else if let receipt, isExecuted {
                        HStack {
                            Label("已写入系统日历 · 可撤销", systemImage: "checkmark")
                                .font(NancyTypography.micro)
                                .foregroundStyle(NancyColor.positive)
                            Spacer()
                            Text(formatTimeRange(proposal.startDate, proposal.endDate))
                                .font(NancyTypography.micro)
                                .foregroundStyle(NancyColor.ice)
                        }
                        .padding(.bottom, 8)

                        Text(proposal.eventTitle)
                            .font(NancyTypography.editorialCardTitle)
                            .foregroundStyle(NancyColor.textPrimary)
                            .padding(.bottom, 4)

                        Text("这段时间已经稳妥护住，提前 15 分钟我会轻声提醒你。现在想直接开始也行。")
                            .font(NancyTypography.metadata)
                            .lineSpacing(4)
                            .foregroundStyle(NancyColor.textSecondary)
                            .padding(.bottom, 14)

                        Divider().overlay(NancyColor.hairline).padding(.bottom, 12)

                        HStack {
                            Button {
                                withAnimation(NancyMotion.surface) {
                                    store.startWorking(on: proposal.id)
                                }
                            } label: {
                                Text("开始这段推进 ✦")
                                    .font(NancyTypography.action)
                                    .foregroundStyle(NancyColor.textPrimary)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(NancyColor.ice.opacity(0.16), in: Capsule())
                                    .overlay(Capsule().stroke(NancyColor.ice.opacity(0.38), lineWidth: 0.8))
                            }
                            .buttonStyle(.plain)

                            Spacer()

                            Button("撤销写入") {
                                Task { await store.undoReceipt(receipt) }
                            }
                            .font(NancyTypography.metadata)
                            .foregroundStyle(NancyColor.textSecondary)
                            .buttonStyle(.plain)
                        }
                    } else if isDeferred {
                        Text("已轻轻挪开 · 无负罪感")
                            .font(NancyTypography.micro)
                            .foregroundStyle(NancyColor.iceSoft)
                            .padding(.bottom, 6)

                        Text("没关系，今天先不加这段。")
                            .font(NancyTypography.editorialCardTitle)
                            .foregroundStyle(NancyColor.textPrimary)
                            .padding(.bottom, 4)

                        Text("我已经记到明天备选里了，今天只把眼前的事舒舒服服过完。")
                            .font(NancyTypography.metadata)
                            .foregroundStyle(NancyColor.textSecondary)
                            .padding(.bottom, 12)

                        Button("撤回，放回今天") {
                            withAnimation(NancyMotion.quick) {
                                store.restoreDeferredProposal(proposal.id)
                            }
                        }
                        .font(NancyTypography.metadata)
                        .foregroundStyle(NancyColor.ice)
                        .buttonStyle(.plain)
                    } else {
                        // Pending Proposal
                        HStack {
                            Text("NANCY 建议 · \(formatTimeRange(proposal.startDate, proposal.endDate))")
                                .font(NancyTypography.micro)
                                .tracking(0.8)
                                .foregroundStyle(NancyColor.ice)
                            Spacer()
                            Text("需你确认")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(NancyColor.ice.opacity(0.92))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(NancyColor.ice.opacity(0.12), in: Capsule())
                        }
                        .padding(.bottom, 8)

                        Text(proposal.eventTitle)
                            .font(NancyTypography.editorialCardTitle)
                            .foregroundStyle(NancyColor.textPrimary)
                            .padding(.bottom, 5)

                        Text(proposal.rationale)
                            .font(NancyTypography.metadata)
                            .lineSpacing(4)
                            .foregroundStyle(NancyColor.textBody.opacity(0.82))
                            .fixedSize(horizontal: false, vertical: true)

                        daySlotVisualStrip(for: proposal)
                            .padding(.vertical, 12)

                        Divider().overlay(NancyColor.hairline).padding(.bottom, 12)

                        HStack {
                            Button {
                                Task { await store.executeProposal(proposal) }
                            } label: {
                                HStack(spacing: 6) {
                                    if isExecuting {
                                        ProgressView().tint(NancyColor.ice).scaleEffect(0.75)
                                    }
                                    Text(isExecuting ? "正在写入日历..." : "\(proposal.actionTitle) ↗")
                                        .font(NancyTypography.action)
                                        .foregroundStyle(NancyColor.textPrimary)
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 9)
                                .background(NancyColor.ice.opacity(0.16), in: Capsule())
                                .overlay(Capsule().stroke(NancyColor.ice.opacity(0.38), lineWidth: 0.85))
                            }
                            .buttonStyle(.plain)
                            .disabled(isExecuting)

                            Spacer()

                            Button("挪到明天") {
                                withAnimation(NancyMotion.quick) {
                                    store.deferProposal(proposal.id)
                                }
                            }
                            .font(NancyTypography.metadata)
                            .foregroundStyle(NancyColor.textSecondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(18)
            }
        }
    }

    /// Mini visual bar showing how Nancy slotted the proposed focus block between
    /// existing daytime calendar boundaries (08:00–22:00).
    private func daySlotVisualStrip(for proposal: ProposedCalendarAction) -> some View {
        let cal = Calendar.current
        let dayStart = cal.date(bySettingHour: 8, minute: 0, second: 0, of: proposal.startDate) ?? proposal.startDate
        let span: TimeInterval = 14 * 3600 // 08:00 -> 22:00

        func fraction(_ date: Date) -> CGFloat {
            let offset = date.timeIntervalSince(dayStart) / span
            return CGFloat(max(0, min(1, offset)))
        }

        return VStack(spacing: 6) {
            HStack {
                Text("08:00")
                Spacer()
                Text("空档匹配 · \(formatTimeRange(proposal.startDate, proposal.endDate))")
                    .foregroundStyle(NancyColor.ice)
                Spacer()
                Text("22:00")
            }
            .font(.system(size: 10, design: .monospaced))
            .foregroundStyle(NancyColor.textSecondary.opacity(0.75))

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.06))
                        .frame(height: 6)

                    // Existing real calendar events
                    ForEach(store.timedEventsToday) { ev in
                        let startF = fraction(ev.startDate)
                        let endF = max(startF + 0.03, fraction(ev.endDate))
                        Capsule()
                            .fill(Color.white.opacity(0.26))
                            .frame(width: max(8, (endF - startF) * geo.size.width), height: 6)
                            .offset(x: startF * geo.size.width)
                    }

                    // Proposed glowing ice block
                    let pStart = fraction(proposal.startDate)
                    let pEnd = max(pStart + 0.06, fraction(proposal.endDate))
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [NancyColor.glow, NancyColor.ice],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(16, (pEnd - pStart) * geo.size.width), height: 6)
                        .offset(x: pStart * geo.size.width)
                        .shadow(color: NancyColor.ice.opacity(0.65), radius: 6)
                }
            }
            .frame(height: 6)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(NancyColor.canvas.opacity(0.55), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(NancyColor.hairline, lineWidth: 0.7)
        )
    }

    // MARK: - 5. Evening 10-Second Gentle Wrap

    private var eveningWrapCard: some View {
        GlassSurface(cornerRadius: 22) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("今晚 10 秒轻收尾")
                        .font(NancyTypography.metadata)
                        .foregroundStyle(NancyColor.ice)
                    Spacer()
                    if !showEveningInput {
                        Button("说一句") {
                            withAnimation(NancyMotion.quick) {
                                showEveningInput = true
                            }
                        }
                        .font(NancyTypography.micro)
                        .foregroundStyle(NancyColor.ice)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(NancyColor.ice.opacity(0.12), in: Capsule())
                        .buttonStyle(.plain)
                    }
                }

                if showEveningInput {
                    HStack(spacing: 8) {
                        TextField(
                            "",
                            text: $eveningNote,
                            prompt: Text("今天节奏还舒服吗？想把什么留给明早？")
                                .foregroundStyle(NancyColor.textTertiary)
                        )
                        .font(NancyTypography.body)
                        .foregroundStyle(NancyColor.textPrimary)
                        .onSubmit { submitEvening() }

                        Button {
                            submitEvening()
                        } label: {
                            Image(systemName: "arrow.up")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(NancyColor.ice)
                                .frame(width: 30, height: 30)
                                .background(NancyColor.ice.opacity(0.14), in: Circle())
                        }
                        .buttonStyle(.plain)
                        .disabled(store.isWrappingEvening)
                    }
                } else {
                    Text("留下一句今晚最真实的体感，明早醒来我按这个分寸继续替你理节奏。")
                        .font(NancyTypography.metadata)
                        .foregroundStyle(NancyColor.textSecondary)
                }
            }
            .padding(16)
        }
    }

    // MARK: - 6. Living Vertical Tide-Line Schedule (`今日潮汐`)

    private var livingTideScheduleSection: some View {
        let rows = buildTideRows()
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("今日潮汐")
                    .font(NancyTypography.editorialSection)
                    .foregroundStyle(NancyColor.textPrimary)
                Spacer()
                Text(rows.isEmpty ? "今日留白" : "轻点查看来源")
                    .font(NancyTypography.micro)
                    .foregroundStyle(NancyColor.textSecondary)
            }

            GlassSurface(cornerRadius: 24) {
                if rows.isEmpty {
                    HStack(spacing: 12) {
                        Circle()
                            .fill(NancyColor.ice.opacity(0.6))
                            .frame(width: 6, height: 6)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("今天还没有固定日程或待赴约定")
                                .font(NancyTypography.body)
                                .foregroundStyle(NancyColor.textPrimary)
                            Text("点底部中央光环随口告诉 Nancy，或者在「我的」里连接系统日历。")
                                .font(NancyTypography.micro)
                                .foregroundStyle(NancyColor.textSecondary)
                        }
                        Spacer()
                    }
                    .padding(16)
                } else {
                    ZStack(alignment: .topLeading) {
                        // Delicate vertical luminous tide rail
                        Rectangle()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        NancyColor.ice.opacity(0.45),
                                        NancyColor.ice.opacity(0.14),
                                        .clear,
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(width: 1)
                            .padding(.leading, 56)
                            .padding(.vertical, 10)

                        VStack(spacing: 14) {
                            ForEach(rows) { row in
                                let expanded = expandedTideItemID == row.id
                                Button {
                                    withAnimation(NancyMotion.quick) {
                                        expandedTideItemID = expanded ? nil : row.id
                                    }
                                } label: {
                                    HStack(alignment: .top, spacing: 12) {
                                        Text(row.timeLabel)
                                            .font(NancyTypography.editorialTime)
                                            .foregroundStyle(row.accent)
                                            .frame(width: 44, alignment: .trailing)
                                            .padding(.top, 1)

                                        ZStack {
                                            if row.isPulseActive {
                                                Circle()
                                                    .fill(row.accent.opacity(0.24))
                                                    .frame(width: 14, height: 14)
                                            }
                                            Circle()
                                                .fill(row.accent)
                                                .frame(width: 7, height: 7)
                                                .shadow(color: row.accent.opacity(0.75), radius: 5)
                                        }
                                        .frame(width: 14, height: 18)

                                        VStack(alignment: .leading, spacing: 3) {
                                            HStack(spacing: 8) {
                                                Text(row.title)
                                                    .font(NancyTypography.body)
                                                    .foregroundStyle(NancyColor.textPrimary)
                                                    .lineLimit(1)
                                                Spacer()
                                                if let badge = row.badge {
                                                    Text(badge)
                                                        .font(.system(size: 10, weight: .medium))
                                                        .foregroundStyle(row.accent)
                                                        .padding(.horizontal, 8)
                                                        .padding(.vertical, 3)
                                                        .background(row.accent.opacity(0.13), in: Capsule())
                                                }
                                            }

                                            Text(row.subtitle)
                                                .font(NancyTypography.micro)
                                                .foregroundStyle(NancyColor.textSecondary)

                                            if expanded {
                                                Text(row.sourceDetail)
                                                    .font(NancyTypography.micro)
                                                    .foregroundStyle(NancyColor.iceSoft)
                                                    .padding(.top, 6)
                                                    .fixedSize(horizontal: false, vertical: true)
                                            }
                                        }
                                    }
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(16)
                }
            }
        }
    }

    private func buildTideRows() -> [TideRow] {
        var rows: [TideRow] = []
        let now = Date()

        for (index, ev) in store.timedEventsToday.enumerated() {
            let isNancyWritten = store.receipts.contains { $0.externalEventID == ev.id && $0.status == .executed }
            rows.append(
                TideRow(
                    id: "ev-\(ev.id)",
                    timeLabel: formatTime(ev.startDate),
                    title: ev.title,
                    subtitle: "\(ev.calendarTitle.isEmpty ? "系统日历" : ev.calendarTitle) · \(durationText(ev.startDate, ev.endDate))",
                    sourceDetail: isNancyWritten
                        ? "由你确认后通过 Nancy 写入系统日历，可随时在「我的」里一键撤销。"
                        : "来自系统日历（只读边界，Nancy 不会擅自修改）。",
                    badge: isNancyWritten ? "已护住" : nil,
                    accent: isNancyWritten ? NancyColor.positive : NancyColor.ice,
                    isPulseActive: index == 0 && ev.endDate > now
                )
            )
        }

        if let rain = store.weatherSnapshot?.rainWindowSummary, !rain.isEmpty {
            rows.append(
                TideRow(
                    id: "weather-rain",
                    timeLabel: String(rain.prefix(5)),
                    title: "预计有阵雨",
                    subtitle: "实时天气提醒",
                    sourceDetail: "降雨窗口 \(rain)，若有傍晚外出安排记得带伞。",
                    badge: "带伞",
                    accent: NancyColor.warning,
                    isPulseActive: false
                )
            )
        }

        for item in store.openCommitments.prefix(3) {
            rows.append(
                TideRow(
                    id: "com-\(item.id)",
                    timeLabel: String(item.whenHint.prefix(4)),
                    title: item.title,
                    subtitle: "口头记下的约定",
                    sourceDetail: "在对话或初始设置里记下的约定，临近时 Nancy 会自然浮现提醒。",
                    badge: "约定",
                    accent: NancyColor.iceSoft,
                    isPulseActive: rows.isEmpty
                )
            )
        }

        return rows
    }

    // MARK: - 7. Horizontal Life Pulse Cards (`生活脉搏` with Silk-Wave Curves)

    private var lifePulseSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("生活脉搏")
                    .font(NancyTypography.editorialSection)
                    .foregroundStyle(NancyColor.textPrimary)
                Spacer()
                Button {
                    withAnimation(NancyMotion.quick) {
                        store.selectedTab = .plan
                    }
                } label: {
                    Text("全部节奏 ›")
                        .font(NancyTypography.micro)
                        .foregroundStyle(NancyColor.ice.opacity(0.85))
                }
                .buttonStyle(.plain)
            }

            if store.profile.goals.isEmpty && store.openCommitments.isEmpty {
                GlassSurface(cornerRadius: 20) {
                    HStack {
                        Text("去「节奏」里放进 1–2 件长期想推进的事，脉搏就会在这里亮起来。")
                            .font(NancyTypography.micro)
                            .foregroundStyle(NancyColor.textSecondary)
                        Spacer()
                    }
                    .padding(14)
                }
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(store.profile.goals) { goal in
                            let color: Color = goal.kind == .fitness ? NancyColor.positive : NancyColor.ice
                            let statusText: String = {
                                if let target = goal.weeklyTargetCount {
                                    return "本周 \(goal.completedCountThisWeek) / \(target)"
                                }
                                return goal.completedCountThisWeek > 0 ? "已推进 \(goal.completedCountThisWeek) 次" : "准备起步"
                            }()

                            Button {
                                withAnimation(NancyMotion.quick) {
                                    store.selectedTab = .plan
                                }
                            } label: {
                                pulseCard(
                                    status: statusText,
                                    title: goal.title,
                                    subtitle: goal.kind == .fitness ? "Apple 健康同步" : goal.kind.displayTitle,
                                    accent: color,
                                    seed: abs(goal.title.hashValue) % 3
                                )
                            }
                            .buttonStyle(.plain)
                        }

                        if !store.openCommitments.isEmpty {
                            Button {
                                withAnimation(NancyMotion.quick) {
                                    store.selectedTab = .plan
                                }
                            } label: {
                                pulseCard(
                                    status: "\(store.openCommitments.count) 项待赴约",
                                    title: store.openCommitments.first?.title ?? "近期约定",
                                    subtitle: store.openCommitments.first?.whenHint ?? "口头记下",
                                    accent: NancyColor.warning,
                                    seed: 2
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private func pulseCard(
        status: String,
        title: String,
        subtitle: String,
        accent: Color,
        seed: Int
    ) -> some View {
        GlassSurface(cornerRadius: 20) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(accent)
                        .frame(width: 5.5, height: 5.5)
                        .shadow(color: accent.opacity(0.75), radius: 4)
                    Text(status)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(accent)
                        .lineLimit(1)
                }

                Text(title)
                    .font(NancyTypography.action)
                    .foregroundStyle(NancyColor.textPrimary)
                    .lineLimit(1)

                Text(subtitle)
                    .font(.system(size: 10.5))
                    .foregroundStyle(NancyColor.textSecondary)
                    .lineLimit(1)

                silkSparkWave(accent: accent, seed: seed)
                    .frame(height: 18)
                    .padding(.top, 4)
            }
            .frame(width: 122, alignment: .leading)
            .padding(14)
        }
    }

    private func silkSparkWave(accent: Color, seed: Int) -> some View {
        Canvas { ctx, size in
            var path = Path()
            let w = size.width
            let h = size.height
            path.move(to: CGPoint(x: 0, y: h * 0.72))
            switch seed {
            case 0:
                path.addCurve(
                    to: CGPoint(x: w * 0.48, y: h * 0.48),
                    control1: CGPoint(x: w * 0.18, y: h * 0.65),
                    control2: CGPoint(x: w * 0.28, y: h * 0.18)
                )
                path.addCurve(
                    to: CGPoint(x: w, y: h * 0.28),
                    control1: CGPoint(x: w * 0.68, y: h * 0.75),
                    control2: CGPoint(x: w * 0.80, y: h * 0.15)
                )
            case 1:
                path.addCurve(
                    to: CGPoint(x: w * 0.52, y: h * 0.34),
                    control1: CGPoint(x: w * 0.20, y: h * 0.15),
                    control2: CGPoint(x: w * 0.34, y: h * 0.80)
                )
                path.addCurve(
                    to: CGPoint(x: w, y: h * 0.40),
                    control1: CGPoint(x: w * 0.72, y: h * 0.08),
                    control2: CGPoint(x: w * 0.84, y: h * 0.62)
                )
            default:
                path.addCurve(
                    to: CGPoint(x: w * 0.55, y: h * 0.40),
                    control1: CGPoint(x: w * 0.24, y: h * 0.72),
                    control2: CGPoint(x: w * 0.40, y: h * 0.58)
                )
                path.addCurve(
                    to: CGPoint(x: w, y: h * 0.48),
                    control1: CGPoint(x: w * 0.74, y: h * 0.18),
                    control2: CGPoint(x: w * 0.86, y: h * 0.54)
                )
            }

            ctx.stroke(path, with: .color(accent.opacity(0.24)), style: StrokeStyle(lineWidth: 4, lineCap: .round))
            ctx.stroke(path, with: .color(accent.opacity(0.80)), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
        }
    }

    // MARK: - Helpers

    private func statusBanner(_ text: String) -> some View {
        HStack(spacing: 8) {
            Text(text)
                .font(NancyTypography.micro)
                .foregroundStyle(NancyColor.warning)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
            Button {
                store.dismissStatusBanner()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(NancyColor.textSecondary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .background(NancyColor.warning.opacity(0.10), in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(NancyColor.warning.opacity(0.25), lineWidth: 0.7))
    }

    private func submitEvening() {
        let note = eveningNote
        eveningNote = ""
        showEveningInput = false
        Task { await store.submitEveningWrap(note) }
    }

    private func formatTime(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f.string(from: date)
    }

    private func formatTimeRange(_ start: Date, _ end: Date) -> String {
        "\(formatTime(start))–\(formatTime(end))"
    }

    private func durationText(_ start: Date, _ end: Date) -> String {
        let mins = max(1, Int((end.timeIntervalSince(start) / 60).rounded()))
        if mins >= 60 {
            let h = mins / 60
            let m = mins % 60
            return m == 0 ? "\(h) 小时" : "\(h) 小时 \(m) 分"
        }
        return "\(mins) 分钟"
    }
}
