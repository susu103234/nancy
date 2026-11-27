import SwiftUI

struct AppRootView: View {
    @Environment(NancyAppStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var dockRippleScale: CGFloat = 0.72
    @State private var dockRippleOpacity: Double = 0

    var body: some View {
        @Bindable var store = store

        ZStack {
            MoonlightOceanBackdrop(
                heroHeight: store.profile.isOnboarded ? 390 : 480,
                heroOpacity: store.selectedTab == .today ? 0.94 : 0.76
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
        .sheet(isPresented: $store.isStewardPresented) {
            StewardDrawerView()
                .environment(store)
                .presentationDetents([.fraction(0.68), .large])
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(32)
                .presentationBackground {
                    LinearGradient(
                        colors: [
                            Color(red: 0.051, green: 0.106, blue: 0.149).opacity(0.96),
                            Color(red: 0.027, green: 0.055, blue: 0.078).opacity(0.99),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
        }
        .task {
            await store.onAppAppear()
        }
    }

    // MARK: - Main Shell (No Outer Box, Full-Bleed Moonlight Ocean + Floating Crystal Dock)

    private var mainShell: some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                topBrandBar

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

            // Soft bottom fade so scrolling content glides cleanly behind the crystal dock
            LinearGradient(
                stops: [
                    .init(color: .clear, location: 0.0),
                    .init(color: NancyColor.canvas.opacity(0.72), location: 0.52),
                    .init(color: NancyColor.canvas.opacity(0.96), location: 1.0),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 112)
            .ignoresSafeArea(edges: .bottom)
            .allowsHitTesting(false)

            floatingCrystalDock
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
        }
    }

    // MARK: - Top Brand Identity Bar

    private var topBrandBar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 6) {
                PresenceOrb(state: store.presenceState, diameter: 18)
                    .frame(width: 32, height: 32)
                MetallicNancyWordmark()
            }

            Spacer()

            if let weather = store.weatherSnapshot {
                HStack(spacing: 5) {
                    Circle()
                        .fill(NancyColor.ice)
                        .frame(width: 5, height: 5)
                    Text(weather.compactChip)
                        .font(NancyTypography.micro)
                        .foregroundStyle(NancyColor.textPrimary.opacity(0.86))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(NancyColor.surface.opacity(0.62), in: Capsule())
                .overlay(Capsule().stroke(NancyColor.ice.opacity(0.22), lineWidth: 0.7))
            } else if !store.hasAPIKey {
                Button {
                    withAnimation(NancyMotion.quick) {
                        store.selectedTab = .me
                    }
                } label: {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(NancyColor.warning)
                            .frame(width: 5, height: 5)
                        Text("配置大脑")
                            .font(NancyTypography.micro)
                            .foregroundStyle(NancyColor.warning)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(NancyColor.surface.opacity(0.72), in: Capsule())
                    .overlay(Capsule().stroke(NancyColor.warning.opacity(0.32), lineWidth: 0.7))
                }
                .buttonStyle(.plain)
            }

            if store.selectedTab == .today {
                Button {
                    Task {
                        await store.refreshSensors()
                        await store.generateDailyBrief(force: true)
                    }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(NancyColor.textPrimary.opacity(0.78))
                        .frame(width: 34, height: 34)
                        .background(NancyColor.surface.opacity(0.58), in: Circle())
                        .overlay(Circle().stroke(NancyColor.hairline, lineWidth: 0.7))
                }
                .buttonStyle(.plain)
                .disabled(store.isRefreshingBrief)
                .accessibilityLabel("刷新今日判断")
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 6)
        .padding(.bottom, 4)
    }

    // MARK: - Floating Crystal Bottom Dock + Raised Center PresenceOrb

    private var floatingCrystalDock: some View {
        HStack(spacing: 0) {
            dockTabButton(tab: .today, systemImage: "sun.max")
            dockTabButton(tab: .plan, systemImage: "water.waves")

            // Center Raised Luminous PresenceOrb ("问 Nancy")
            Button {
                triggerDockRippleAndOpenSteward()
            } label: {
                VStack(spacing: 3) {
                    ZStack {
                        // Outward expanding click ripple (Nancy design invariant)
                        Circle()
                            .stroke(NancyColor.ice.opacity(dockRippleOpacity), lineWidth: 1.2)
                            .frame(width: 36, height: 36)
                            .scaleEffect(dockRippleScale)

                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [
                                        Color(red: 0.086, green: 0.188, blue: 0.259),
                                        Color(red: 0.039, green: 0.086, blue: 0.125),
                                    ],
                                    center: UnitPoint(x: 0.3, y: 0.25),
                                    startRadius: 2,
                                    endRadius: 30
                                )
                            )
                            .frame(width: 56, height: 56)
                            .overlay(
                                Circle().stroke(NancyColor.ice.opacity(0.36), lineWidth: 0.9)
                            )
                            .shadow(color: .black.opacity(0.65), radius: 14, y: 8)
                            .shadow(color: NancyColor.glow.opacity(0.24), radius: 14, y: 2)

                        PresenceOrb(state: store.presenceState, diameter: 21)
                            .frame(width: 44, height: 44)
                            .allowsHitTesting(false)
                    }
                    .offset(y: -14)

                    Text("问 Nancy")
                        .font(NancyTypography.micro)
                        .foregroundStyle(NancyColor.ice)
                        .offset(y: -15)
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("问 Nancy")

            dockTabButton(tab: .me, systemImage: "slider.horizontal.3")
        }
        .frame(height: 62)
        .padding(.horizontal, 10)
        .background {
            Capsule()
                .fill(.ultraThinMaterial)
                .overlay(
                    Capsule()
                        .fill(Color(red: 0.031, green: 0.067, blue: 0.098).opacity(0.80))
                )
        }
        .overlay(
            Capsule()
                .stroke(
                    LinearGradient(
                        colors: [
                            NancyColor.ice.opacity(0.24),
                            NancyColor.hairline,
                            Color.white.opacity(0.05),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.8
                )
        )
        .shadow(color: .black.opacity(0.62), radius: 24, y: 12)
    }

    private func dockTabButton(tab: MainTab, systemImage: String) -> some View {
        let selected = store.selectedTab == tab
        return Button {
            withAnimation(NancyMotion.quick) {
                store.selectedTab = tab
            }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: systemImage)
                    .font(.system(size: 16, weight: selected ? .semibold : .regular))
                Text(tab.title)
                    .font(NancyTypography.micro)
            }
            .foregroundStyle(selected ? NancyColor.ice : NancyColor.textSecondary.opacity(0.75))
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func triggerDockRippleAndOpenSteward() {
        if !reduceMotion {
            dockRippleScale = 0.76
            dockRippleOpacity = 0.62
            withAnimation(NancyMotion.feedback) {
                dockRippleScale = 1.95
                dockRippleOpacity = 0
            }
        }
        store.isStewardPresented = true
    }
}
