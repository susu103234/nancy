import SwiftUI

struct AppRootView: View {
    @Environment(NancyAppStore.self) private var store

    var body: some View {
        @Bindable var store = store
        let profile = store.ambientProfile

        ZStack {
            AmbientBackdrop(profile: profile)

            if store.profile.isOnboarded {
                mainShell
                    .transition(.opacity)
            } else {
                OnboardingFlowView()
                    .transition(.opacity)
            }
        }
        .environment(\.nancyAmbientProfile, profile)
        .animation(NancyMotion.surface, value: store.profile.isOnboarded)
        .sheet(isPresented: $store.isSettingsPresented) {
            SettingsDrawerView()
                .environment(store)
                .presentationDragIndicator(.visible)
        }
        .task {
            await store.onAppAppear()
        }
    }

    private var mainShell: some View {
        VStack(spacing: 12) {
            topMetadataBar

            GlassSurface(cornerRadius: 26) {
                VStack(spacing: 0) {
                    presenceHeader

                    Rectangle()
                        .fill(NancyColor.hairline)
                        .frame(height: 0.7)
                        .padding(.horizontal, 18)

                    Group {
                        switch store.selectedTab {
                        case .today:
                            TodayView()
                        case .plan:
                            PlanView()
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            bottomTabBar
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .padding(.bottom, 10)
    }

    private var topMetadataBar: some View {
        HStack {
            Text(store.todayDisplayDate)
                .font(NancyTypography.metadata)
                .foregroundStyle(NancyColor.textSecondary)

            Spacer()

            if !store.hasAPIKey {
                Button {
                    store.isSettingsPresented = true
                } label: {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(NancyColor.warning)
                            .frame(width: 6, height: 6)
                        Text("配置大脑")
                            .font(NancyTypography.micro)
                            .foregroundStyle(NancyColor.warning)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(NancyColor.surface.opacity(0.85), in: Capsule())
                    .overlay(Capsule().stroke(NancyColor.warning.opacity(0.35), lineWidth: 0.7))
                }
                .buttonStyle(.plain)
            } else {
                HStack(spacing: 5) {
                    Circle()
                        .fill(NancyColor.ice)
                        .frame(width: 5, height: 5)
                    Text("LIVE")
                        .font(NancyTypography.micro)
                        .tracking(1.0)
                        .foregroundStyle(NancyColor.iceSoft)
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(NancyColor.surface.opacity(0.65), in: Capsule())
                .overlay(Capsule().stroke(NancyColor.hairline, lineWidth: 0.7))
            }
        }
        .padding(.horizontal, 4)
    }

    private var presenceHeader: some View {
        HStack(spacing: 10) {
            PresenceOrb(state: store.presenceState)

            VStack(alignment: .leading, spacing: 2) {
                Text("NANCY")
                    .font(NancyTypography.metadata)
                    .tracking(2.2)
                    .foregroundStyle(NancyColor.textPrimary)

                Text(store.presenceState == .thinking ? "正在梳理今天..." : store.selectedTab == .today ? "今日判断" : "节奏与安排")
                    .font(NancyTypography.micro)
                    .foregroundStyle(NancyColor.textSecondary)
            }

            Spacer()

            if store.selectedTab == .today {
                Button {
                    Task {
                        await store.refreshSensors()
                        await store.generateDailyBrief(force: true)
                    }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(NancyColor.textSecondary)
                        .frame(width: 34, height: 34)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .disabled(store.isRefreshingBrief)
                .accessibilityLabel("刷新今日判断")
            }

            Button {
                store.isSettingsPresented = true
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(NancyColor.textSecondary)
                    .frame(width: 36, height: 36)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("记忆与设置")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }

    private var bottomTabBar: some View {
        HStack(spacing: 8) {
            ForEach(MainTab.allCases) { tab in
                let selected = store.selectedTab == tab
                Button {
                    withAnimation(NancyMotion.quick) {
                        store.selectedTab = tab
                    }
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: tab.systemImage)
                            .font(.system(size: 13, weight: .medium))
                        Text(tab.title)
                            .font(NancyTypography.action)
                    }
                    .foregroundStyle(selected ? NancyColor.ice : NancyColor.textSecondary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .background {
                        if selected {
                            Capsule()
                                .fill(NancyColor.ice.opacity(0.10))
                                .overlay(
                                    Capsule().stroke(NancyColor.ice.opacity(0.24), lineWidth: 0.7)
                                )
                        }
                    }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(NancyColor.surface.opacity(0.84), in: Capsule())
        .overlay(Capsule().stroke(NancyColor.hairline, lineWidth: 0.8))
    }
}
