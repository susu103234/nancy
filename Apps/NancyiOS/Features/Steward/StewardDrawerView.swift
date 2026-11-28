import NancyCore
import SwiftUI

/// Palm Beach Steward-inspired half-sheet glass drawer, preserving Nancy's
/// bubble-free conversation lanes and direct linkage to Today's cards.
struct StewardDrawerView: View {
    @Environment(NancyAppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var draft = ""
    @FocusState private var inputFocused: Bool

    private let quickSuggestions: [String] = [
        "周三晚约了老友吃火锅",
        "今天有点累，今晚不想练了",
        "把产品推进挪到下午 4 点",
    ]

    var body: some View {
        VStack(spacing: 0) {
            // Drawer Header
            HStack(spacing: 10) {
                PresenceOrb(state: store.presenceState, diameter: 12, showsHitPadding: false)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        NancyBrandWordmark(fontSize: 15, baseOpacity: 0.92)
                        Text("· 随口聊聊")
                            .font(NancyTypography.metadata)
                            .foregroundStyle(NancyColor.iceSoft)
                    }
                    Text("记约定、调日程，或告诉我今天的状态")
                        .font(NancyTypography.micro)
                        .foregroundStyle(NancyColor.textSecondary)
                }

                Spacer()

                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(NancyColor.textSecondary)
                        .frame(width: 30, height: 30)
                        .background(Color.white.opacity(0.06), in: Circle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .padding(.bottom, 12)

            Rectangle()
                .fill(NancyColor.hairline)
                .frame(height: 0.7)
                .padding(.horizontal, 18)

            // Bubble-Free Conversation Lanes
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        if store.chatTurns.isEmpty {
                            nancyLane(
                                text: "我在呢\(store.profile.name.isEmpty ? "" : "，\(store.profile.name)")。临时约了人、今晚想偷个懒，或者想挪一下推进时间，随口告诉我一句就行。",
                                commitment: nil,
                                memory: nil,
                                action: nil
                            )
                        } else {
                            ForEach(store.chatTurns) { turn in
                                if turn.role == .user {
                                    HStack {
                                        Spacer(minLength: 52)
                                        Text(turn.text)
                                            .font(NancyTypography.body)
                                            .foregroundStyle(NancyColor.textSecondary)
                                            .multilineTextAlignment(.trailing)
                                    }
                                } else {
                                    nancyLane(
                                        text: turn.text,
                                        commitment: turn.capturedCommitment,
                                        memory: turn.capturedMemory,
                                        action: turn.proposedAction
                                    )
                                }
                            }
                        }

                        if store.isSendingMessage {
                            HStack(spacing: 8) {
                                ProgressView()
                                    .tint(NancyColor.ice)
                                    .scaleEffect(0.8)
                                Text("Nancy 正在理顺...")
                                    .font(NancyTypography.micro)
                                    .foregroundStyle(NancyColor.textSecondary)
                            }
                            .padding(.leading, 12)
                        }

                        Color.clear
                            .frame(height: 8)
                            .id("steward.bottom")
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                }
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: store.chatTurns.count) {
                    withAnimation(NancyMotion.quick) {
                        proxy.scrollTo("steward.bottom", anchor: .bottom)
                    }
                }
            }

