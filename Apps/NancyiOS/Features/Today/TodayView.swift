import NancyCore
import SwiftUI

struct TodayView: View {
    @Environment(NancyAppStore.self) private var store
    @State private var isStatusExpanded = false
    @State private var expandedScheduleID: String?
    @State private var eveningNote = ""
    @State private var showEveningInput = false

    private struct ScheduleRow: Identifiable {
        let id: String
        let sortMinute: Int
        let timeLabel: String
        let title: String
        let trailingMeta: String
        let sourceDetail: String
        let badge: String?
        let accent: Color
        let isHighlighted: Bool
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let banner = store.statusBanner {
                    statusBanner(banner)
                }

                // 1. Generous, Prominent Editorial Opening (Two-Tone White + Signature Glacier Ice Blue)
                heroNancyVoiceSection

                // 2. Module 1 — Wide Focal Action Card (`此刻最顺手`)
                if let brief = store.dailyBrief, let proposal = brief.proposedAction {
                    focalProposalModule(proposal)
                } else if store.shouldShowEveningWrap {
                    eveningWrapCard
                }

                // 3. Module 2 — Asymmetric 2-Column Contextual Bento Duo (Body Rhythm + Evening Watchout)
                contextualBentoRow

                if isStatusExpanded {
                    quietSensorDetailModule
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }

                // 4. Module 3 — Independent Translucent Glass Timeline (`今日安排`)
                todayScheduleModule

                // 5. Module 4 — Asymmetric 1 + 2 Editorial Bento Grid (`长期在乎的事`)
                longTermGoalsBentoSection

                if store.shouldShowEveningWrap, store.dailyBrief?.proposedAction != nil {
                    eveningWrapCard
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 12)
            .padding(.bottom, 76)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .refreshable {
            await store.refreshSensors()
            await store.generateDailyBrief(force: true)
        }
    }

    // MARK: - 1. Hero Nancy Voice (Generous Stature + Signature Two-Tone Ice Blue & Crisp White)

