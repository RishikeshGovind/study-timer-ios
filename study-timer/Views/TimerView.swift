//
//  TimerView.swift
//  study-timer
//
//  Focus Study Timer – Main timer screen with countdown ring, inline
//  duration picker, and polished controls.
//

import SwiftUI

struct TimerView: View {

    // MARK: - Dependencies
    @EnvironmentObject var viewModel: TimerViewModel
    @EnvironmentObject var theme: ThemeManager
    @StateObject private var soundService = AmbientSoundService.shared

    // MARK: - Local state
    @State private var showSoundPicker = false
    @State private var showPlanner    = false
    @State private var showFocusScore = false
    @State private var glowPulse      = false

    // MARK: - Phase colours (declared after stored properties)
    private var phaseColor: Color {
        switch viewModel.phase {
        case .idle, .study: return theme.accentTheme.color
        case .shortBreak:   return .mint
        case .longBreak:    return .orange
        }
    }

    private var accentGradient: [Color] {
        switch viewModel.phase {
        case .idle, .study:
            return [theme.accentTheme.color, theme.accentTheme.secondaryColor, .white.opacity(0.9)]
        case .shortBreak: return [.mint, .green, .teal]
        case .longBreak:  return [.orange, .yellow, .orange]
        }
    }

    private var bgGradient: [Color] {
        switch viewModel.phase {
        case .idle:
            return [theme.accentTheme.deepBackground, theme.accentTheme.deepBackground.opacity(0.8)]
        case .study:
            return [theme.accentTheme.deepBackground, theme.accentTheme.color.opacity(0.28)]
        case .shortBreak:
            return [Color(red: 0.04, green: 0.12, blue: 0.12), Color(red: 0.06, green: 0.18, blue: 0.16)]
        case .longBreak:
            return [Color(red: 0.14, green: 0.10, blue: 0.04), Color(red: 0.20, green: 0.12, blue: 0.05)]
        }
    }

