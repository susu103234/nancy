import NancyCore
import SwiftUI

struct SettingsDrawerView: View {
    @Environment(NancyAppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var nameDraft = ""
    @State private var apiKeyDraft = ""
    @State private var baseURLDraft = ""
    @State private var modelDraft = SiliconFlowConfiguration.defaultModel
    @State private var showWipeConfirmation = false

    var body: some View {
        NavigationStack {
            ZStack {
                NancyColor.canvas.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        aiBrainSection
                        dataSourcesSection
                        memorySection
                        receiptsSection
                        resetSection
                    }
                    .padding(16)
                }
            }
            .navigationTitle("记忆与设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") {
                        saveAll()
                        dismiss()
                    }
                    .foregroundStyle(NancyColor.ice)
                }
            }
        }
        .onAppear {
            nameDraft = store.profile.name
            apiKeyDraft = store.llmConfig.apiKey
            baseURLDraft = store.llmConfig.baseURL
            modelDraft = store.llmConfig.model
        }
        .confirmationDialog(
            "清除所有本地档案、记忆和对话记录？",
            isPresented: $showWipeConfirmation,
            titleVisibility: .visible
        ) {
            Button("确认清除", role: .destructive) {
                store.wipeAllLocalData()
            }
            Button("取消", role: .cancel) {}
        }
    }

    // MARK: - 1. AI Brain (SiliconFlow)

    private var aiBrainSection: some View {
        GlassSurface(cornerRadius: 20) {
            VStack(alignment: .leading, spacing: 12) {
                Text("AI 大脑 · 硅基流动")
                    .font(NancyTypography.metadata)
                    .foregroundStyle(NancyColor.iceSoft)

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
                    .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 10))
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("模型")
                        .font(NancyTypography.micro)
                        .foregroundStyle(NancyColor.textSecondary)
                    Menu {
                        ForEach(SiliconFlowConfiguration.recommendedModels, id: \.self) { model in
                            Button(model) {
                                modelDraft = model
                                saveAll()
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
                        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 10))
                    }
                }

                HStack {
                    Button {
                        saveAll()
                        Task { await store.testAPIConnection() }
                    } label: {
                        HStack(spacing: 6) {
                            if store.isTestingConnection {
                                ProgressView()
                                    .tint(NancyColor.ice)
                                    .scaleEffect(0.75)
                            }
                            Text(store.isTestingConnection ? "测试中..." : "测试连接")
                                .font(NancyTypography.metadata)
                                .foregroundStyle(NancyColor.ice)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(NancyColor.ice.opacity(0.12), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(store.isTestingConnection)

                    Spacer()

                    Button("保存") {
                        saveAll()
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

    // MARK: - 2. Data Sources

    private var dataSourcesSection: some View {
        GlassSurface(cornerRadius: 20) {
            VStack(alignment: .leading, spacing: 12) {
                Text("真实数据源")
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
                sourceRow(title: "当地天气", state: store.weatherPermission) {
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
                Text("已连接")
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
                    .buttonStyle(.plain)
            }
        }
    }

    // MARK: - 3. Transparent Memory Ledger

    private var memorySection: some View {
        GlassSurface(cornerRadius: 20) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Nancy 记得的事")
                    .font(NancyTypography.metadata)
                    .foregroundStyle(NancyColor.iceSoft)

                HStack {
                    Text("称呼")
                        .font(NancyTypography.body)
                        .foregroundStyle(NancyColor.textSecondary)
                    Spacer()
                    TextField("你的名字", text: $nameDraft)
                        .font(NancyTypography.body)
                        .foregroundStyle(NancyColor.textPrimary)
                        .multilineTextAlignment(.trailing)
                        .onSubmit { store.updateUserName(nameDraft) }
                }

                if store.memories.isEmpty {
                    Text("随着日常聊天和晚间收尾，Nancy 记住的偏好和节奏规律都会透明列在这里，你可以随时删掉。")
                        .font(NancyTypography.micro)
                        .foregroundStyle(NancyColor.textSecondary)
                } else {
                    Divider().overlay(NancyColor.hairline)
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
                            Button {
                                store.removeMemory(id: memory.id)
                            } label: {
                                Text("忘记")
                                    .font(NancyTypography.micro)
                                    .foregroundStyle(NancyColor.textSecondary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(16)
        }
    }

    // MARK: - 4. Calendar Action Receipts & Undo

    private var receiptsSection: some View {
        GlassSurface(cornerRadius: 20) {
            VStack(alignment: .leading, spacing: 12) {
                Text("日历写入回执")
                    .font(NancyTypography.metadata)
                    .foregroundStyle(NancyColor.iceSoft)

                if store.receipts.isEmpty {
                    Text("尚未写入任何系统日历事件。所有写入都会保留回执，随时可一键撤销。")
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

    // MARK: - 5. Onboarding Replay & Reset

    private var resetSection: some View {
        GlassSurface(cornerRadius: 20) {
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

    private func saveAll() {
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
