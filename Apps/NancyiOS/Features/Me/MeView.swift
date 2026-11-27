import NancyCore
import SwiftUI

/// First-class "我的 Nancy" tab combining Robin-inspired Personality & Attention
/// tuning with full Memory transparency, real Apple data sources, receipts, and
/// Keychain-secured SiliconFlow brain settings.
struct MeView: View {
    @Environment(NancyAppStore.self) private var store
    @State private var nameDraft = ""
    @State private var apiKeyDraft = ""
    @State private var baseURLDraft = ""
    @State private var modelDraft = SiliconFlowConfiguration.defaultModel
    @State private var showWipeConfirmation = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("MY NANCY")
                        .font(NancyTypography.micro)
                        .tracking(2.0)
                        .foregroundStyle(NancyColor.iceSoft)
                    Text("我的 Nancy")
                        .font(NancyTypography.editorialHero)
                        .foregroundStyle(NancyColor.textPrimary)
                        .shadow(color: NancyColor.canvas.opacity(0.7), radius: 12, y: 2)
                    Text("她的说话分寸、打扰频率与记住的每一件事，都完全透明可控。")
                        .font(NancyTypography.metadata)
                        .foregroundStyle(NancyColor.textSecondary)
                }
                .padding(.top, 14)

                personalitySection
                attentionSection
                memorySection
                dataSourcesSection
                receiptsSection
                aiBrainSection
                resetSection
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 118)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .onAppear {
            nameDraft = store.profile.name
            apiKeyDraft = store.llmConfig.apiKey
            baseURLDraft = store.llmConfig.baseURL
            modelDraft = store.llmConfig.model
        }
        .confirmationDialog(
            "清除全部本地档案、记忆与对话记录？",
            isPresented: $showWipeConfirmation,
            titleVisibility: .visible
        ) {
            Button("确认清除", role: .destructive) {
                store.wipeAllLocalData()
            }
            Button("取消", role: .cancel) {}
        }
    }

    // MARK: - 1. Personality Tuning

    private var personalitySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("相处分寸 · Personality")
                .font(NancyTypography.metadata)
                .foregroundStyle(NancyColor.textPrimary)

            HStack(spacing: 6) {
                ForEach(NancyPersonality.allCases) { option in
                    let selected = store.profile.personality == option
                    Button {
                        withAnimation(NancyMotion.quick) {
                            store.updatePersonality(option)
                        }
                    } label: {
                        Text(option.displayTitle)
                            .font(NancyTypography.metadata)
                            .foregroundStyle(selected ? NancyColor.textPrimary : NancyColor.textSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(
                                selected ? NancyColor.ice.opacity(0.18) : Color.clear,
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(selected ? NancyColor.ice.opacity(0.36) : Color.clear, lineWidth: 0.8)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(NancyColor.hairline, lineWidth: 0.7))

            GlassSurface(cornerRadius: 18) {
                Text("“\(store.profile.personality.sampleQuote)”")
                    .font(NancyTypography.metadata)
                    .lineSpacing(4)
                    .foregroundStyle(NancyColor.textBody)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
            }
        }
    }

    // MARK: - 2. Attention Level

    private var attentionSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("打扰频率 · Attention")
                .font(NancyTypography.metadata)
                .foregroundStyle(NancyColor.textPrimary)

            HStack(spacing: 6) {
                ForEach(NancyAttentionLevel.allCases) { level in
                    let selected = store.profile.attentionLevel == level
                    Button {
                        withAnimation(NancyMotion.quick) {
                            store.updateAttentionLevel(level)
                        }
                    } label: {
                        Text(level.displayTitle)
                            .font(NancyTypography.metadata)
                            .foregroundStyle(selected ? NancyColor.textPrimary : NancyColor.textSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(
                                selected ? NancyColor.ice.opacity(0.18) : Color.clear,
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(selected ? NancyColor.ice.opacity(0.36) : Color.clear, lineWidth: 0.8)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(NancyColor.hairline, lineWidth: 0.7))

            Text(store.profile.attentionLevel.description)
                .font(NancyTypography.micro)
                .foregroundStyle(NancyColor.textSecondary)
                .padding(.horizontal, 4)
        }
    }

    // MARK: - 3. Transparent Memory Ledger

    private var memorySection: some View {
        GlassSurface(cornerRadius: 22) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Nancy 记得的事")
                    .font(NancyTypography.metadata)
                    .foregroundStyle(NancyColor.iceSoft)

                HStack {
                    Text("称呼")
                        .font(NancyTypography.body)
                        .foregroundStyle(NancyColor.textSecondary)
                    Spacer()
                    TextField("怎么称呼你", text: $nameDraft)
                        .font(NancyTypography.body)
                        .foregroundStyle(NancyColor.textPrimary)
                        .multilineTextAlignment(.trailing)
                        .onSubmit { store.updateUserName(nameDraft) }
                }

                Divider().overlay(NancyColor.hairline)

                if store.memories.isEmpty {
                    Text("随着日常聊天和晚间收尾，Nancy 记住的偏好和节奏规律都会透明列在这里，你可以随时忘记。")
                        .font(NancyTypography.micro)
                        .foregroundStyle(NancyColor.textSecondary)
                } else {
                    ForEach(store.memories) { memory in
                        HStack(alignment: .top, spacing: 10) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(memory.content)
                                    .font(NancyTypography.body)
                                    .foregroundStyle(NancyColor.textPrimary)
                                Text(memory.category.displayTitle)
                                    .font(NancyTypography.micro)
                                    .foregroundStyle(NancyColor.textTertiary)
                            }
                            Spacer()
                            Button("忘记") {
                                store.removeMemory(id: memory.id)
                            }
                            .font(NancyTypography.micro)
                            .foregroundStyle(NancyColor.iceSoft)
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(16)
        }
    }

    // MARK: - 4. Real Data Sources

    private var dataSourcesSection: some View {
        GlassSurface(cornerRadius: 22) {
            VStack(alignment: .leading, spacing: 12) {
                Text("真实生活信号")
                    .font(NancyTypography.metadata)
                    .foregroundStyle(NancyColor.iceSoft)

                sourceRow(title: "系统日历", state: store.calendarPermission) {
                    Task { await store.connectCalendar() }
                }
                Divider().overlay(NancyColor.hairline)
                sourceRow(title: "Apple 健康（睡眠 & 运动）", state: store.healthPermission) {
                    Task { await store.connectHealth() }
                }
                Divider().overlay(NancyColor.hairline)
                sourceRow(title: "当地实时天气", state: store.weatherPermission) {
                    Task { await store.connectWeather() }
                }
            }
            .padding(16)
        }
    }

    private func sourceRow(
        title: String,
        state: PermissionState,
        action: @escaping () -> Void
    ) -> some View {
        HStack {
            Text(title)
                .font(NancyTypography.body)
                .foregroundStyle(NancyColor.textPrimary)
            Spacer()
            switch state {
            case .authorized:
                Text("● 已连接")
                    .font(NancyTypography.micro)
                    .foregroundStyle(NancyColor.positive)
            case .unavailable:
                Text("当前设备不可用")
                    .font(NancyTypography.micro)
                    .foregroundStyle(NancyColor.textTertiary)
            case .denied, .writeOnly:
                Text("需在系统设置开启")
                    .font(NancyTypography.micro)
                    .foregroundStyle(NancyColor.warning)
            case .notDetermined:
                Button("连接", action: action)
                    .font(NancyTypography.micro)
                    .foregroundStyle(NancyColor.ice)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(NancyColor.ice.opacity(0.12), in: Capsule())
                    .buttonStyle(.plain)
            }
        }
    }

    // MARK: - 5. Calendar Action Receipts & Undo

    private var receiptsSection: some View {
        GlassSurface(cornerRadius: 22) {
            VStack(alignment: .leading, spacing: 12) {
                Text("日历写入回执")
                    .font(NancyTypography.metadata)
                    .foregroundStyle(NancyColor.iceSoft)

                if store.receipts.isEmpty {
                    Text("尚未写入任何系统日历事件。所有写入都会保留回执并支持一键撤销。")
                        .font(NancyTypography.micro)
                        .foregroundStyle(NancyColor.textSecondary)
                } else {
                    ForEach(store.receipts) { receipt in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(receipt.eventTitle)
                                    .font(NancyTypography.body)
                                    .foregroundStyle(
                                        receipt.status == .undone
                                            ? NancyColor.textTertiary
                                            : NancyColor.textPrimary
                                    )
                                Text(receipt.status == .undone ? "已撤销" : "已写入系统日历")
                                    .font(NancyTypography.micro)
                                    .foregroundStyle(
                                        receipt.status == .undone
                                            ? NancyColor.textTertiary
                                            : NancyColor.positive
                                    )
                            }
                            Spacer()
                            if receipt.status == .executed {
                                Button("撤销") {
                                    Task { await store.undoReceipt(receipt) }
                                }
                                .font(NancyTypography.micro)
                                .foregroundStyle(NancyColor.ice)
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
    }

    // MARK: - 6. SiliconFlow AI Brain Config

    private var aiBrainSection: some View {
        GlassSurface(cornerRadius: 22) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("AI 大脑 · 硅基流动")
                        .font(NancyTypography.metadata)
                        .foregroundStyle(NancyColor.iceSoft)
                    Spacer()
                    if store.hasAPIKey {
                        Text("● LIVE")
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .foregroundStyle(NancyColor.positive)
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("API Key（安全保存在系统钥匙串）")
                        .font(NancyTypography.micro)
                        .foregroundStyle(NancyColor.textSecondary)
                    SecureField(
                        "",
                        text: $apiKeyDraft,
                        prompt: Text("粘贴 sk-... 硅基流动 Key")
                            .foregroundStyle(NancyColor.textTertiary)
                    )
                    .font(NancyTypography.body)
                    .foregroundStyle(NancyColor.textPrimary)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding(10)
                    .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 10))
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("模型")
                        .font(NancyTypography.micro)
                        .foregroundStyle(NancyColor.textSecondary)
                    Menu {
                        ForEach(SiliconFlowConfiguration.recommendedModels, id: \.self) { model in
                            Button(model) {
                                modelDraft = model
                                saveAIConfig()
                            }
                        }
                    } label: {
                        HStack {
                            Text(modelDraft)
                                .font(NancyTypography.metadata)
                                .foregroundStyle(NancyColor.textPrimary)
                            Spacer()
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.system(size: 11))
                                .foregroundStyle(NancyColor.textSecondary)
                        }
                        .padding(10)
                        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 10))
                    }
                }

                HStack {
                    Button {
                        saveAIConfig()
                        Task { await store.testAPIConnection() }
                    } label: {
                        HStack(spacing: 6) {
                            if store.isTestingConnection {
                                ProgressView().tint(NancyColor.ice).scaleEffect(0.75)
                            }
                            Text(store.isTestingConnection ? "测试中..." : "测试连接")
                                .font(NancyTypography.metadata)
                                .foregroundStyle(NancyColor.ice)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(NancyColor.ice.opacity(0.14), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(store.isTestingConnection)

                    Spacer()

                    Button("保存配置") {
                        saveAIConfig()
                    }
                    .font(NancyTypography.metadata)
                    .foregroundStyle(NancyColor.textSecondary)
                    .buttonStyle(.plain)
                }

                if let result = store.connectionTestResult {
                    Text(result)
                        .font(NancyTypography.micro)
                        .foregroundStyle(result.hasPrefix("连接成功") ? NancyColor.positive : NancyColor.warning)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(16)
        }
    }

    // MARK: - 7. Reset

    private var resetSection: some View {
        GlassSurface(cornerRadius: 22) {
            VStack(alignment: .leading, spacing: 12) {
                Button {
                    store.replayOnboarding()
                } label: {
                    HStack {
                        Text("重新体验宣传片与初始设置")
                            .font(NancyTypography.body)
                            .foregroundStyle(NancyColor.textPrimary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12))
                            .foregroundStyle(NancyColor.textTertiary)
                    }
                }
                .buttonStyle(.plain)

                Divider().overlay(NancyColor.hairline)

                Button(role: .destructive) {
                    showWipeConfirmation = true
                } label: {
                    Text("清除全部本地数据")
                        .font(NancyTypography.body)
                        .foregroundStyle(NancyColor.warning)
                }
                .buttonStyle(.plain)
            }
            .padding(16)
        }
    }

    private func saveAIConfig() {
        store.updateUserName(nameDraft)
        store.llmConfig = SiliconFlowConfiguration(
            baseURL: baseURLDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? SiliconFlowConfiguration.defaultBaseURL
                : baseURLDraft,
            model: modelDraft,
            apiKey: apiKeyDraft
        )
        store.saveLLMConfiguration()
    }
}