            // Quick Suggestion Pills
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(quickSuggestions, id: \.self) { chip in
                        Button {
                            send(chip)
                        } label: {
                            Text("+ \(chip)")
                                .font(NancyTypography.micro)
                                .foregroundStyle(NancyColor.ice.opacity(0.90))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(NancyColor.ice.opacity(0.08), in: Capsule())
                                .overlay(
                                    Capsule().stroke(NancyColor.ice.opacity(0.22), lineWidth: 0.7)
                                )
                        }
                        .buttonStyle(.plain)
                        .disabled(store.isSendingMessage)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 8)
            }

            // Glowing Input Capsule
            HStack(spacing: 10) {
                TextField(
                    "",
                    text: $draft,
                    prompt: Text("说点什么…")
                        .foregroundStyle(NancyColor.textTertiary),
                    axis: .vertical
                )
                .font(NancyTypography.body)
                .foregroundStyle(NancyColor.textPrimary)
                .lineLimit(1...4)
                .focused($inputFocused)
                .onSubmit { sendDraft() }

                Button {
                    sendDraft()
                } label: {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(
                            draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                ? NancyColor.ice.opacity(0.35)
                                : NancyColor.ice
                        )
                        .frame(width: 32, height: 32)
                        .background(NancyColor.ice.opacity(0.14), in: Circle())
                }
                .buttonStyle(.plain)
                .disabled(
                    draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        || store.isSendingMessage
                )
            }
            .padding(.leading, 16)
            .padding(.trailing, 8)
            .padding(.vertical, 7)
            .background(NancyColor.canvas.opacity(0.85), in: Capsule())
            .overlay(Capsule().stroke(NancyColor.ice.opacity(0.24), lineWidth: 0.8))
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
    }

    private func nancyLane(
        text: String,
        commitment: CommitmentItem?,
        memory: String?,
        action: ProposedCalendarAction?
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                RoundedRectangle(cornerRadius: 1)
                    .fill(NancyColor.ice.opacity(0.65))
                    .frame(width: 1.8)
                    .padding(.vertical, 3)

                Text(text)
                    .font(NancyTypography.body)
                    .lineSpacing(5)
                    .foregroundStyle(NancyColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.trailing, 20)

            if let commitment {
                inlineBadge(icon: "bookmark", text: "已记进约定 · \(commitment.title)（\(commitment.whenHint)）")
            }

            if let memory {
                inlineBadge(icon: "sparkles", text: "Nancy 已记住 · \(memory)")
            }

            if let action {
                inlineActionCard(action)
                    .padding(.leading, 12)
            }
        }
    }

    private func inlineBadge(icon: String, text: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .medium))
            Text(text)
                .font(NancyTypography.micro)
        }
        .foregroundStyle(NancyColor.ice)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(NancyColor.ice.opacity(0.10), in: Capsule())
        .padding(.leading, 12)
    }

    private func inlineActionCard(_ proposal: ProposedCalendarAction) -> some View {
        let receipt = store.receipt(for: proposal.id)
        let isExecuting = store.executingProposalID == proposal.id

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(proposal.eventTitle)
                    .font(NancyTypography.judgement)
                    .foregroundStyle(NancyColor.textPrimary)
                Spacer()
                Text(formatTimeRange(proposal.startDate, proposal.endDate))
                    .font(NancyTypography.micro)
                    .foregroundStyle(NancyColor.ice)
            }

            if let receipt, receipt.status == .executed {
                HStack {
                    Label("已写入系统日历", systemImage: "checkmark.circle.fill")
                        .font(NancyTypography.micro)
                        .foregroundStyle(NancyColor.positive)
                    Spacer()
                    Button("撤销") {
                        Task { await store.undoReceipt(receipt) }
                    }
                    .font(NancyTypography.micro)
                    .foregroundStyle(NancyColor.textSecondary)
                    .buttonStyle(.plain)
                }
            } else {
                Button {
                    Task { await store.executeProposal(proposal) }
                } label: {
                    HStack(spacing: 6) {
                        if isExecuting {
                            ProgressView().tint(NancyColor.ice).scaleEffect(0.75)
                        }
                        Text(isExecuting ? "正在写入..." : "确认 · \(proposal.actionTitle) ↗")
                            .font(NancyTypography.micro)
                            .foregroundStyle(NancyColor.textPrimary)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(NancyColor.ice.opacity(0.16), in: Capsule())
                    .overlay(Capsule().stroke(NancyColor.ice.opacity(0.36), lineWidth: 0.7))
                }
                .buttonStyle(.plain)
                .disabled(isExecuting)
            }
        }
        .padding(12)
        .background(NancyColor.focalTop.opacity(0.55), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(NancyColor.focalHairline, lineWidth: 0.75)
        )
    }

    private func sendDraft() {
        let text = draft
        draft = ""
        inputFocused = false
        send(text)
    }

    private func send(_ text: String) {
        Task { await store.sendMessage(text) }
    }

    private func formatTimeRange(_ start: Date, _ end: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return "\(f.string(from: start))–\(f.string(from: end))"
    }
}
