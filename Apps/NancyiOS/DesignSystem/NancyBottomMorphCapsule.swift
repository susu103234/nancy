import NancyCore
import SwiftUI

/// Centered floating bottom Nancy ring that continuously morphs as ONE physical
/// translucent glass surface (mobile counterpart to macOS Nancy's capsule):
///
/// 1. `.idle`        — Minimalist jewel-like luminous ice-blue ring centered over content (zero bar, zero obstruction)
/// 2. `.command`     — Expands symmetrically LEFT & RIGHT into a compact translucent command capsule
/// 3. `.quickAnswer` — On first input/output, extends smoothly UPWARD to show Nancy's reply
/// 4. `.drawer`      — On follow-up or upward drag, pushes UPWARD into a full bubble-free conversation drawer
struct NancyBottomMorphCapsule: View {
    @Environment(NancyAppStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.nancyReduceMotionOverride) private var reduceMotionOverride

    @State private var draft = ""
    @FocusState private var inputFocused: Bool

    // Idle jewel ring subtle living motion
    @State private var ringBreathing = false
    @State private var orbitAngle: Double = 0
    @State private var tapRippleScale: CGFloat = 0.85
    @State private var tapRippleOpacity: Double = 0

    // Command waiting border sheen
    @State private var borderSheenPhase: CGFloat = -0.35

    // Vertical drag for smooth drawer expansion / dismissal
    @State private var verticalDrag: CGFloat = 0

    private let quickSuggestions: [String] = [
        "周三晚约了老友吃火锅",
        "今天有点累，今晚不想练了",
        "把产品推进挪到下午 4 点",
    ]

    private var shouldReduceMotion: Bool {
        reduceMotion || reduceMotionOverride
    }