    @ViewBuilder
    private var heroNancyVoiceSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 8) {
                Text(store.todayDisplayDate)
                    .font(NancyTypography.metadata)
                    .tracking(0.9)
                    .foregroundStyle(Color.white.opacity(0.84))

                Rectangle()
                    .fill(NancyColor.ice.opacity(0.65))
                    .frame(width: 12, height: 0.9)

                Text(store.dayMoodLabel)
                    .font(NancyTypography.metadata)
                    .foregroundStyle(NancyColor.ice)

                if store.isDemoMode {
                    Text("示例")
                        .font(.system(size: 9.5, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.84))
                        .padding(.horizontal, 6.5)
                        .padding(.vertical, 2)
                        .background(Color.white.opacity(0.14), in: Capsule())
                }

                Spacer()
            }

            if let brief = store.dailyBrief {
                let animate = store.shouldAnimateBrief(brief)

                NancyTextReveal(
                    text: brief.greeting,
                    font: .system(size: 31, weight: .regular, design: .serif),
                    color: NancyColor.textPrimary,
                    characterInterval: .milliseconds(18),
                    animates: animate
                )
                .shadow(color: Color.black.opacity(0.42), radius: 14, y: 2)

                // Core Highlighted Judgment — Signature Nancy Glacier Ice Blue (`#A3E0F5`)
                Text(brief.headline)
                    .font(.system(size: 16.5, weight: .medium, design: .rounded))
                    .lineSpacing(4.5)
                    .foregroundStyle(NancyColor.ice)
                    .fixedSize(horizontal: false, vertical: true)
                    .shadow(color: Color.black.opacity(0.50), radius: 10, y: 1)

                // Warm-White Supporting Context
                Text(brief.body)
                    .font(.system(size: 13.8, weight: .regular))
                    .lineSpacing(4.5)
                    .foregroundStyle(Color.white.opacity(0.86))
                    .fixedSize(horizontal: false, vertical: true)
                    .shadow(color: Color.black.opacity(0.45), radius: 10, y: 1)
                    .padding(.top, 1)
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
                .padding(.vertical, 16)
            } else {
                Text("早呀\(store.profile.name.isEmpty ? "" : "，\(store.profile.name)")。")
                    .font(.system(size: 31, weight: .regular, design: .serif))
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
        .padding(.top, 6)
        .padding(.bottom, 8)
    }

    // MARK: - 2. Module 1: Wide Translucent Focal Action Card (`此刻最顺手`)

    private func focalProposalModule(_ proposal: ProposedCalendarAction) -> some View {
        let receipt = store.receipt(for: proposal.id)
        let isExecuted = receipt?.status == .executed
        let isWorking = store.activeWorkingProposalID == proposal.id
        let isDeferred = store.isProposalDeferred(proposal.id)
        let isExecuting = store.executingProposalID == proposal.id

        return FocalGlassSurface(cornerRadius: 22) {
            VStack(alignment: .leading, spacing: 9) {
                if isWorking {
                    HStack {
                        Text("静谧推进中")
                            .font(NancyTypography.micro)
                            .tracking(0.6)
                            .foregroundStyle(NancyColor.ice)
                        Spacer()
                        Text("不设倒计时压迫")
                            .font(NancyTypography.micro)
                            .foregroundStyle(Color.white.opacity(0.65))
                    }

                    WorkingSilkWavesView()
                        .frame(height: 38)

                    HStack {
                        Text(proposal.eventTitle)
                            .font(NancyTypography.metadata)
                            .foregroundStyle(NancyColor.textPrimary)
                            .lineLimit(1)
                        Spacer()
                        Button("先歇一会儿") {
                            withAnimation(NancyMotion.surface) {
                                store.stopWorking()
                            }
                        }
                        .font(NancyTypography.micro)
                        .foregroundStyle(NancyColor.ice)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 5)
                        .background(NancyColor.ice.opacity(0.16), in: Capsule())
                        .buttonStyle(.plain)
                    }
                } else if let receipt, isExecuted {
                    HStack {
                        Label("已写入日历 · 随时可撤", systemImage: "checkmark")
                            .font(NancyTypography.micro)
                            .foregroundStyle(NancyColor.positive)
                        Spacer()
                        Text(formatTimeRange(proposal.startDate, proposal.endDate))
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(NancyColor.ice)
                    }

                    Text(proposal.eventTitle)
                        .font(.system(size: 17.5, weight: .regular, design: .serif))
                        .foregroundStyle(NancyColor.textPrimary)

                    HStack {
                        Button {
                            withAnimation(NancyMotion.surface) {
                                store.startWorking(on: proposal.id)
                            }
                        } label: {
                            Text("开始这段推进 ✦")
                                .font(.system(size: 12.5, weight: .medium, design: .rounded))
                                .foregroundStyle(NancyColor.textPrimary)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 7)
                                .background(NancyColor.ice.opacity(0.18), in: Capsule())
                                .overlay(Capsule().stroke(NancyColor.ice.opacity(0.42), lineWidth: 0.75))
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        Button("撤销写入") {
                            Task { await store.undoReceipt(receipt) }
                        }
                        .font(NancyTypography.micro)
                        .foregroundStyle(Color.white.opacity(0.66))
                        .buttonStyle(.plain)
                    }
                } else if isDeferred {
                    HStack {
                        Text("已挪到明天 · 今天不硬加")
                            .font(NancyTypography.micro)
                            .foregroundStyle(NancyColor.iceSoft)
                        Spacer()
                        Button("放回今天") {
                            withAnimation(NancyMotion.quick) {
                                store.restoreDeferredProposal(proposal.id)
                            }
                        }
                        .font(NancyTypography.micro)
                        .foregroundStyle(NancyColor.ice)
                        .buttonStyle(.plain)
                    }
                } else {
                    HStack(spacing: 6) {
                        Text("此刻最顺手")
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .foregroundStyle(NancyColor.ice)

                        Text("·")
                            .foregroundStyle(NancyColor.ice.opacity(0.55))

                        Text(formatTimeRange(proposal.startDate, proposal.endDate))
                            .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                            .foregroundStyle(Color.white.opacity(0.92))

                        Text(durationShortText(proposal.startDate, proposal.endDate))
                            .font(NancyTypography.micro)
                            .foregroundStyle(Color.white.opacity(0.64))

                        Spacer()

                        Text("待确认")
                            .font(.system(size: 9.5, weight: .medium, design: .rounded))
                            .foregroundStyle(NancyColor.ice)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(NancyColor.ice.opacity(0.14), in: Capsule())
                    }

                    Text(proposal.eventTitle)
                        .font(.system(size: 18, weight: .regular, design: .serif))
                        .foregroundStyle(NancyColor.textPrimary)

                    Text(proposal.rationale)
                        .font(.system(size: 12.5, weight: .regular))
                        .lineSpacing(3.5)
                        .foregroundStyle(Color.white.opacity(0.78))
                        .fixedSize(horizontal: false, vertical: true)

                    compactDaySlotStrip(for: proposal)
                        .padding(.vertical, 2)

                    HStack(spacing: 12) {
                        Button {
                            Task { await store.executeProposal(proposal) }
                        } label: {
                            HStack(spacing: 5) {
                                if isExecuting {
                                    ProgressView().tint(NancyColor.ice).scaleEffect(0.7)
                                }
                                Text(isExecuting ? "正在写入..." : "\(proposal.actionTitle) ↗")
                                    .font(.system(size: 12.5, weight: .medium, design: .rounded))
                                    .foregroundStyle(NancyColor.textPrimary)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7.5)
                            .background(NancyColor.ice.opacity(0.18), in: Capsule())
                            .overlay(Capsule().stroke(NancyColor.ice.opacity(0.42), lineWidth: 0.8))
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
                        .foregroundStyle(Color.white.opacity(0.66))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 4)
                        .buttonStyle(.plain)
                    }
                    .padding(.top, 2)
                }
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 14)
        }
    }

    private func compactDaySlotStrip(for proposal: ProposedCalendarAction) -> some View {
        let cal = Calendar.current
        let dayStart = cal.date(bySettingHour: 8, minute: 0, second: 0, of: proposal.startDate) ?? proposal.startDate
        let span: TimeInterval = 14 * 3600

        func fraction(_ date: Date) -> CGFloat {
            let offset = date.timeIntervalSince(dayStart) / span
            return CGFloat(max(0, min(1, offset)))
        }

        return HStack(spacing: 8) {
            Text("08:00")
                .font(.system(size: 9.5, design: .monospaced))
                .foregroundStyle(Color.white.opacity(0.48))

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.11))
                        .frame(height: 4.5)

                    ForEach(store.timedEventsToday) { ev in
                        let startF = fraction(ev.startDate)
                        let endF = max(startF + 0.03, fraction(ev.endDate))
                        Capsule()
                            .fill(Color.white.opacity(0.32))
                            .frame(width: max(6, (endF - startF) * geo.size.width), height: 4.5)
                            .offset(x: startF * geo.size.width)
                    }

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
                        .frame(width: max(16, (pEnd - pStart) * geo.size.width), height: 4.5)
                        .offset(x: pStart * geo.size.width)
                        .shadow(color: NancyColor.ice.opacity(0.70), radius: 5)
                }
                .frame(maxHeight: .infinity, alignment: .center)
            }
            .frame(height: 12)

            Text("22:00")
                .font(.system(size: 9.5, design: .monospaced))
                .foregroundStyle(Color.white.opacity(0.48))
        }
    }

    // MARK: - 3. Module 2: Asymmetric 2-Column Contextual Bento Duo

    private var contextualBentoRow: some View {
        let fitnessGoal = store.primaryFitnessGoal
        let workoutDone = fitnessGoal?.completedCountThisWeek ?? (store.healthSnapshot?.workoutsThisWeek.count ?? 0)
        let workoutTarget = max(1, fitnessGoal?.weeklyTargetCount ?? 4)
        let rainSummary = store.weatherSnapshot?.rainWindowSummary
        let commitmentCount = store.openCommitments.count

        return HStack(alignment: .top, spacing: 11) {
            // Left Bento Module (55%): Body & Energy Rhythm (`睡眠 + 本周运动`)
            GlassSurface(cornerRadius: 22) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 5) {
                        Image(systemName: "moon.stars.fill")
                            .font(.system(size: 9.5, weight: .medium))
                            .foregroundStyle(NancyColor.ice)
                        Text("身体与节奏")
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.76))
                        Spacer()
                        Button {
                            withAnimation(NancyMotion.quick) {
                                isStatusExpanded.toggle()
                            }
                        } label: {
                            Image(systemName: isStatusExpanded ? "chevron.up" : "info.circle")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(NancyColor.ice.opacity(0.82))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("展开静默与传感器详情")
                    }

                    HStack(alignment: .bottom, spacing: 0) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(store.sleepMetricValue)
                                .font(.system(size: 20, weight: .regular, design: .serif))
                                .foregroundStyle(NancyColor.textPrimary)
                                .monospacedDigit()
                            Text("昨晚 · \(store.sleepMetricSub)")
                                .font(.system(size: 10, weight: .regular))
                                .foregroundStyle(Color.white.opacity(0.60))
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        Rectangle()
                            .fill(Color.white.opacity(0.12))
                            .frame(width: 0.6, height: 30)
                            .padding(.horizontal, 8)

                        VStack(alignment: .leading, spacing: 4) {
                            HStack(alignment: .firstTextBaseline, spacing: 3) {
                                Text("\(workoutDone)")
                                    .font(.system(size: 20, weight: .regular, design: .serif))
                                    .foregroundStyle(NancyColor.ice)
                                    .monospacedDigit()
                                Text("/ \(workoutTarget)")
                                    .font(.system(size: 11, weight: .regular, design: .monospaced))
                                    .foregroundStyle(Color.white.opacity(0.55))
                            }
                            HStack(spacing: 3.5) {
                                ForEach(0..<min(workoutTarget, 5), id: \.self) { idx in
                                    Circle()
                                        .fill(idx < workoutDone ? NancyColor.ice : Color.white.opacity(0.18))
                                        .frame(width: 5, height: 5)
                                        .shadow(color: idx < workoutDone ? NancyColor.ice.opacity(0.6) : .clear, radius: 3)
                                }
                                Text("运动")
                                    .font(.system(size: 9.5, weight: .regular))
                                    .foregroundStyle(Color.white.opacity(0.58))
                                    .padding(.leading, 2)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 13)
                .frame(maxWidth: .infinity, minHeight: 98, alignment: .topLeading)
            }
            .frame(maxWidth: .infinity)
            .layoutPriority(1.12)

            // Right Bento Module (45%): Context Watchout (`傍晚阵雨 / 口头约定`)
            GlassSurface(cornerRadius: 22) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 5) {
                        Image(systemName: rainSummary != nil ? "umbrella.fill" : "calendar.badge.clock")
                            .font(.system(size: 9.5, weight: .medium))
                            .foregroundStyle(NancyColor.ice)
                        Text(rainSummary != nil ? "傍晚留意" : "今日边界")
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.76))
                        Spacer()
                    }

                    if let rain = rainSummary, !rain.isEmpty {
                        let timeToken = extractHHMM(rain) ?? "傍晚"
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text(timeToken)
                                .font(.system(size: 18, weight: .regular, design: .serif))
                                .foregroundStyle(NancyColor.textPrimary)
                                .monospacedDigit()
                            Text("有阵雨")
                                .font(.system(size: 11.5, weight: .medium, design: .rounded))
                                .foregroundStyle(NancyColor.ice)
                        }
                        Text(commitmentCount > 0 ? "带伞 · 记着 \(commitmentCount) 项约定" : "出门记得顺手带伞")
                            .font(.system(size: 10.5, weight: .regular))
                            .foregroundStyle(Color.white.opacity(0.64))
                            .lineLimit(1)
                    } else {
                        Text("\(store.timedEventsToday.count) 项日程")
                            .font(.system(size: 18, weight: .regular, design: .serif))
                            .foregroundStyle(NancyColor.textPrimary)
                        Text(commitmentCount > 0 ? "另有 \(commitmentCount) 项口头约定" : store.eventsMetricSub)
                            .font(.system(size: 10.5, weight: .regular))
                            .foregroundStyle(Color.white.opacity(0.64))
                            .lineLimit(1)
                    }
                }
                .padding(.horizontal, 13)
                .padding(.vertical, 13)
                .frame(maxWidth: .infinity, minHeight: 98, alignment: .topLeading)
            }
            .frame(width: 146)
        }
    }

    private var quietSensorDetailModule: some View {
        GlassSurface(cornerRadius: 18) {
            VStack(alignment: .leading, spacing: 6) {
                quietNoteRow(lead: "静默状态", body: store.quietSummaryLine)
                quietNoteRow(lead: "实时连接", body: sensorSummaryText)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func quietNoteRow(lead: String, body: String) -> some View {
        HStack(alignment: .top, spacing: 5) {
            Text("· \(lead)：")
                .font(NancyTypography.micro)
                .foregroundStyle(NancyColor.ice)
            Text(body)
                .font(NancyTypography.micro)
                .foregroundStyle(Color.white.opacity(0.74))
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

    // MARK: - 4. Module 3: Independent Translucent Glass Timeline (`今日安排`)

    private var todayScheduleModule: some View {
        let rows = buildScheduleRows()
        let summaryText: String = {
            if rows.isEmpty { return "全天留白" }
            let fixed = store.timedEventsToday.count
            let coms = store.openCommitments.count
            if fixed > 0 && coms > 0 { return "\(fixed) 项日程 · \(coms) 项约定" }
            if fixed > 0 { return "\(fixed) 项日程" }
            return "\(rows.count) 项留意"
        }()

        return GlassSurface(cornerRadius: 22) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline) {
                    Text("今日安排")
                        .font(.system(size: 14.5, weight: .medium, design: .rounded))
                        .foregroundStyle(NancyColor.textPrimary)
                    Spacer()
                    Text(summaryText)
                        .font(NancyTypography.micro)
                        .foregroundStyle(Color.white.opacity(0.62))
                }
                .padding(.horizontal, 15)
                .padding(.top, 14)
                .padding(.bottom, 10)

                Rectangle()
                    .fill(Color.white.opacity(0.08))
                    .frame(height: 0.6)
                    .padding(.horizontal, 15)

                if rows.isEmpty {
                    HStack(spacing: 10) {
                        Circle()
                            .fill(NancyColor.ice.opacity(0.6))
                            .frame(width: 5.5, height: 5.5)
                        Text("今天没有固定日程，轻点底部光环随时告诉我临时约定。")
                            .font(NancyTypography.micro)
                            .foregroundStyle(Color.white.opacity(0.68))
                    }
                    .padding(15)
                } else {
                    ZStack(alignment: .topLeading) {
                        Rectangle()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        NancyColor.ice.opacity(0.36),
                                        NancyColor.ice.opacity(0.14),
                                        .clear,
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(width: 1)
                            .padding(.leading, 51)
                            .padding(.vertical, 14)

                        VStack(spacing: 0) {
                            ForEach(Array(rows.enumerated()), id: \.element.id) { idx, row in
                                let expanded = expandedScheduleID == row.id
                                Button {
                                    withAnimation(NancyMotion.quick) {
                                        expandedScheduleID = expanded ? nil : row.id
                                    }
                                } label: {
                                    VStack(alignment: .leading, spacing: 0) {
                                        HStack(alignment: .center, spacing: 10) {
                                            Text(row.timeLabel)
                                                .font(.system(size: 11.5, weight: .regular, design: .monospaced))
                                                .foregroundStyle(row.accent)
                                                .frame(width: 39, alignment: .trailing)
                                                .lineLimit(1)
                                                .minimumScaleFactor(0.82)

                                            ZStack {
                                                if row.isHighlighted {
                                                    Circle()
                                                        .fill(row.accent.opacity(0.24))
                                                        .frame(width: 12, height: 12)
                                                }
                                                Circle()
                                                    .fill(row.accent)
                                                    .frame(width: 5.5, height: 5.5)
                                                    .shadow(color: row.accent.opacity(0.65), radius: 3.5)
                                            }
                                            .frame(width: 12, height: 14)

                                            Text(row.title)
                                                .font(.system(size: 13.5, weight: .regular))
                                                .foregroundStyle(NancyColor.textPrimary)
                                                .lineLimit(1)

                                            Spacer(minLength: 6)

                                            if let badge = row.badge {
                                                Text(badge)
                                                    .font(.system(size: 9.5, weight: .medium, design: .rounded))
                                                    .foregroundStyle(row.accent)
                                                    .padding(.horizontal, 7)
                                                    .padding(.vertical, 2)
                                                    .background(row.accent.opacity(0.14), in: Capsule())
                                            } else {
                                                Text(row.trailingMeta)
                                                    .font(.system(size: 10.5, weight: .regular, design: .rounded))
                                                    .foregroundStyle(Color.white.opacity(0.58))
                                                    .lineLimit(1)
                                            }
                                        }
                                        .padding(.vertical, 8.5)

                                        if expanded {
                                            Text(row.sourceDetail)
                                                .font(NancyTypography.micro)
                                                .lineSpacing(3)
                                                .foregroundStyle(NancyColor.iceSoft)
                                                .padding(.leading, 61)
                                                .padding(.bottom, 8)
                                                .fixedSize(horizontal: false, vertical: true)
                                        }
                                    }
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                if idx < rows.count - 1 {
                                    Rectangle()
                                        .fill(Color.white.opacity(0.06))
                                        .frame(height: 0.5)
                                        .padding(.leading, 61)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 15)
                    .padding(.vertical, 6)
                }
            }
        }
    }

    private func buildScheduleRows() -> [ScheduleRow] {
        var rows: [ScheduleRow] = []
        let cal = Calendar.current
        let now = Date()

        func minutesOfDay(_ date: Date) -> Int {
            let comps = cal.dateComponents([.hour, .minute], from: date)
            return (comps.hour ?? 12) * 60 + (comps.minute ?? 0)
        }

        for (index, ev) in store.timedEventsToday.enumerated() {
            let isNancyWritten = store.receipts.contains { $0.externalEventID == ev.id && $0.status == .executed }
            rows.append(
                ScheduleRow(
                    id: "ev-\(ev.id)",
                    sortMinute: minutesOfDay(ev.startDate),
                    timeLabel: formatTime(ev.startDate),
                    title: ev.title,
                    trailingMeta: "\(ev.calendarTitle.isEmpty ? "日历" : ev.calendarTitle) · \(durationShortText(ev.startDate, ev.endDate))",
                    sourceDetail: isNancyWritten
                        ? "由你确认后通过 Nancy 写入系统日历，随时可在「我的」里一键撤销。"
                        : "来自系统日历（只读边界，Nancy 绝不会擅自改动）。",
                    badge: isNancyWritten ? "已护住" : nil,
                    accent: isNancyWritten ? NancyColor.positive : NancyColor.ice,
                    isHighlighted: (index == 0 && ev.endDate > now) || isNancyWritten
                )
            )
        }

        if let rain = store.weatherSnapshot?.rainWindowSummary, !rain.isEmpty {
            let timePrefix = String(rain.prefix(5))
            let sortMin = parseHHMM(timePrefix) ?? (17 * 60 + 30)
            rows.append(
                ScheduleRow(
                    id: "weather-rain",
                    sortMinute: sortMin,
                    timeLabel: timePrefix.contains(":") ? timePrefix : "傍晚",
                    title: "预计有阵雨，出门记得带伞",
                    trailingMeta: "天气窗口",
                    sourceDetail: "监测到 \(rain)，如果有外出或约饭安排，建议提前顺手带上雨伞。",
                    badge: "带伞",
                    accent: NancyColor.warning,
                    isHighlighted: false
                )
            )
        }

        for item in store.openCommitments.prefix(4) {
            let cleanHint = item.whenHint.trimmingCharacters(in: .whitespacesAndNewlines)
            let parsedMin = item.scheduledDate.map(minutesOfDay) ?? parseHHMM(cleanHint) ?? (19 * 60)
            let displayLabel: String = {
                if let hhmm = extractHHMM(cleanHint) { return hhmm }
                if let scheduled = item.scheduledDate { return formatTime(scheduled) }
                if cleanHint.count <= 4 { return cleanHint }
                return String(cleanHint.prefix(2))
            }()
            rows.append(
                ScheduleRow(
                    id: "com-\(item.id)",
                    sortMinute: parsedMin,
                    timeLabel: displayLabel,
                    title: item.title,
                    trailingMeta: cleanHint,
                    sourceDetail: "你随口告诉 Nancy 的口头约定（\(cleanHint)），无需手填日历，临近时自然浮现。",
                    badge: "约定",
                    accent: NancyColor.iceSoft,
                    isHighlighted: false
                )
            )
        }

        return rows.sorted { $0.sortMinute < $1.sortMinute }
    }

    // MARK: - 5. Module 4: Asymmetric 1 + 2 Bento Grid (`长期在乎的事`)

    private var longTermGoalsBentoSection: some View {
        let goals = store.profile.goals

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("长期在乎的事")
                    .font(.system(size: 14.5, weight: .medium, design: .rounded))
                    .foregroundStyle(NancyColor.textPrimary)
                Spacer()
                Button {
                    withAnimation(NancyMotion.quick) {
                        store.selectedTab = .plan
                    }
                } label: {
                    Text("全部安排 ›")
                        .font(NancyTypography.micro)
                        .foregroundStyle(NancyColor.ice)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 2)

            if goals.isEmpty {
                GlassSurface(cornerRadius: 20) {
                    Text("去「安排」里放进 1–2 件长期想推进的事，Nancy 会帮你温和守住节奏。")
                        .font(NancyTypography.micro)
                        .foregroundStyle(Color.white.opacity(0.70))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14)
                }
            } else {
                // Primary Top Wide Goal Module
                if let lead = goals.first {
                    wideGoalModule(lead)
                }

                // Secondary Side-by-Side Compact Glass Bento Tiles (asymmetric dashboard rhythm!)
                let rest = Array(goals.dropFirst())
                if rest.count >= 2 {
                    HStack(alignment: .top, spacing: 11) {
                        compactSquareGoalTile(rest[0])
                        compactSquareGoalTile(rest[1])
                    }
                    if rest.count > 2 {
                        ForEach(rest.dropFirst(2)) { extra in
                            wideGoalModule(extra)
                        }
                    }
                } else if let second = rest.first {
                    wideGoalModule(second)
                }
            }
        }
    }

    private func wideGoalModule(_ goal: GoalItem) -> some View {
        let accent: Color = goal.kind == .fitness ? NancyColor.positive : NancyColor.ice
        let progress = goalProgress(goal)
        let countLabel = goalCountLabel(goal)

        return GlassSurface(cornerRadius: 20) {
            VStack(alignment: .leading, spacing: 9) {
                HStack(spacing: 10) {
                    Image(systemName: goal.kind.systemImage)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(accent)
                        .frame(width: 26, height: 26)
                        .background(accent.opacity(0.14), in: Circle())

                    VStack(alignment: .leading, spacing: 2) {
                        Text(goal.title)
                            .font(.system(size: 13.5, weight: .medium))
                            .foregroundStyle(NancyColor.textPrimary)
                            .lineLimit(1)
                        Text(goal.note.isEmpty ? "本周 \(countLabel)" : "\(goal.note) · 本周 \(countLabel)")
                            .font(NancyTypography.micro)
                            .foregroundStyle(Color.white.opacity(0.60))
                            .lineLimit(1)
                    }

                    Spacer(minLength: 6)

                    goalActionPill(goal)
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.10)).frame(height: 3.5)
                        Capsule()
                            .fill(LinearGradient(colors: [accent.opacity(0.55), accent], startPoint: .leading, endPoint: .trailing))
                            .frame(width: max(12, geo.size.width * progress), height: 3.5)
                            .shadow(color: accent.opacity(0.5), radius: 4)
                    }
                }
                .frame(height: 3.5)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 13)
        }
    }

    private func compactSquareGoalTile(_ goal: GoalItem) -> some View {
        let accent: Color = goal.kind == .fitness ? NancyColor.positive : NancyColor.ice
        let progress = goalProgress(goal)
        let countLabel = goalCountLabel(goal)

        return GlassSurface(cornerRadius: 20) {
            VStack(alignment: .leading, spacing: 9) {
                HStack {
                    Image(systemName: goal.kind.systemImage)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(accent)
                        .frame(width: 24, height: 24)
                        .background(accent.opacity(0.14), in: Circle())

                    Spacer()

                    goalActionPill(goal)
                }

                Text(goal.title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(NancyColor.textPrimary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(alignment: .leading, spacing: 5) {
                    Text("本周 \(countLabel)")
                        .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                        .foregroundStyle(Color.white.opacity(0.62))

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.white.opacity(0.10)).frame(height: 3)
                            Capsule()
                                .fill(LinearGradient(colors: [accent.opacity(0.55), accent], startPoint: .leading, endPoint: .trailing))
                                .frame(width: max(10, geo.size.width * progress), height: 3)
                        }
                    }
                    .frame(height: 3)
                }
            }
            .padding(13)
            .frame(maxWidth: .infinity, minHeight: 112, alignment: .topLeading)
        }
    }

    @ViewBuilder
    private func goalActionPill(_ goal: GoalItem) -> some View {
        if goal.kind == .fitness {
            Text("自动同步")
                .font(.system(size: 9.5, weight: .medium, design: .rounded))
                .foregroundStyle(NancyColor.positive)
                .padding(.horizontal, 7.5)
                .padding(.vertical, 3.5)
                .background(NancyColor.positive.opacity(0.13), in: Capsule())
        } else {
            Button {
                withAnimation(NancyMotion.quick) {
                    store.logGoalProgress(goalID: goal.id)
                }
            } label: {
                Text("+1")
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundStyle(NancyColor.ice)
                    .padding(.horizontal, 8.5)
                    .padding(.vertical, 3.5)
                    .background(NancyColor.ice.opacity(0.15), in: Capsule())
                    .overlay(Capsule().stroke(NancyColor.ice.opacity(0.28), lineWidth: 0.6))
            }
            .buttonStyle(.plain)
        }
    }

    private func goalProgress(_ goal: GoalItem) -> CGFloat {
        if let target = goal.weeklyTargetCount, target > 0 {
            return CGFloat(min(1.0, Double(goal.completedCountThisWeek) / Double(target)))
        }
        return goal.completedCountThisWeek > 0 ? 0.65 : 0.14
    }

    private func goalCountLabel(_ goal: GoalItem) -> String {
        if let target = goal.weeklyTargetCount {
            return "\(goal.completedCountThisWeek)/\(target)"
        }
        return "\(goal.completedCountThisWeek) 次"
    }

    // MARK: - 6. Evening 10-Second Gentle Wrap

    private var eveningWrapCard: some View {
        GlassSurface(cornerRadius: 20) {
            VStack(alignment: .leading, spacing: 8) {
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
                        .padding(.vertical, 4.5)
                        .background(NancyColor.ice.opacity(0.14), in: Capsule())
                        .buttonStyle(.plain)
                    }
                }

                if showEveningInput {
                    HStack(spacing: 8) {
                        TextField(
                            "",
                            text: $eveningNote,
                            prompt: Text("今天节奏还舒服吗？想把什么留给明早？")
                                .foregroundStyle(Color.white.opacity(0.42))
                        )
                        .font(NancyTypography.body)
                        .foregroundStyle(NancyColor.textPrimary)
                        .onSubmit { submitEvening() }

                        Button {
                            submitEvening()
                        } label: {
                            Image(systemName: "arrow.up")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(NancyColor.ice)
                                .frame(width: 28, height: 28)
                                .background(NancyColor.ice.opacity(0.16), in: Circle())
                        }
                        .buttonStyle(.plain)
                        .disabled(store.isWrappingEvening)
                    }
                } else {
                    Text("留下一句今晚最真实的体感，明早醒来我按这个分寸继续替你理节奏。")
                        .font(NancyTypography.micro)
                        .foregroundStyle(Color.white.opacity(0.68))
                }
            }
            .padding(14)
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
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(NancyColor.warning.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(NancyColor.warning.opacity(0.28), lineWidth: 0.7))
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

    private func durationShortText(_ start: Date, _ end: Date) -> String {
        let mins = max(1, Int((end.timeIntervalSince(start) / 60).rounded()))
        if mins >= 60 {
            let h = mins / 60
            let m = mins % 60
            return m == 0 ? "\(h)h" : "\(h)h\(m)m"
        }
        return "\(mins)分"
    }

    private func extractHHMM(_ text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 5 else { return nil }
        let candidate = String(trimmed.prefix(5))
        let parts = candidate.split(separator: ":")
        guard parts.count == 2, Int(parts[0]) != nil, Int(parts[1]) != nil else { return nil }
        return candidate
    }

    private func parseHHMM(_ text: String) -> Int? {
        guard let hhmm = extractHHMM(text) else { return nil }
        let parts = hhmm.split(separator: ":")
        guard let h = Int(parts[0]), let m = Int(parts[1]) else { return nil }
        return h * 60 + m
    }
}
