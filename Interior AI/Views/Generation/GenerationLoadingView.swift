import SwiftUI

struct GenerationLoadingView: View {
    @Environment(AppRouter.self) private var router
    @Environment(AppEnvironment.self) private var env
    @Environment(AppState.self) private var appState

    let imageData: Data
    let selectedStyle: DesignStyle

    @State private var generationVM: GenerationViewModel?
    @State private var hasStarted = false
    @State private var navigateToResults = false
    @State private var completedRoom: Room?
    @State private var currentTipIndex = 0

    private let tips = [
        "Natural light photos get the best results",
        "Clear the clutter for cleaner redesigns",
        "Try all three styles to find your vibe",
        "Portrait orientation captures more of the room",
        "AI works best with well-lit, straight-on shots"
    ]

    var body: some View {
        ZStack {
            Color.backgroundPrimary.ignoresSafeArea()
                .ambientGlow()

            VStack(spacing: 0) {
                headerSection
                    .padding(.horizontal, Spacing.lg)
                    .padding(.top, Spacing.xl)

                Spacer()

                if let vm = generationVM {
                    progressRing(vm: vm)
                        .padding(.bottom, Spacing.xl)

                    progressCards(vm: vm)
                        .padding(.horizontal, Spacing.lg)
                }

                Spacer()

                tipCarousel
                    .padding(.horizontal, Spacing.lg)
                    .padding(.bottom, Spacing.xxxl)
            }
        }
        .navigationBarHidden(true)
        .navigationDestination(isPresented: $navigateToResults) {
            if let room = completedRoom {
                ResultsView(room: room)
            }
        }
        .onAppear {
            guard !hasStarted else { return }
            hasStarted = true

            let vm = GenerationViewModel(
                supabaseService: env.supabaseService,
                replicateService: env.replicateService,
                claudeService: env.claudeService,
                usageLimiter: env.usageLimiter
            )
            generationVM = vm

            Task {
                let userId = appState.currentUser?.id ?? UUID()
                let isPro  = appState.currentUser?.isPro ?? false
                await vm.startGeneration(
                    imageData: imageData,
                    selectedStyle: selectedStyle,
                    userId: userId,
                    isPro: isPro
                )
                if let room = vm.completedRoom {
                    completedRoom = room
                    navigateToResults = true
                } else if case .failed(let msg) = vm.phase {
                    appState.showToast(msg, isError: true)
                    router.pop()
                }
            }

            // Cycle tips
            startTipTimer()
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(spacing: Spacing.sm) {
            Text("Redesigning...")
                .font(.displayBold(28))
                .foregroundStyle(.textPrimary)

            Text("AI is creating three \(selectedStyle.rawValue.lowercased()) variations")
                .font(.bodyRegular())
                .foregroundStyle(.textSecondary)
                .multilineTextAlignment(.center)
        }
    }

    // MARK: - Progress Ring

    private func progressRing(vm: GenerationViewModel) -> some View {
        ZStack {
            // Outer ambient glow
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.accent.opacity(0.12), Color.clear],
                        center: .center,
                        startRadius: 30,
                        endRadius: 70
                    )
                )
                .frame(width: 140, height: 140)

            // Track
            Circle()
                .stroke(Color.backgroundTertiary, lineWidth: 5)
                .frame(width: 100, height: 100)

            // Progress arc
            Circle()
                .trim(from: 0, to: vm.overallProgress)
                .stroke(
                    AngularGradient(
                        colors: [Color(hex: "#008080"), Color.accent, Color(hex: "#008080")],
                        center: .center
                    ),
                    style: StrokeStyle(lineWidth: 5, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .frame(width: 100, height: 100)
                .animation(AppAnimation.standard, value: vm.overallProgress)

            // Percentage
            VStack(spacing: 0) {
                Text("\(Int(vm.overallProgress * 100))")
                    .font(.displayBold(28))
                    .foregroundStyle(.textPrimary)
                    .contentTransition(.numericText())
                Text("%")
                    .font(.captionFont(12))
                    .foregroundStyle(.textTertiary)
            }
        }
    }

    // MARK: - Progress Cards

    private func progressCards(vm: GenerationViewModel) -> some View {
        VStack(spacing: Spacing.sm) {
            ForEach(DesignStyle.allCases) { style in
                GenerationProgressCard(
                    style: style,
                    job: vm.jobs[style]
                )
            }
        }
    }

    // MARK: - Tip Carousel

    private var tipCarousel: some View {
        VStack(spacing: Spacing.sm) {
            HStack(spacing: Spacing.xs) {
                Image(systemName: "lightbulb.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(.accent)
                Text("TIP")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundStyle(.accent)
                    .tracking(1)
            }

            Text(tips[currentTipIndex])
                .font(.bodyRegular(14))
                .foregroundStyle(.textSecondary)
                .multilineTextAlignment(.center)
                .frame(height: 40)
                .animation(AppAnimation.standard, value: currentTipIndex)
                .id(currentTipIndex)
                .transition(.push(from: .bottom))
        }
        .padding(Spacing.md)
        .frame(maxWidth: .infinity)
        .glassCard(cornerRadius: Radius.md)
    }

    private func startTipTimer() {
        Task { @MainActor in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 5_000_000_000)
                withAnimation {
                    currentTipIndex = (currentTipIndex + 1) % tips.count
                }
            }
        }
    }
}