    private var morphAnimation: Animation {
        shouldReduceMotion
            ? .easeInOut(duration: 0.20)
            : .timingCurve(0.22, 0.86, 0.24, 1.0, duration: 0.44)
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let stage = store.capsuleStage
            let expandedWidth = max(280, w - 28)

            let targetWidth: CGFloat = stage == .idle ? 32 : expandedWidth
            let baseHeight: CGFloat = {
                switch stage {
                case .idle: 32
                case .command: 50
                case .quickAnswer: 236
                case .drawer: min(h * 0.64, 536)
                }
            }()
            let interactiveHeight = max(
                stage == .idle ? 32 : 50,
                min(h * 0.80, baseHeight - verticalDrag)
            )
            let cornerRadius: CGFloat = {
                switch stage {
                case .idle: 16
                case .command: 25
                case .quickAnswer, .drawer: 28
                }
            }()

            ZStack(alignment: .bottom) {
                // Tap-outside backdrop to smoothly fold back into the centered idle ring
                if stage != .idle {
                    Color.black
                        .opacity(stage == .drawer ? 0.34 : (stage == .quickAnswer ? 0.26 : 0.22))
                        .ignoresSafeArea()
                        .onTapGesture {
                            collapseToIdle()
                        }
                        .transition(.opacity)
                }

                VStack(spacing: 8) {
                    // Delicate floating starter pills ONLY in initial `.command` before typing
                    if stage == .command && draft.isEmpty {
                        starterPillsRow
                            .frame(maxWidth: expandedWidth)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }

                    // THE SINGLE CONTINUOUS MORPHING GLASS SURFACE
                    ZStack {
                        if stage == .idle {
                            idleFloatingRingVisual
                        } else {
                            expandedMorphGlassShell(
                                stage: stage,
                                cornerRadius: cornerRadius
                            )
                        }
                    }
                    .frame(width: targetWidth, height: interactiveHeight)
                    .animation(morphAnimation, value: stage)
                    .animation(NancyMotion.quick, value: verticalDrag)
                    // Generous 58x58 invisible hit area when idle so tapping the sleek floating ring is effortless
                    .overlay {
                        if stage == .idle {
                            Button {
                                openCommandFromIdle()
                            } label: {
                                Color.clear
                                    .frame(width: 58, height: 58)
                                    .contentShape(Circle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("轻点唤起 Nancy")
                            .accessibilityHint("居中左右展开轻对话输入框")
                        }
                    }
                }
                .padding(.bottom, stage == .idle ? 0 : 2)
                .offset(y: stage == .idle ? 14 : 10)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        }
        .onAppear { startLivingRingAnimations() }
        .onChange(of: shouldReduceMotion) { startLivingRingAnimations() }
        .onChange(of: store.capsuleStage) { _, newStage in
            if newStage == .idle {
                inputFocused = false
                verticalDrag = 0
            }
        }
    }

    // MARK: - Phase 0: Sculptural Centered Floating Ice-Blue Ring (`.idle`)

    private var idleFloatingRingVisual: some View {
        ZStack {
            // Outward tap wave ripple
            Circle()
                .stroke(NancyColor.ice.opacity(tapRippleOpacity), lineWidth: 1.2)
                .frame(width: 36, height: 36)
                .scaleEffect(tapRippleScale)
                .blur(radius: 0.8)
                .allowsHitTesting(false)

            // Soft breathing glacier aura (no opaque box behind it!)
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            NancyColor.glow.opacity(ringBreathing ? 0.30 : 0.16),
                            NancyColor.ice.opacity(ringBreathing ? 0.12 : 0.04),
                            .clear,
                        ],
                        center: .center,
                        startRadius: 8,
                        endRadius: 28
                    )
                )
                .frame(width: 56, height: 56)
                .scaleEffect(ringBreathing ? 1.10 : 0.94)
                .blur(radius: 3)
                .allowsHitTesting(false)

            // Whisper-sheer frosted aperture inside the 30pt ring so it stays jewel-crisp over any scroll content
            Circle()
                .fill(.ultraThinMaterial)
                .overlay(
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    NancyColor.ice.opacity(0.08),
                                    Color.black.opacity(0.28),
                                ],
                                center: .topLeading,
                                startRadius: 0,
                                endRadius: 22
                            )
                        )
                )
                .frame(width: 30, height: 30)
                .shadow(color: .black.opacity(0.32), radius: 10, y: 4)

            // Soft outer optical bloom stroke
            Circle()
                .stroke(NancyColor.ice.opacity(0.32), lineWidth: 3.2)
                .frame(width: 30, height: 30)
                .blur(radius: 1.9)

            // Canonical crisp uniform glacier ice-blue ring
            Circle()
                .stroke(NancyColor.ice.opacity(0.95), lineWidth: 1.5)
                .frame(width: 30, height: 30)
                .shadow(color: NancyColor.ice.opacity(0.55), radius: 5)

            // Subtle orbiting liquid-light specular glint gliding gently around the ring
            if !shouldReduceMotion {
                Circle()
                    .stroke(
                        AngularGradient(
                            stops: [
                                .init(color: .clear, location: 0.0),
                                .init(color: .clear, location: 0.72),
                                .init(color: Color.white.opacity(0.88), location: 0.88),
                                .init(color: NancyColor.ice.opacity(0.55), location: 0.96),
                                .init(color: .clear, location: 1.0),
                            ],
                            center: .center
                        ),
                        lineWidth: 1.7
                    )
                    .frame(width: 30, height: 30)
                    .rotationEffect(.degrees(orbitAngle))
                    .allowsHitTesting(false)
            }
        }
    }

    // MARK: - Phases 1–3: Symmetrical Left-Right Capsule -> Upward Reply -> Upward Drawer

    private func expandedMorphGlassShell(
        stage: NancyCapsuleStage,
        cornerRadius: CGFloat
    ) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)

        return VStack(spacing: 0) {
            if stage == .quickAnswer || stage == .drawer {
                drawerHeader(stage: stage)

                Rectangle()
                    .fill(Color.white.opacity(0.08))
                    .frame(height: 0.6)
                    .padding(.horizontal, 16)

                conversationArea(stage: stage)

                Rectangle()
                    .fill(Color.white.opacity(0.08))
                    .frame(height: 0.6)
                    .padding(.horizontal, 16)
            }

            // Always-anchored bottom command bar (the exact horizontal bar opened in `.command`)
            commandInputRow(stage: stage)
                .frame(height: 50)
        }
        .background {
            ZStack {
                shape.fill(.ultraThinMaterial)
                shape.fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.09),
                            Color.black.opacity(0.26),
                            Color.black.opacity(0.42),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            }
        }
        .clipShape(shape)
        .overlay {
            // Crisp specular ice rim + delicate traveling waiting-command sheen
            ZStack {
                shape.stroke(
                    LinearGradient(
                        colors: [
                            NancyColor.ice.opacity(0.42),
                            Color.white.opacity(0.18),
                            Color.white.opacity(0.08),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.85
                )

                if stage == .command && !shouldReduceMotion {
                    shape.stroke(
                        LinearGradient(
                            stops: [
                                .init(color: .clear, location: max(0, borderSheenPhase - 0.14)),
                                .init(color: NancyColor.ice.opacity(0.45), location: max(0, min(1, borderSheenPhase - 0.04))),
                                .init(color: Color.white.opacity(0.72), location: max(0, min(1, borderSheenPhase))),
                                .init(color: .clear, location: min(1, borderSheenPhase + 0.12)),
                            ],
                            startPoint: .bottomLeading,
                            endPoint: .topTrailing
                        ),
                        lineWidth: 1.0
                    )
                    .allowsHitTesting(false)
                }
            }
        }
        .shadow(color: .black.opacity(0.38), radius: 24, y: 10)
        .shadow(color: NancyColor.glow.opacity(0.12), radius: 14, y: 2)
    }

    // MARK: - Command Row (Left Mac Ring = Collapse | Center Input | Right Ice Send)

    private func commandInputRow(stage: NancyCapsuleStage) -> some View {
        let canSend = !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !store.isSendingMessage

        return HStack(spacing: 10) {
            // Left: Canonical Mac ice ring — tap returns peacefully to idle floating ring (no ugly X)
            Button {
                collapseToIdle()
            } label: {
                PresenceOrb(
                    state: store.isSendingMessage ? .thinking : .listening,
                    diameter: 12.5,
                    showsHitPadding: false
                )
                .frame(width: 28, height: 28)
                .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("收起 Nancy")

            TextField(
                "",
                text: $draft,
                prompt: Text(stage == .command ? "说点什么，记约定或微调今天…" : "继续说…")
                    .foregroundStyle(Color.white.opacity(0.44))
            )
            .font(.system(size: 14, weight: .regular))
            .foregroundStyle(NancyColor.textPrimary)
            .focused($inputFocused)
            .submitLabel(.send)
            .onSubmit { submitDraft() }

            if store.isSendingMessage {
                ProgressView()
                    .tint(NancyColor.ice)
                    .scaleEffect(0.75)
                    .frame(width: 28, height: 28)
            } else {
                // Always-lit glacier ice-blue send glyph (no heavy solid plate per Mac spec)
                Button {
                    submitDraft()
                } label: {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(canSend ? NancyColor.ice : NancyColor.ice.opacity(0.45))
                        .frame(width: 30, height: 30)
                        .background(
                            NancyColor.ice.opacity(canSend ? 0.16 : 0.06),
                            in: Circle()
                        )
                }
                .buttonStyle(.plain)
                .disabled(!canSend)
                .accessibilityLabel("发送给 Nancy")
            }
        }
        .padding(.horizontal, 13)
    }

    // MARK: - Upward Drawer Header (Draggable Up to Expand / Down to Collapse)

    private func drawerHeader(stage: NancyCapsuleStage) -> some View {
        VStack(spacing: 6) {
            Capsule()
                .fill(NancyColor.ice.opacity(0.36))
                .frame(width: 32, height: 3)
                .padding(.top, 8)

            HStack(spacing: 8) {
                NancyBrandWordmark(fontSize: 14.5, baseOpacity: 0.90)

                Text(stage == .quickAnswer ? "· 轻回复" : "· 对话抽屉")
                    .font(NancyTypography.micro)
                    .foregroundStyle(NancyColor.iceSoft)

                Spacer()

                if stage == .quickAnswer {
                    Button {
                        withAnimation(morphAnimation) {
                            store.capsuleStage = .drawer
                        }
                    } label: {
                        HStack(spacing: 3) {
                            Text("展开抽屉")
                                .font(NancyTypography.micro)
                            Image(systemName: "chevron.up")
                                .font(.system(size: 9, weight: .semibold))
                        }
                        .foregroundStyle(NancyColor.ice)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(NancyColor.ice.opacity(0.12), in: Capsule())
                    }
                    .buttonStyle(.plain)
                } else {
                    Button {
                        collapseToIdle()
                    } label: {
                        Image(systemName: "chevron.down")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(NancyColor.textSecondary)
                            .frame(width: 26, height: 26)
                            .background(Color.white.opacity(0.08), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("收起抽屉")
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 8)
                .onChanged { value in
                    verticalDrag = value.translation.height
                }
                .onEnded { value in
                    let dy = value.translation.height
                    let predicted = value.predictedEndTranslation.height
                    withAnimation(morphAnimation) {
                        verticalDrag = 0
                        if stage == .quickAnswer && (dy < -36 || predicted < -80) {
                            store.capsuleStage = .drawer
                        } else if dy > 65 || predicted > 140 {
                            store.capsuleStage = .idle
                            inputFocused = false
                        } else if stage == .drawer && dy > 28 {
                            store.capsuleStage = .quickAnswer
                        }
                    }
                }
        )
    }

    // MARK: - Bubble-Free Conversation Lanes (`.quickAnswer` = Latest Pair, `.drawer` = Full Thread)

    private func conversationArea(stage: NancyCapsuleStage) -> some View {
        let visibleTurns: [ChatTurn] = stage == .quickAnswer
            ? Array(store.chatTurns.suffix(2))
            : store.chatTurns

        return ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if visibleTurns.isEmpty {
                        nancyLane(
                            text: "我在呢\(store.profile.name.isEmpty ? "" : "，\(store.profile.name)")。临时约了人、今晚想留白，或者想挪一下推进时间，随口告诉我一句就行。",
                            commitment: nil,
                            memory: nil,
                            action: nil
                        )
                    } else {
                        ForEach(visibleTurns) { turn in
                            if turn.role == .user {
                                HStack {
                                    Spacer(minLength: 48)
                                    Text(turn.text)
                                        .font(.system(size: 13.5, weight: .regular))
                                        .foregroundStyle(Color.white.opacity(0.62))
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
                                .scaleEffect(0.75)
                            Text("Nancy 正在理顺…")
                                .font(NancyTypography.micro)
                                .foregroundStyle(NancyColor.textSecondary)
                        }
                        .padding(.leading, 10)
                    }

                    Color.clear
                        .frame(height: 2)
                        .id("capsule.bottom")
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .scrollIndicators(.hidden)
            .onChange(of: store.chatTurns.count) {
                withAnimation(NancyMotion.quick) {
                    proxy.scrollTo("capsule.bottom", anchor: .bottom)
                }
            }
        }
    }

    private func nancyLane(
        text: String,
        commitment: CommitmentItem?,
        memory: String?,
        action: ProposedCalendarAction?
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 10) {
                RoundedRectangle(cornerRadius: 1)
                    .fill(NancyColor.ice.opacity(0.75))
                    .frame(width: 1.8)
                    .padding(.vertical, 2)

                Text(text)
                    .font(.system(size: 13.5, weight: .regular))
                    .lineSpacing(4.5)
                    .foregroundStyle(NancyColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.trailing, 18)

            if let commitment {
                inlineBadge(icon: "bookmark", text: "已记进约定 · \(commitment.title)（\(commitment.whenHint)）")
            }

            if let memory {
                inlineBadge(icon: "sparkles", text: "Nancy 已记住 · \(memory)")
            }

            if let action {
                inlineActionCard(action)
                    .padding(.leading, 10)
            }
        }
    }

    private func inlineBadge(icon: String, text: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 9.5, weight: .medium))
            Text(text)
                .font(NancyTypography.micro)
        }
        .foregroundStyle(NancyColor.ice)
        .padding(.horizontal, 9.5)
        .padding(.vertical, 4.5)
        .background(NancyColor.ice.opacity(0.11), in: Capsule())
        .overlay(Capsule().stroke(NancyColor.ice.opacity(0.22), lineWidth: 0.6))
        .padding(.leading, 10)
    }

    private func inlineActionCard(_ proposal: ProposedCalendarAction) -> some View {
        let receipt = store.receipt(for: proposal.id)
        let isExecuting = store.executingProposalID == proposal.id

        return VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(proposal.eventTitle)
                    .font(NancyTypography.metadata)
                    .foregroundStyle(NancyColor.textPrimary)
                Spacer()
                Text(formatTimeRange(proposal.startDate, proposal.endDate))
                    .font(.system(size: 10.5, design: .monospaced))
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
                    HStack(spacing: 5) {
                        if isExecuting {
                            ProgressView().tint(NancyColor.ice).scaleEffect(0.7)
                        }
                        Text(isExecuting ? "正在写入…" : "确认 · \(proposal.actionTitle) ↗")
                            .font(NancyTypography.micro)
                            .foregroundStyle(NancyColor.textPrimary)
                    }
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6)
                    .background(NancyColor.ice.opacity(0.16), in: Capsule())
                    .overlay(Capsule().stroke(NancyColor.ice.opacity(0.36), lineWidth: 0.7))
                }
                .buttonStyle(.plain)
                .disabled(isExecuting)
            }
        }
        .padding(11)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(NancyColor.ice.opacity(0.24), lineWidth: 0.7)
        )
    }

    // MARK: - Delicate Starter Pills Floating Gently Above Initial Command Bar

    private var starterPillsRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 7) {
                ForEach(quickSuggestions, id: \.self) { chip in
                    Button {
                        send(chip)
                    } label: {
                        Text("+ \(chip)")
                            .font(NancyTypography.micro)
                            .foregroundStyle(NancyColor.ice.opacity(0.92))
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background {
                                ZStack {
                                    Capsule().fill(.ultraThinMaterial)
                                    Capsule().fill(Color.black.opacity(0.46))
                                }
                            }
                            .overlay(Capsule().stroke(NancyColor.ice.opacity(0.26), lineWidth: 0.7))
                    }
                    .buttonStyle(.plain)
                    .disabled(store.isSendingMessage)
                }
            }
            .padding(.horizontal, 4)
        }
    }

    // MARK: - Actions & Motion Helpers

    private func openCommandFromIdle() {
        if !shouldReduceMotion {
            tapRippleScale = 0.85
            tapRippleOpacity = 0.78
            withAnimation(.timingCurve(0.12, 0.70, 0.18, 1.0, duration: 0.64)) {
                tapRippleScale = 2.05
                tapRippleOpacity = 0
            }
        }

        withAnimation(morphAnimation) {
            store.capsuleStage = .command
        }

        // Start subtle diagonal border waiting breath
        if !shouldReduceMotion {
            borderSheenPhase = -0.35
            withAnimation(.linear(duration: 3.6).repeatForever(autoreverses: false)) {
                borderSheenPhase = 1.35
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.30) {
            if store.capsuleStage == .command {
                inputFocused = true
            }
        }
    }

    private func collapseToIdle() {
        inputFocused = false
        withAnimation(morphAnimation) {
            verticalDrag = 0
            store.capsuleStage = .idle
        }
    }

    private func submitDraft() {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        draft = ""
        send(text)
    }

    private func send(_ text: String) {
        inputFocused = false
        let nextStage: NancyCapsuleStage = (store.capsuleStage == .command) ? .quickAnswer : .drawer
        withAnimation(morphAnimation) {
            store.capsuleStage = nextStage
        }
        Task {
            await store.sendMessage(text)
        }
    }

    private func startLivingRingAnimations() {
        guard !shouldReduceMotion else {
            ringBreathing = false
            orbitAngle = 0
            return
        }
        withAnimation(.easeInOut(duration: 3.2).repeatForever(autoreverses: true)) {
            ringBreathing = true
        }
        withAnimation(.linear(duration: 7.2).repeatForever(autoreverses: false)) {
            orbitAngle = 360
        }
    }

    private func formatTimeRange(_ start: Date, _ end: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return "\(f.string(from: start))–\(f.string(from: end))"
    }
}
