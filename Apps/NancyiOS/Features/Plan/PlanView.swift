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
            VStack(alignment: .leading, spacing: 20) {
                calendarSection
                Divider().overlay(NancyColor.hairline)
                goalsSection
                Divider().overlay(NancyColor.hairline)
                commitmentsSection
            }
            .padding(18)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    // MARK: - 1. Today's Calendar Boundaries

    private var calendarSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("今日日历")
                    .font(NancyTypography.metadata)
                    .foregroundStyle(NancyColor.iceSoft)
                Spacer()
                if store.calendarPermission == .authorized {
                    Text("\(store.calendarEvents.count) 项")
                        .font(NancyTypography.micro)
                        .foregroundStyle(NancyColor.textSecondary)
                }
            }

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
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(NancyColor.ice.opacity(0.12), in: Capsule())
                    .buttonStyle(.plain)
                }
                .padding(12)
                .background(Color.white.opacity(0.03), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            } else if store.calendarEvents.isEmpty {
                Text("今天系统日历很干净，没有固定日程。")
                    .font(NancyTypography.body)
                    .foregroundStyle(NancyColor.textSecondary)
            } else {
                VStack(spacing: 8) {
                    ForEach(store.calendarEvents) { event in
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            Text(event.isAllDay ? "全天" : formatTime(event.startDate))
                                .font(NancyTypography.metadata)
                                .foregroundStyle(NancyColor.ice)
                                .frame(width: 46, alignment: .leading)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(event.title)
                                    .font(NancyTypography.body)
                                    .foregroundStyle(NancyColor.textPrimary)
                                if let location = event.location, !location.isEmpty {
                                    Text(location)
                                        .font(NancyTypography.micro)
                                        .foregroundStyle(NancyColor.textSecondary)
                                }
                            }
                            Spacer()
                        }
                        .padding(.vertical, 6)
                    }
                }
            }
        }
    }

    // MARK: - 2. Weekly Goals & HealthKit Auto-Credit

    private var goalsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("正在推进的节奏")
                    .font(NancyTypography.metadata)
                    .foregroundStyle(NancyColor.iceSoft)
                Spacer()
                if let workouts = store.healthSnapshot?.workoutsThisWeek, !workouts.isEmpty {
                    Text("Apple 健康已同步 \(workouts.count) 次运动")
                        .font(NancyTypography.micro)
                        .foregroundStyle(NancyColor.positive)
                }
            }

            if store.profile.goals.isEmpty {
                Text("还没有放进长期目标，下面随手添一条就行。")
                    .font(NancyTypography.micro)
                    .foregroundStyle(NancyColor.textSecondary)
            } else {
                VStack(spacing: 10) {
                    ForEach(store.profile.goals) { goal in
                        HStack(spacing: 12) {
                            Image(systemName: goal.kind.systemImage)
                                .font(.system(size: 14))
                                .foregroundStyle(NancyColor.ice)
                                .frame(width: 26)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(goal.title)
                                    .font(NancyTypography.body)
                                    .foregroundStyle(NancyColor.textPrimary)

                                HStack(spacing: 6) {
                                    Text(goal.kind.displayTitle)
                                        .font(NancyTypography.micro)
                                        .foregroundStyle(NancyColor.textTertiary)
                                    if let target = goal.weeklyTargetCount {
                                        Text("· 本周 \(goal.completedCountThisWeek)/\(target)")
                                            .font(NancyTypography.micro)
                                            .foregroundStyle(NancyColor.iceSoft)
                                    } else if goal.completedCountThisWeek > 0 {
                                        Text("· 本周已推进 \(goal.completedCountThisWeek) 次")
                                            .font(NancyTypography.micro)
                                            .foregroundStyle(NancyColor.iceSoft)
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
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(NancyColor.ice.opacity(0.12), in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(12)
                        .background(Color.white.opacity(0.03), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }
            }

            HStack(spacing: 8) {
                Menu {
                    ForEach(GoalKind.allCases) { kind in
                        Button(kind.displayTitle) { newGoalKind = kind }
                    }
                } label: {
                    Text(newGoalKind.displayTitle)
                        .font(NancyTypography.micro)
                        .foregroundStyle(NancyColor.ice)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .background(NancyColor.ice.opacity(0.10), in: Capsule())
                }

                TextField(
                    "",
                    text: $newGoalText,
                    prompt: Text("新添一项长期推进或运动...")
                        .foregroundStyle(NancyColor.textTertiary)
                )
                .font(NancyTypography.body)
                .foregroundStyle(NancyColor.textPrimary)
                .onSubmit { submitGoal() }

                if !newGoalText.trimmingCharacters(in: .whitespaces).isEmpty {
                    Button {
                        submitGoal()
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .foregroundStyle(NancyColor.ice)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.top, 2)
        }
    }

    // MARK: - 3. Commitments

    private var commitmentsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("近期记着的约定")
                .font(NancyTypography.metadata)
                .foregroundStyle(NancyColor.iceSoft)

            if store.profile.commitments.isEmpty {
                Text("在「今天」随口告诉 Nancy 约了谁、哪天见，都会安静收在这里。")
                    .font(NancyTypography.micro)
                    .foregroundStyle(NancyColor.textSecondary)
            } else {
                VStack(spacing: 8) {
                    ForEach(store.profile.commitments) { item in
                        HStack(spacing: 10) {
                            Button {
                                store.toggleCommitmentResolved(id: item.id)
                            } label: {
                                Image(systemName: item.isResolved ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(item.isResolved ? NancyColor.positive : NancyColor.textSecondary)
                            }
                            .buttonStyle(.plain)

                            Text(item.title)
                                .font(NancyTypography.body)
                                .strikethrough(item.isResolved)
                                .foregroundStyle(item.isResolved ? NancyColor.textTertiary : NancyColor.textPrimary)

                            Spacer()

                            Text(item.whenHint)
                                .font(NancyTypography.micro)
                                .foregroundStyle(NancyColor.iceSoft)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                TextField(
                    "",
                    text: $newCommitmentTitle,
                    prompt: Text("记一个新约定...")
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
                .frame(width: 64)
                .onSubmit { submitCommitment() }

                if !newCommitmentTitle.trimmingCharacters(in: .whitespaces).isEmpty {
                    Button {
                        submitCommitment()
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .foregroundStyle(NancyColor.ice)
                    }
                    .buttonStyle(.plain)
                }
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
