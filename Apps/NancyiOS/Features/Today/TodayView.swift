import NancyCore
import SwiftUI

struct TodayView: View {
    @Environment(NancyAppStore.self) private var store
    @State private var draftMessage = ""
    @State private var eveningNote = ""
    @State private var showEveningComposer = false
    @FocusState private var isComposerFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            if let banner = store.statusBanner {
                statusBannerView(banner)
            }

            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        briefSection

                        if store.shouldShowEveningWrap {
                            eveningWrapSection
                        }

                        if !store.chatTurns.isEmpty {
                            Divider().overlay(NancyColor.hairline)
                            conversationSection
                        }

                        Color.clear
                            .frame(height: 6)
                            .id("today.bottom")
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 18)
                    .padding(.bottom, 12)
                }
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: store.chatTurns.count) {
                    withAnimation(NancyMotion.quick) {
                        proxy.scrollTo("today.bottom", anchor: .bottom)
                    }
                }
            }

            Rectangle()
                .fill(NancyColor.hairline)
                .frame(height: 0.7)
                .padding(.horizontal, 16)

            composerBar
        }
    }

    // MARK: - Brief Section

    @ViewBuilder
    private var briefSection: some View {
        if let brief = store.dailyBrief {
            let animate = store.shouldAnimateBrief(brief)

            VStack(alignment: .leading, spacing: 12) {
                NancyTextReveal(
                    text: brief.greeting,
                    font: NancyTypography.greeting,
                    color: NancyColor.textPrimary,
                    characterInterval: .milliseconds(22),
                    animates: animate
                )

                NancyTextReveal(
                    text: brief.headline,
                    font: NancyTypography.judgement,
                    color: NancyColor.ice,
                    initialDelay: animate ? .milliseconds(260) : .zero,
                    characterInterval: .milliseconds(18),
                    animates: animate
                )

                Text(brief.body)
                    .font(NancyTypography.body)
                    .lineSpacing(5)
                    .foregroundStyle(NancyColor.textPrimary.opacity(0.86))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 2)

                if !brief.evidenceChips.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(brief.evidenceChips, id: \.self) { chip in
                                HStack(spacing: 5) {
                                    Circle()
                                        .fill(NancyColor.ice.opacity(0.75))
                                        .frame(width: 4, height: 4)
                                    Text(chip)
                                        .font(NancyTypography.micro)
                                        .foregroundStyle(NancyColor.textSecondary)
                                }
                            }
                        }
                    }
                    .padding(.top, 2)
                }

                if let action = brief.proposedAction {
                    actionProposalCard(action)
                        .padding(.top, 4)
                }
            }
            .onAppear {
                if animate {
                    store.markBriefAnimated(brief)
                }
            }
        } else if store.isRefreshingBrief {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    ProgressView()
                        .tint(NancyColor.ice)
                    Text("Nancy 正在看今天的日程和状态...")
                        .font(NancyTypography.body)
                        .foregroundStyle(NancyColor.textSecondary)
                }
            }
            .padding(.vertical, 20)
        } else {
            VStack(alignment: .leading, spacing: 10) {
                Text("今天已经准备好了。")
                    .font(NancyTypography.greeting)
                    .foregroundStyle(NancyColor.textPrimary)
                Button("生成今日判断") {
                    Task { await store.generateDailyBrief(force: true) }
                }
                .font(NancyTypography.action)
                .foregroundStyle(NancyColor.ice)
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Confirmable Calendar Action Card

    private func actionProposalCard(_ proposal: ProposedCalendarAction) -> some View {
        let existingReceipt = store.receipt(for: proposal.id)
        let isExecuting = store.executingProposalID == proposal.id

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(proposal.eventTitle)
                    .font(NancyTypography.judgement)
                    .foregroundStyle(NancyColor.textPrimary)
                Spacer()
                Text(formatTimeRange(start: proposal.startDate, end: proposal.endDate))
                    .font(NancyTypography.micro)
                    .foregroundStyle(NancyColor.ice)
            }

            Text(proposal.rationale)
                .font(NancyTypography.micro)
                .foregroundStyle(NancyColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            if let receipt = existingReceipt, receipt.status == .executed {
                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 13))
                            .foregroundStyle(NancyColor.positive)
                        Text("已写入系统日历")
                            .font(NancyTypography.metadata)
                            .foregroundStyle(NancyColor.positive)
                    }

                    Spacer()

                    Button("撤销") {
                        Task { await store.undoReceipt(receipt) }
                    }
                    .font(NancyTypography.metadata)
                    .foregroundStyle(NancyColor.textSecondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.white.opacity(0.06), in: Capsule())
                    .buttonStyle(.plain)
                }
            } else {
                Button {
                    Task { await store.executeProposal(proposal) }
                } label: {
                    HStack {
                        if isExecuting {
                            ProgressView()
                                .tint(NancyColor.ice)
                                .scaleEffect(0.85)
                        }
                        Text(isExecuting ? "正在写入日历..." : "确认 · \(proposal.actionTitle)")
                            .font(NancyTypography.action)
                            .foregroundStyle(NancyColor.textPrimary)
                        Spacer()
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(NancyColor.ice)
                            .frame(width: 26, height: 26)
                            .background(NancyColor.ice.opacity(0.12), in: Circle())
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Color.white.opacity(0.04), in: Capsule())
                    .overlay(Capsule().stroke(NancyColor.ice.opacity(0.26), lineWidth: 0.8))
                }
                .buttonStyle(.plain)
                .disabled(isExecuting)
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.032), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(NancyColor.hairline, lineWidth: 0.7)
        )
    }

    // MARK: - Evening Wrap (10s Gentle Close)

    private var eveningWrapSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("今晚 10 秒收个尾")
                    .font(NancyTypography.metadata)
                    .foregroundStyle(NancyColor.iceSoft)
                Spacer()
                if !showEveningComposer {
                    Button("说一句") {
                        withAnimation(NancyMotion.quick) {
                            showEveningComposer = true
                        }
                    }
                    .font(NancyTypography.micro)
                    .foregroundStyle(NancyColor.ice)
                    .buttonStyle(.plain)
                }
            }

            if showEveningComposer {
                HStack(spacing: 8) {
                    TextField(
                        "",
                        text: $eveningNote,
                        prompt: Text("今天节奏还舒服吗？想把什么留到明天？")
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
                    }
                    .buttonStyle(.plain)
                    .disabled(store.isWrappingEvening)
                }
            } else {
                Text("记下今天的一点体感，明早我就能把节奏调得更顺手。")
                    .font(NancyTypography.micro)
                    .foregroundStyle(NancyColor.textSecondary)
            }
        }
        .padding(13)
        .background(Color.white.opacity(0.028), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(NancyColor.hairline, lineWidth: 0.7)
        )
    }

    // MARK: - Bubble-Free Conversation Lanes

    private var conversationSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(store.chatTurns) { turn in
                if turn.role == .user {
                    HStack {
                        Spacer(minLength: 48)
                        Text(turn.text)
                            .font(NancyTypography.body)
                            .foregroundStyle(NancyColor.textSecondary)
                            .multilineTextAlignment(.trailing)
                    }
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(alignment: .top, spacing: 10) {
                            RoundedRectangle(cornerRadius: 1)
                                .fill(NancyColor.ice.opacity(0.55))
                                .frame(width: 1.6)
                                .padding(.vertical, 3)

                            Text(turn.text)
                                .font(NancyTypography.body)
                                .lineSpacing(4)
                                .foregroundStyle(NancyColor.textPrimary.opacity(0.92))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.trailing, 24)

                        if let commitment = turn.capturedCommitment {
                            inlineTag(icon: "bookmark", text: "已记进约定 · \(commitment.title)（\(commitment.whenHint)）")
                        }

                        if let memory = turn.capturedMemory {
                            inlineTag(icon: "sparkles", text: "Nancy 已记住 · \(memory)")
                        }

                        if let action = turn.proposedAction {
                            actionProposalCard(action)
                        }
                    }
                }
            }

            if store.isSendingMessage {
                HStack(spacing: 8) {
                    ProgressView()
                        .tint(NancyColor.ice)
                        .scaleEffect(0.8)
                    Text("Nancy 正在想...")
                        .font(NancyTypography.micro)
                        .foregroundStyle(NancyColor.textSecondary)
                }
            }
        }
    }

    private func inlineTag(icon: String, text: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .medium))
            Text(text)
                .font(NancyTypography.micro)
        }
        .foregroundStyle(NancyColor.iceSoft)
        .padding(.leading, 12)
    }

    // MARK: - Composer Bar

    private var composerBar: some View {
        HStack(spacing: 10) {
            TextField(
                "",
                text: $draftMessage,
                prompt: Text("随口说一句，比如：周三晚和老友吃饭")
                    .foregroundStyle(NancyColor.textTertiary),
                axis: .vertical
            )
            .font(NancyTypography.body)
            .foregroundStyle(NancyColor.textPrimary)
            .lineLimit(1...4)
            .focused($isComposerFocused)
            .onSubmit { sendDraft() }

            Button {
                sendDraft()
            } label: {
                Image(systemName: "arrow.up")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(
                        draftMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                            ? NancyColor.ice.opacity(0.35)
                            : NancyColor.ice
                    )
                    .frame(width: 34, height: 34)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .disabled(
                draftMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    || store.isSendingMessage
            )
            .accessibilityLabel("发送")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private func statusBannerView(_ text: String) -> some View {
        HStack(spacing: 8) {
            Text(text)
                .font(NancyTypography.micro)
                .foregroundStyle(NancyColor.warning)
                .lineLimit(2)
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
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(NancyColor.warning.opacity(0.08))
    }

    // MARK: - Actions

    private func sendDraft() {
        let message = draftMessage
        draftMessage = ""
        isComposerFocused = false
        Task { await store.sendMessage(message) }
    }

    private func submitEvening() {
        let note = eveningNote
        eveningNote = ""
        showEveningComposer = false
        Task { await store.submitEveningWrap(note) }
    }

    private func formatTimeRange(start: Date, end: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return "\(f.string(from: start))–\(f.string(from: end))"
    }
}
