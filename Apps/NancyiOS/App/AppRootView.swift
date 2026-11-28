import SwiftUI

struct AppRootView: View {
    @Environment(NancyAppStore.self) private var store
    @Namespace private var navSelectionNamespace

    var body: some View {
        ZStack {
            CloudSeaWeatherBackdrop(
                scene: store.activeWeatherScene,
                heroHeight: store.profile.isOnboarded ? 465 : 520,
                heroOpacity: store.selectedTab == .today ? 0.98 : 0.78
            )

            if store.profile.isOnboarded {
                mainShell
                    .transition(.opacity)
            } else {
                OnboardingFlowView()
                    .transition(.opacity)
            }
        }
        .animation(NancyMotion.surface, value: store.profile.isOnboarded)
        .task {
            await store.onAppAppear()
        }
    }

    // MARK: - Main Shell (Minimalist Top Nav + Full-Viewport Content + Centered Floating Morph Ring)

    private var mainShell: some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                topNavigationBar

                Group {
                    switch store.selectedTab {
                    case .today:
                        TodayView()
                    case .plan:
                        PlanView()
                    case .me:
                        MeView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            // Centered floating minimalist Nancy ring -> symmetrical left-right command -> upward drawer
            NancyBottomMorphCapsule()
        }
    }

    // MARK: - Top Brand & Editorial Navigation Bar (Mac-Aligned Ring + Wordmark)

    private var topNavigationBar: some View {
        HStack(spacing: 10) {
            // Left: Exact Mac-aligned uniform thin ice-blue ring + rounded "Nancy"
            Button {
                if store.selectedTab != .today {
                    withAnimation(NancyMotion.quick) {
                        store.selectedTab = .today
                    }
                }
            } label: {
                HStack(spacing: 7) {
                    PresenceOrb(
                        state: store.presenceState,
                        diameter: 11.5,
                        showsHitPadding: false
                    )
                    NancyBrandWordmark(fontSize: 15.5, baseOpacity: 0.90)
                        .fixedSize(horizontal: true, vertical: false)
                }
                .fixedSize(horizontal: true, vertical: false)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Spacer(minLength: 4)

            // Center: Clean, weightless editorial tab strip
            HStack(spacing: 16) {
                ForEach(MainTab.allCases) { tab in
                    topNavTabButton(tab)
                }
            }
            .fixedSize(horizontal: true, vertical: false)

            Spacer(minLength: 4)

            // Right: Unified Glacier Ice Blue Translucent Weather Menu Pill
            weatherSceneMenuPill
                .fixedSize(horizontal: true, vertical: false)
        }
        .frame(height: 36)
        .padding(.horizontal, 18)
        .padding(.top, 4)
        .padding(.bottom, 4)
    }

    private func topNavTabButton(_ tab: MainTab) -> some View {
        let selected = store.selectedTab == tab
        return Button {
            withAnimation(NancyMotion.quick) {
                store.selectedTab = tab
            }
        } label: {
            VStack(spacing: 3.5) {
                Text(tab.title)
                    .font(.system(size: 13.5, weight: selected ? .medium : .regular, design: .rounded))
                    .foregroundStyle(selected ? NancyColor.textPrimary : Color.white.opacity(0.58))
                    .shadow(color: Color.black.opacity(0.45), radius: 6, y: 1)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)

                ZStack {
                    Color.clear.frame(width: 14, height: 1.8)
                    if selected {
                        Capsule()
                            .fill(NancyColor.ice)
                            .frame(width: 14, height: 1.8)
                            .shadow(color: NancyColor.ice.opacity(0.65), radius: 3)
                            .matchedGeometryEffect(id: "nancy.topnav.indicator", in: navSelectionNamespace)
                    }
                }
            }
            .padding(.horizontal, 2)
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var weatherSceneMenuPill: some View {
        Menu {
            if store.selectedTab == .today {
                Button {
                    Task {
                        await store.refreshSensors()
                        await store.generateDailyBrief(force: true)
                    }
                } label: {
                    Label(
                        store.isRefreshingBrief ? "正在刷新今日判断…" : "刷新今日判断与传感器",
                        systemImage: "arrow.clockwise"
                    )
                }
                .disabled(store.isRefreshingBrief)

                Divider()
            }

            Button {
                withAnimation(.easeInOut(duration: 0.9)) {
                    store.weatherSceneOverride = nil
                }
            } label: {
                if store.weatherSceneOverride == nil {
                    Label("自动跟随实时天气与时辰", systemImage: "checkmark")
                } else {
                    Label("自动跟随实时天气与时辰", systemImage: "sparkles")
                }
            }

            Divider()

            ForEach(NancyWeatherScene.allCases) { scene in
                Button {
                    withAnimation(.easeInOut(duration: 0.9)) {
                        store.weatherSceneOverride = scene
                    }
                } label: {
                    if store.weatherSceneOverride == scene {
                        Label(scene.displayName, systemImage: "checkmark")
                    } else {
                        Label(scene.displayName, systemImage: scene.systemIcon)
                    }
                }
            }

            Divider()

            Button {
                withAnimation(NancyMotion.surface) {
                    if store.isDemoMode {
                        store.exitDemoMode()
                    } else {
                        store.enterDemoMode()
                    }
                }
            } label: {
                Label(
                    store.isDemoMode ? "退出体验案例 · 恢复真实数据" : "载入模拟体验案例数据",
                    systemImage: store.isDemoMode ? "arrow.uturn.backward.circle" : "sparkles.rectangle.stack"
                )
            }
        } label: {
            HStack(spacing: 4.5) {
                Image(systemName: store.activeWeatherScene.systemIcon)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(NancyColor.ice)
                Text(store.weatherPillLabel)
                    .font(NancyTypography.micro)
                    .foregroundStyle(NancyColor.textPrimary.opacity(0.92))
            }
            .padding(.horizontal, 9.5)
            .padding(.vertical, 5.5)
            .background {
                ZStack {
                    Capsule().fill(.ultraThinMaterial)
                    Capsule().fill(Color.black.opacity(0.22))
                }
            }
            .overlay(Capsule().stroke(NancyColor.ice.opacity(0.28), lineWidth: 0.7))
        }
        .accessibilityLabel("切换云海天气场景预览")
    }
}
