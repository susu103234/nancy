import NancyCore
import SwiftUI

struct PlanView: View {
    @Environment(NancyAppStore.self) private var store
    @State private var newGoalText = ""
    @State private var newGoalKind: GoalKind = .project
    @State private var newCommitmentTitle = ""
    @State private var newCommitmentWhen = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("WEEKLY TIDE")
                        .font(NancyTypography.micro)
                        .tracking(2.0)
                        .foregroundStyle(NancyColor.iceSoft)
                    Text("本周节奏")
                        .font(NancyTypography.editorialHero)
                        .foregroundStyle(NancyColor.textPrimary)
                        .shadow(color: NancyColor.canvas.opacity(0.7), radius: 12, y: 2)
                    Text("不计连击、不亮红叉，只看你真正在乎的事有没有在温和推进。")
                        .font(NancyTypography.metadata)
                        .foregroundStyle(NancyColor.textSecondary)
                }
                .padding(.top, 14)

                goalsSection
                commitmentsSection
                calendarSection
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 118)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
    }

    // MARK: - 1. Weekly Goals

    private var goalsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("长期目标")
                    .font(NancyTypography.editorialSection)
                    .foregroundStyle(NancyColor.textPrimary)
                Spacer()
                if let workouts = store.healthSnapshot?.workoutsThisWeek, !workouts.isEmpty {
                    Text("Apple 健康已同步 \(workouts.count) 次")
                        .font(NancyTypography.micro)
                        .foregroundStyle(NancyColor.positive)
                }
            }

            if store.profile.goals.isEmpty {
                GlassSurface(cornerRadius: 20) {
                    Text("还没有放进长期目标，下面随手添一条就行。")
                        .font(NancyTypography.metadata)
                        .foregroundStyle(NancyColor.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                }
            } else {
                VStack(spacing: 10) {
                    ForEach(store.profile.goals) { goal in
                        GlassSurface(cornerRadius: 20) {
                            HStack(spacing: 12) {
                                Image(systemName: goal.kind.systemImage)
                                    .font(.system(size: 14))
                                    .foregroundStyle(goal.kind == .fitness ? NancyColor.positive : NancyColor.ice)
                                    .frame(width: 28, height: 28)
                                    .background(
                                        (goal.kind == .fitness ? NancyColor.positive : NancyColor.ice).opacity(0.12),
                                        in: Circle()
                                    )

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(goal.title)
                                        .font(NancyTypography.body)
                                        .foregroundStyle(NancyColor.textPrimary)
                                    HStack(spacing: 6) {
                                        Text(goal.kind.displayTitle)
                                            .font(NancyTypography.micro)
                                            .foregroundStyle(NancyColor.textTertiary)
                                        if let target = goal.weeklyTargetCount {
                                            Text("· 本周 \(goal.completedCountThisWeek) / \(target)")
                                                .font(NancyTypography.micro)
                                                .foregroundStyle(NancyColor.ice)
                                        } else if goal.completedCountThisWeek > 0 {
                                            Text("· 本周已推进 \(goal.completedCountThisWeek) 次")
                                                .font(NancyTypography.micro)
                                                .foregroundStyle(NancyColor.ice)
                                        }
                                    }
                                }

                                Spacer()

                                Button {
                                    store.logGoalProgress(goalID: goal.id)
                                } label: {
                                    Text("+1")
                                        .font(NancyTypography.micro)
                                        .foregroundStyle(NancyColor.ice)
                                        .padding(.horizontal, 11)
                                        .padding(.vertical, 6)
                                        .background(NancyColor.ice.opacity(0.14), in: Capsule())
                                }
                                .buttonStyle(.plain)

                                Button {
                                    store.removeGoal(id: goal.id)
                                } label: {
                                    Image(systemName: "xmark")
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundStyle(NancyColor.textTertiary)
                                        .frame(width: 24, height: 24)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(14)
                        }
                    }
                }
            }

            // Quick Add Goal Bar
            GlassSurface(cornerRadius: 18) {
                HStack(spacing: 8) {
                    Menu {
                        ForEach(GoalKind.allCases) { kind in
                            Button(kind.displayTitle) { newGoalKind = kind }
                        }
                    } label: {
                        Text(newGoalKind.displayTitle)
                            .font(NancyTypography.micro)
                            .foregroundStyle(NancyColor.ice)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 6)
                            .background(NancyColor.ice.opacity(0.12), in: Capsule())
                    }

                    TextField(
                        "",
                        text: $newGoalText,
                        prompt: Text("新添一项长期推进或运动…")
                            .foregroundStyle(NancyColor.textTertiary)
                    )
                    .font(NancyTypography.body)
                    .foregroundStyle(NancyColor.textPrimary)
                    .onSubmit { submitGoal() }

                    if !newGoalText.trimmingCharacters(in: .whitespaces).isEmpty {
                        Button { submitGoal() } label: {
                            Image(systemName: "plus.circle.fill")
                                .foregroundStyle(NancyColor.ice)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
            }
        }
    }

    // MARK: - 2. Commitments

    private var commitmentsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("口头约定")
                .font(NancyTypography.editorialSection)
                .foregroundStyle(NancyColor.textPrimary)

            GlassSurface(cornerRadius: 20) {
                VStack(alignment: .leading, spacing: 12) {
                    if store.profile.commitments.isEmpty {
                        Text("在「问 Nancy」里随口说约了谁、哪天见，都会安静收在这里。")
                            .font(NancyTypography.micro)
                            .foregroundStyle(NancyColor.textSecondary)
                    } else {
                        ForEach(store.profile.commitments) { item in
                            HStack(spacing: 10) {
                                Button {
                                    store.toggleCommitmentResolved(id: item.id)
                                } label: {
                                    Image(systemName: item.isResolved ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(item.isResolved ? NancyColor.positive : NancyColor.iceSoft)
                                }
                                .buttonStyle(.plain)

                                Text(item.title)
                                    .font(NancyTypography.body)
                                    .strikethrough(item.isResolved)
                                    .foregroundStyle(item.isResolved ? NancyColor.textTertiary : NancyColor.textPrimary)

                                Spacer()

                                Text(item.whenHint)
                                    .font(NancyTypography.editorialTime)
                                    .foregroundStyle(NancyColor.ice)
                            }
                        }
                    }

                    Divider().overlay(NancyColor.hairline)

                    HStack(spacing: 8) {
                        TextField(
                            "",
                            text: $newCommitmentTitle,
                            prompt: Text("记一个新约定…")
                                .foregroundStyle(NancyColor.textTertiary)
                        )
                        .font(NancyTypography.body)
                        .foregroundStyle(NancyColor.textPrimary)

                        TextField(
                            "",
                            text: $newCommitmentWhen,
                            prompt: Text("时间")
                                .foregroundStyle(NancyColor.textTertiary)
                        )
                        .font(NancyTypography.body)
                        .foregroundStyle(NancyColor.ice)
                        .frame(width: 62)
                        .onSubmit { submitCommitment() }

                        if !newCommitmentTitle.trimmingCharacters(in: .whitespaces).isEmpty {
                            Button { submitCommitment() } label: {
                                Image(systemName: "plus.circle.fill")
                                    .foregroundStyle(NancyColor.ice)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(16)
            }
        }
    }

    // MARK: - 3. Today's Real Calendar

    private var calendarSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("今日系统日历")
                    .font(NancyTypography.editorialSection)
                    .foregroundStyle(NancyColor.textPrimary)
                Spacer()
                if store.calendarPermission == .authorized {
                    Text("\(store.calendarEvents.count) 项")
                        .font(NancyTypography.micro)
                        .foregroundStyle(NancyColor.textSecondary)
                }
            }

            GlassSurface(cornerRadius: 20) {
                VStack(alignment: .leading, spacing: 10) {
                    if store.calendarPermission != .authorized {
                        HStack {
                            Text("连接系统日历后，今天的固定安排会自动出现在这里。")
                                .font(NancyTypography.micro)
                                .foregroundStyle(NancyColor.textSecondary)
                            Spacer()
                            Button("连接") {
                                Task { await store.connectCalendar() }
                            }
                            .font(NancyTypography.micro)
                            .foregroundStyle(NancyColor.ice)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(NancyColor.ice.opacity(0.14), in: Capsule())
                            .buttonStyle(.plain)
                        }
                    } else if store.calendarEvents.isEmpty {
                        Text("今天系统日历很干净，没有固定日程。")
                            .font(NancyTypography.metadata)
                            .foregroundStyle(NancyColor.textSecondary)
                    } else {
                        ForEach(store.calendarEvents) { ev in
                            HStack(alignment: .firstTextBaseline, spacing: 12) {
                                Text(ev.isAllDay ? "全天" : formatTime(ev.startDate))
                                    .font(NancyTypography.editorialTime)
                                    .foregroundStyle(NancyColor.ice)
                                    .frame(width: 44, alignment: .leading)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(ev.title)
                                        .font(NancyTypography.body)
                                        .foregroundStyle(NancyColor.textPrimary)
                                    if let loc = ev.location, !loc.isEmpty {
                                        Text(loc)
                                            .font(NancyTypography.micro)
                                            .foregroundStyle(NancyColor.textSecondary)
                                    }
                                }
                                Spacer()
                            }
                        }
                    }
                }
                .padding(16)
            }
        }
    }

    private func submitGoal() {
        store.addGoal(
            title: newGoalText,
            kind: newGoalKind,
            weeklyTarget: newGoalKind == .fitness ? 3 : nil
        )
        newGoalText = ""
    }

    private func submitCommitment() {
        store.addCommitment(title: newCommitmentTitle, whenHint: newCommitmentWhen)
        newCommitmentTitle = ""
        newCommitmentWhen = ""
    }

    private func formatTime(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f.string(from: date)
    }
}