    // MARK: - Body
    var body: some View {
        let currentClockStyle = viewModel.clockStyle
        
        GeometryReader { geo in
            ZStack {
                background

                VStack(spacing: 0) {
                    phasePill
                        .padding(.top, 12)

                    Spacer()

                    // Inline clock display switch
                    Group {
                        switch currentClockStyle {
                        case .ring:
                            ringClock
                        case .minimal:
                            minimalClock
                        case .analog:
                            analogClock
                        case .flip:
                            flipClock
                        case .arc:
                            arcClock
                        }
                    }
                    .id(currentClockStyle)

                    if viewModel.phase == .idle {
                        idleControls
                            .padding(.top, 16)
                    } else {
                        sessionStrip
                            .padding(.top, 14)
                    }

                    Spacer(minLength: 20)

                    playRow
                        .padding(.bottom, 28)
                }
                .padding(.horizontal, 20)
                .frame(width: geo.size.width)
                .animation(.easeInOut(duration: 0.3), value: viewModel.phase)

                ConfettiView(isActive: $viewModel.showConfetti)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea(edges: .top)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Focus Timer")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.7))
            }
            ToolbarItemGroup(placement: .topBarTrailing) {
                // Sound toggle — tap to toggle, hold for menu
                Button {
                    if soundService.isPlaying {
                        soundService.stop()
                    } else if soundService.currentSound != .none {
                        soundService.play()
                    } else {
                        showSoundPicker = true
                    }
                } label: {
                    Image(systemName: soundService.isPlaying ? soundService.currentSound.icon : "speaker.slash")
                        .foregroundStyle(soundService.isPlaying ? phaseColor : .white.opacity(0.55))
                }
                .contextMenu {
                    ForEach(AmbientSound.allCases) { sound in
                        Button {
                            soundService.selectSound(sound)
                            if sound != .none { soundService.play() }
                        } label: {
                            Label(sound.displayName, systemImage: sound.icon)
                        }
                    }
                }

                // Secondary tools in a menu — focus, planner, score
                Menu {
                    Button { viewModel.toggleFocusMode() } label: {
                        Label("Focus Mode", systemImage: "moon.fill")
                    }
                    Button { showPlanner = true } label: {
                        Label("Study Planner", systemImage: "list.bullet.clipboard")
                    }
                    Button { showFocusScore = true } label: {
                        Label("Focus Score", systemImage: "gauge.with.needle")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .foregroundStyle(.white.opacity(0.55))
                }
            }
        }
        .toolbarColorScheme(.dark, for: .navigationBar)
        .fullScreenCover(isPresented: $viewModel.isFocusMode) {
            FocusModeView()
                .environmentObject(viewModel)
        }
        // ── Critical: these were missing, causing play button to do nothing ──
        .sheet(isPresented: $viewModel.showIntentionSheet) {
            IntentionSheetView(intention: $viewModel.sessionIntention) {
                viewModel.startStudy()
            }
        }
        .sheet(isPresented: $viewModel.showReflectionSheet, onDismiss: {
            viewModel.handleReflectionSheetDismissed()
        }) {
            ReflectionSheetView(
                intention: viewModel.sessionIntention.isEmpty ? nil : viewModel.sessionIntention
            ) { goalMet, focusRating, note in
                viewModel.saveReflection(goalMet: goalMet, focusRating: focusRating, note: note)
            }
        }
        .sheet(isPresented: $viewModel.showDistractionPicker) {
            DistractionPickerSheet { tag in
                viewModel.logDistraction(tag)
            } onSkip: {}
        }
        .sheet(isPresented: $showSoundPicker) {
            NavigationStack { AmbientSoundPickerView() }
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $showPlanner) {
            NavigationStack { StudyPlannerView() }
                .presentationDetents([.large])
        }
        .sheet(isPresented: $showFocusScore) {
            NavigationStack { FocusScoreView() }
                .presentationDetents([.large])
        }
        .confirmationDialog("End Study Session", isPresented: $viewModel.showStudyEndOptions, titleVisibility: .visible) {
            Button("Finish Early") {
                viewModel.finishEarly()
            }
            Button("Skip Session", role: .destructive) {
                viewModel.skip()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Finish early if you completed the work. Skip if you want to abandon this session.")
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) {
                glowPulse = true
            }
        }
    }

    // MARK: - Background
    private var background: some View {
        ZStack {
            LinearGradient(colors: bgGradient, startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 1.0), value: viewModel.phase)
            Circle()
                .fill(RadialGradient(colors: [accentGradient[0].opacity(0.22), .clear],
                                     center: .center, startRadius: 20, endRadius: 260))
                .frame(width: 460, height: 460).offset(x: -90, y: -200).blur(radius: 80)
            Circle()
                .fill(RadialGradient(colors: [accentGradient.last!.opacity(0.13), .clear],
                                     center: .center, startRadius: 10, endRadius: 190))
                .frame(width: 360, height: 360).offset(x: 110, y: 260).blur(radius: 70)
        }
    }

    // MARK: - Ring Clock (Default)
    
    private var ringClock: some View {
        let ringSize: CGFloat = 240

        return ZStack {
            // Track ring
            Circle()
                .stroke(Color.white.opacity(0.06), lineWidth: 16)
                .frame(width: ringSize, height: ringSize)

            // Progress ring
            Circle()
                .trim(from: 0, to: viewModel.progress)
                .stroke(
                    AngularGradient(
                        colors: accentGradient + [accentGradient[0]],
                        center: .center
                    ),
                    style: StrokeStyle(lineWidth: 14, lineCap: .round)
                )
                .frame(width: ringSize, height: ringSize)
                .rotationEffect(.degrees(-90))
                .shadow(color: phaseColor.opacity(0.5), radius: 12, y: 0)
                .animation(.linear(duration: 0.5), value: viewModel.progress)

            // Tip dot
            if viewModel.progress > 0 && viewModel.progress < 1 {
                Circle()
                    .fill(.white)
                    .frame(width: 8, height: 8)
                    .shadow(color: .white.opacity(0.8), radius: 6)
                    .offset(y: -ringSize / 2)
                    .rotationEffect(.degrees(360 * viewModel.progress - 90))
                    .animation(.linear(duration: 0.5), value: viewModel.progress)
            }

            // Centre content
            clockCenterContent
        }
        .frame(width: ringSize, height: ringSize)
        .background {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [phaseColor.opacity(glowPulse ? 0.22 : 0.08), .clear],
                        center: .center, startRadius: 50, endRadius: 170
                    )
                )
                .frame(width: ringSize + 50, height: ringSize + 50)
        }
    }
    
    // MARK: - Minimal Clock
    
    private var minimalClock: some View {
        VStack(spacing: 16) {
            Text(viewModel.formattedTime)
                .font(.system(size: 72, weight: .thin, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText())
                .foregroundStyle(.white)
                .shadow(color: phaseColor.opacity(0.4), radius: 30)
            
            if viewModel.phase != .idle {
                // Progress dots
                HStack(spacing: 4) {
                    ForEach(0..<20, id: \.self) { i in
                        Circle()
                            .fill(Double(i) / 20.0 < viewModel.progress ? phaseColor : Color.white.opacity(0.15))
                            .frame(width: 6, height: 6)
                    }
                }
                .animation(.linear(duration: 0.3), value: viewModel.progress)
            }
            
            if viewModel.phase != .idle {
                Text(viewModel.phaseLabel)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.5))
                    .tracking(3)
                    .textCase(.uppercase)
            }
            
            if viewModel.phase == .study, !viewModel.sessionIntention.isEmpty {
                Text(viewModel.sessionIntention)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.3))
                    .lineLimit(1)
            }
        }
        .frame(height: 240)
    }
    
    // MARK: - Analog Clock
    
    private var analogClock: some View {
        let size: CGFloat = 220
        let progress = viewModel.progress
        
        return ZStack {
            // Clock face
            Circle()
                .fill(Color.white.opacity(0.04))
                .frame(width: size, height: size)
            
            Circle()
                .strokeBorder(Color.white.opacity(0.1), lineWidth: 3)
                .frame(width: size, height: size)
            
            // Hour markers
            ForEach(0..<12, id: \.self) { i in
                Rectangle()
                    .fill(Color.white.opacity(i % 3 == 0 ? 0.6 : 0.25))
                    .frame(width: i % 3 == 0 ? 3 : 2, height: i % 3 == 0 ? 14 : 8)
                    .offset(y: -size/2 + 16)
                    .rotationEffect(.degrees(Double(i) * 30))
            }
            
            // Progress sweep (like a clock hand sweeping)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    phaseColor.opacity(0.3),
                    style: StrokeStyle(lineWidth: size/2 - 20)
                )
                .frame(width: size - 40, height: size - 40)
                .rotationEffect(.degrees(-90))
            
            // Minute hand (shows progress)
            Rectangle()
                .fill(
                    LinearGradient(colors: [phaseColor, phaseColor.opacity(0.7)], startPoint: .bottom, endPoint: .top)
                )
                .frame(width: 4, height: size/2 - 30)
                .offset(y: -(size/4 - 15))
                .rotationEffect(.degrees(360 * progress))
                .shadow(color: phaseColor.opacity(0.5), radius: 4)
                .animation(.linear(duration: 0.5), value: progress)
            
            // Center cap
            Circle()
                .fill(phaseColor)
                .frame(width: 14, height: 14)
                .shadow(color: phaseColor.opacity(0.5), radius: 6)
            
            // Digital time at bottom
            VStack {
                Spacer()
                Text(viewModel.formattedTime)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .padding(.vertical, 6)
                    .padding(.horizontal, 14)
                    .background(Capsule().fill(Color.black.opacity(0.4)))
            }
            .frame(height: size - 40)
        }
        .frame(width: size, height: size)
    }
    
    // MARK: - Flip Clock
    
    private var flipClock: some View {
        let components = viewModel.formattedTime.split(separator: ":")
        let minutes = components.first ?? "00"
        let seconds = components.count > 1 ? components[1] : "00"
        
        return VStack(spacing: 20) {
            HStack(spacing: 12) {
                flipDigitPair(String(minutes))
                
                // Colon
                VStack(spacing: 12) {
                    Circle()
                        .fill(phaseColor)
                        .frame(width: 10, height: 10)
                    Circle()
                        .fill(phaseColor)
                        .frame(width: 10, height: 10)
                }
                .opacity(0.8)
                
                flipDigitPair(String(seconds))
            }
            
            // Progress bar below
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.white.opacity(0.1))
                    
                    RoundedRectangle(cornerRadius: 4)
                        .fill(
                            LinearGradient(colors: accentGradient, startPoint: .leading, endPoint: .trailing)
                        )
                        .frame(width: geo.size.width * viewModel.progress)
                        .animation(.linear(duration: 0.5), value: viewModel.progress)
                }
            }
            .frame(height: 6)
            .padding(.horizontal, 20)
            
            if viewModel.phase != .idle {
                Text(viewModel.phaseLabel)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.5))
            }
            
            if viewModel.phase == .study, !viewModel.sessionIntention.isEmpty {
                Text(viewModel.sessionIntention)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.3))
                    .lineLimit(1)
            }
        }
        .frame(height: 240)
    }
    
    private func flipDigitPair(_ value: String) -> some View {
        HStack(spacing: 4) {
            ForEach(Array(value.padding(toLength: 2, withPad: "0", startingAt: 0)), id: \.self) { char in
                flipDigit(String(char))
            }
        }
    }
    
    private func flipDigit(_ digit: String) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.12), Color.white.opacity(0.06)],
                        startPoint: .top, endPoint: .bottom
                    )
                )
            
            // Horizontal split line
            Rectangle()
                .fill(Color.black.opacity(0.3))
                .frame(height: 2)
            
            Text(digit)
                .font(.system(size: 56, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.white)
                .contentTransition(.numericText())
        }
        .frame(width: 54, height: 80)
        .shadow(color: .black.opacity(0.3), radius: 4, y: 2)
    }
    
    // MARK: - Arc Clock
    
    private var arcClock: some View {
        let arcSize: CGFloat = 260
        
        return ZStack {
            // Background arc
            Circle()
                .trim(from: 0.15, to: 0.85)
                .stroke(Color.white.opacity(0.08), style: StrokeStyle(lineWidth: 20, lineCap: .round))
                .frame(width: arcSize, height: arcSize)
                .rotationEffect(.degrees(90))
            
            // Progress arc
            Circle()
                .trim(from: 0.15, to: 0.15 + (0.7 * viewModel.progress))
                .stroke(
                    LinearGradient(colors: accentGradient, startPoint: .leading, endPoint: .trailing),
                    style: StrokeStyle(lineWidth: 20, lineCap: .round)
                )
                .frame(width: arcSize, height: arcSize)
                .rotationEffect(.degrees(90))
                .shadow(color: phaseColor.opacity(0.5), radius: 10)
                .animation(.linear(duration: 0.5), value: viewModel.progress)
            
            // Tick marks
            ForEach(0..<11, id: \.self) { i in
                let angle = 126 + Double(i) * 25.2 // Spread across the arc
                Circle()
                    .fill(Color.white.opacity(0.3))
                    .frame(width: 4, height: 4)
                    .offset(y: -arcSize/2 - 16)
                    .rotationEffect(.degrees(angle))
            }
            
            // Center content
            VStack(spacing: 8) {
                Text(viewModel.formattedTime)
                    .font(.system(size: 52, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .foregroundStyle(.white)
                    .shadow(color: phaseColor.opacity(0.3), radius: 15)
                
                if viewModel.phase != .idle {
                    Text(viewModel.phaseLabel)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.5))
                }
                
                if viewModel.phase == .study, !viewModel.sessionIntention.isEmpty {
                    Text(viewModel.sessionIntention)
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.3))
                        .lineLimit(1)
                        .frame(maxWidth: 180)
                }
            }
            .offset(y: -10)
            
            // Percentage at bottom
            Text("\(Int(viewModel.progress * 100))%")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(phaseColor)
                .offset(y: arcSize/2 - 30)
        }
        .frame(width: arcSize, height: arcSize)
    }
    
    // MARK: - Shared Clock Center Content
    
    private var clockCenterContent: some View {
        VStack(spacing: 6) {
            Text(viewModel.formattedTime)
                .font(.system(size: 48, weight: .bold, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText())
                .foregroundStyle(.white)
                .shadow(color: phaseColor.opacity(0.3), radius: 20)

            if viewModel.phase != .idle {
                Text(viewModel.phaseLabel)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.5))
            }

            if viewModel.phase == .study, !viewModel.sessionIntention.isEmpty {
                Text(viewModel.sessionIntention)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.3))
                    .lineLimit(1)
                    .frame(maxWidth: 200)
            }
        }
    }

    // MARK: - Phase pill + dots
    private var phasePill: some View {
        VStack(spacing: 8) {
            Text(viewModel.phaseLabel.uppercased())
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .tracking(2.5)
                .foregroundStyle(.white.opacity(0.75))
                .padding(.horizontal, 14).padding(.vertical, 5)
                .background(
                    Capsule().fill(phaseColor.opacity(0.18))
                        .overlay(Capsule().strokeBorder(phaseColor.opacity(0.28), lineWidth: 1))
                )
                .accessibilityLabel("Phase: \(viewModel.phaseLabel)")
            HStack(spacing: 6) {
                let total = viewModel.settings.sessionsBeforeLongBreak
                ForEach(0..<total, id: \.self) { i in
                    let filled = i < viewModel.completedSessions % total
                    RoundedRectangle(cornerRadius: 2)
                        .fill(filled ? phaseColor : Color.white.opacity(0.12))
                        .frame(width: filled ? 18 : 8, height: 4)
                        .animation(.spring(response: 0.4), value: viewModel.completedSessions)
                }
            }
        }
    }

    // MARK: - Idle controls
    private var idleControls: some View {
        VStack(spacing: 10) {
            TaskLabelPickerView(selectedName: $viewModel.currentTaskLabel)
            HStack(spacing: 8) {
                ForEach([15, 25, 45, 60], id: \.self) { m in durationChip(m) }
            }
            HStack(spacing: 18) {
                stepperBtn("minus") {
                    guard viewModel.settings.studyMinutes > 1 else { return }
                    viewModel.settings.studyMinutes -= 1
                    viewModel.noteManualDurationSelection()
                    viewModel.saveSettings()
                    viewModel.formattedTime = String(format: "%02d:00", viewModel.settings.studyMinutes)
                }
                Text("\(viewModel.settings.studyMinutes) min")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .monospacedDigit().foregroundStyle(.white.opacity(0.8))
                    .frame(minWidth: 60, alignment: .center)
                stepperBtn("plus") {
                    guard viewModel.settings.studyMinutes < 120 else { return }
                    viewModel.settings.studyMinutes += 1
                    viewModel.noteManualDurationSelection()
                    viewModel.saveSettings()
                    viewModel.formattedTime = String(format: "%02d:00", viewModel.settings.studyMinutes)
                }
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.04))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
            .strokeBorder(Color.white.opacity(0.07), lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    // MARK: - Session strip
    private var sessionStrip: some View {
        HStack(spacing: 8) {
            sessionChip("clock.fill",           "Length", "\(viewModel.settings.studyMinutes)m")
            sessionChip("square.grid.2x2.fill",  "Cycle",  "\((viewModel.completedSessions % viewModel.settings.sessionsBeforeLongBreak) + 1) / \(viewModel.settings.sessionsBeforeLongBreak)")
            sessionChip("sparkles",              "Status", viewModel.isRunning ? "Running" : "Paused")
        }
    }

    private func sessionChip(_ icon: String, _ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 4) {
                Image(systemName: icon).font(.system(size: 10, weight: .semibold)).foregroundStyle(phaseColor)
                Text(label.uppercased())
                    .font(.system(size: 8, weight: .heavy, design: .rounded))
                    .tracking(1.0).foregroundStyle(.white.opacity(0.4))
            }
            Text(value)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10).padding(.vertical, 8)
        .background(Color.white.opacity(0.05))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
            .strokeBorder(Color.white.opacity(0.07), lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: - Duration chip
    @ViewBuilder
    private func durationChip(_ minutes: Int) -> some View {
        let sel = viewModel.settings.studyMinutes == minutes
        Button {
            viewModel.settings.studyMinutes = minutes
            viewModel.noteManualDurationSelection()
            viewModel.saveSettings()
            viewModel.formattedTime = String(format: "%02d:00", minutes)
        } label: {
            Text("\(minutes)m")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .padding(.horizontal, 14).padding(.vertical, 7)
                .foregroundStyle(sel ? .white : .white.opacity(0.5))
                .background(sel
                    ? AnyShapeStyle(LinearGradient(colors: accentGradient, startPoint: .leading, endPoint: .trailing))
                    : AnyShapeStyle(Color.white.opacity(0.07)))
                .clipShape(Capsule())
                .overlay(Capsule().strokeBorder(sel ? .clear : Color.white.opacity(0.08), lineWidth: 1))
        }
    }

    private func stepperBtn(_ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .bold))
                .frame(width: 34, height: 34)
                .foregroundStyle(.white.opacity(0.7))
                .background(Color.white.opacity(0.09))
                .clipShape(Circle())
        }
    }

    // MARK: - Play row
    private var playRow: some View {
        HStack(spacing: 0) {
            Button { HapticsService.shared.buttonTap(); viewModel.reset() } label: {
                Image(systemName: "arrow.counterclockwise")
                    .font(.system(size: 19, weight: .semibold))
                    .frame(width: 52, height: 52)
                    .foregroundStyle(.white.opacity(0.75))
                    .background(Color.white.opacity(0.09))
                    .clipShape(Circle())
                    .overlay(Circle().strokeBorder(Color.white.opacity(0.09), lineWidth: 1))
            }
            .disabled(viewModel.phase == .idle)
            .opacity(viewModel.phase == .idle ? 0.3 : 1.0)
            .accessibilityLabel("Reset")

            Spacer()

            Button {
                HapticsService.shared.mediumTap()
                if viewModel.isRunning { viewModel.pause() }
                else if viewModel.phase == .idle { viewModel.showIntentionSheet = true }
                else { viewModel.resume() }
            } label: {
                Image(systemName: viewModel.isRunning ? "pause.fill" : "play.fill")
                    .font(.system(size: 28, weight: .bold))
                    .frame(width: 76, height: 76)
                    .foregroundColor(.white)
                    .background(LinearGradient(colors: accentGradient,
                                               startPoint: .topLeading, endPoint: .bottomTrailing))
                    .clipShape(Circle())
                    .shadow(color: phaseColor.opacity(0.55), radius: 18, y: 6)
                    .overlay(Circle().strokeBorder(.white.opacity(0.15), lineWidth: 1.5))
            }
            .accessibilityLabel(viewModel.isRunning ? "Pause" : "Start")

            Spacer()

            Button {
                HapticsService.shared.buttonTap()
                if viewModel.phase == .study {
                    viewModel.showStudyEndOptions = true
                } else {
                    viewModel.skip()
                }
            } label: {
                Image(systemName: viewModel.phase == .study ? "checkmark.circle.fill" : "forward.fill")
                    .font(.system(size: 19, weight: .semibold))
                    .frame(width: 52, height: 52)
                    .foregroundStyle(.white.opacity(0.75))
                    .background(Color.white.opacity(0.09))
                    .clipShape(Circle())
                    .overlay(Circle().strokeBorder(Color.white.opacity(0.09), lineWidth: 1))
            }
            .disabled(viewModel.phase == .idle)
            .opacity(viewModel.phase == .idle ? 0.3 : 1.0)
            .accessibilityLabel(viewModel.phase == .study ? "Finish Study Options" : "Skip")
        }
    }
}

#Preview {
    NavigationStack {
        TimerView()
            .environmentObject(TimerViewModel())
            .environmentObject(ThemeManager())
    }
}
