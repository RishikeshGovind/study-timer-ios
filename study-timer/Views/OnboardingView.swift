//
//  OnboardingView.swift
//  study-timer
//
//  Focus Study Timer – First-launch onboarding walkthrough.
//

import SwiftUI

struct OnboardingView: View {
    @Binding var hasCompletedOnboarding: Bool
    @State private var currentPage = 0
    @State private var selectedMinutes: Int = 25

    private let pages: [(icon: String, eyebrow: String, title: String, subtitle: String)] = [
        ("timer", "Welcome", "Build a calmer study rhythm", "Run focused sessions, protect your attention, and keep momentum without overthinking setup."),
        ("brain.head.profile", "Method", "Work in clear cycles", "Study deeply, recover with intentional breaks, and let the app guide the next step."),
        ("bell.badge.fill", "Support", "Stay nudged, not nagged", "Gentle reminders and progress cues keep you on track while the interface stays quiet."),
        ("clock.fill", "Setup", "Choose your starting session", "Pick a focus length that feels realistic today. You can fine-tune everything later.")
    ]

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.06, green: 0.09, blue: 0.18),
                    Color(red: 0.04, green: 0.06, blue: 0.12),
                    Color.black
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            Circle()
                .fill(Color.blue.opacity(0.24))
                .frame(width: 320, height: 320)
                .blur(radius: 60)
                .offset(x: -120, y: -240)

            Circle()
                .fill(Color.cyan.opacity(0.16))
                .frame(width: 280, height: 280)
                .blur(radius: 70)
                .offset(x: 120, y: 280)

            VStack(spacing: 0) {
                header

                TabView(selection: $currentPage) {
                    ForEach(0..<pages.count, id: \.self) { index in
                        Group {
                            if index == pages.count - 1 {
                                durationPickerPage
                            } else {
                                infoPage(pages[index])
                            }
                        }
                        .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut(duration: 0.3), value: currentPage)

                footer
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 20)
        }
    }

    private var header: some View {
        HStack {
            Text("Focus Timer")
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(.white.opacity(0.92))

            Spacer()

            if currentPage < pages.count - 1 {
                Button("Skip") {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        currentPage = pages.count - 1
                    }
                }
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.72))
            }
        }
        .padding(.bottom, 20)
    }

    private func infoPage(_ page: (icon: String, eyebrow: String, title: String, subtitle: String)) -> some View {
        VStack(alignment: .leading, spacing: 24) {
            Spacer(minLength: 12)

            ZStack {
                RoundedRectangle(cornerRadius: 32, style: .continuous)
                    .fill(Color.white.opacity(0.08))
                    .frame(width: 112, height: 112)
                    .overlay(
                        RoundedRectangle(cornerRadius: 32, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.10), lineWidth: 1)
                    )

                Image(systemName: page.icon)
                    .font(.system(size: 44, weight: .medium))
                    .foregroundStyle(
                        LinearGradient(colors: [Color.white, Color.cyan], startPoint: .top, endPoint: .bottom)
                    )
            }
            .padding(.bottom, 8)

            Text(page.eyebrow.uppercased())
                .font(.system(size: 12, weight: .heavy, design: .rounded))
                .tracking(2.2)
                .foregroundStyle(.white.opacity(0.55))

            Text(page.title)
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
                .multilineTextAlignment(.leading)

            Text(page.subtitle)
                .font(.system(size: 16, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.68))
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
                .multilineTextAlignment(.leading)

            Spacer()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(28)
        .glassCard()
    }

    private var featureList: some View {
        VStack(alignment: .leading, spacing: 14) {
            onboardingFeature(title: "Fast start", subtitle: "Open the app and begin a session in one tap.")
            onboardingFeature(title: "Gentle structure", subtitle: "Breaks, streaks, and progress all stay visible without clutter.")
            onboardingFeature(title: "Flexible setup", subtitle: "Adjust timing, sounds, and reminders whenever your routine changes.")
        }
    }

    private func onboardingFeature(title: String, subtitle: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Circle()
                .fill(Color.white.opacity(0.14))
                .frame(width: 10, height: 10)
                .padding(.top, 6)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                Text(subtitle)
                    .font(.system(size: 14, design: .rounded))
                    .foregroundStyle(.white.opacity(0.62))
            }
        }
    }

    private var durationPickerPage: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("Starting session")
                .font(.system(size: 12, weight: .heavy, design: .rounded))
                .tracking(2.2)
                .foregroundStyle(.white.opacity(0.55))
                .padding(.top, 8)

            Text("Pick a duration you can actually finish")
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
                .multilineTextAlignment(.leading)
                .padding(.top, 4)

            Text("A smaller win is better than an ambitious plan you avoid. You can always change this in Settings.")
                .font(.system(size: 17, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.7))
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
                .multilineTextAlignment(.leading)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                ForEach([15, 25, 45, 60], id: \ .self) { minutes in
                    Button {
                        selectedMinutes = minutes
                    } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("\(minutes) min")
                                .font(.system(size: 20, weight: .bold, design: .rounded))
                            Text(durationDescription(for: minutes))
                                .font(.system(size: 13, weight: .medium, design: .rounded))
                                .foregroundStyle(.white.opacity(0.7))
                                .multilineTextAlignment(.leading)
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 108, alignment: .leading)
                        .padding(18)
                        .background(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .fill(selectedMinutes == minutes ? Color.blue.opacity(0.88) : Color.white.opacity(0.07))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                                        .strokeBorder(
                                            selectedMinutes == minutes ? Color.white.opacity(0.36) : Color.white.opacity(0.08),
                                            lineWidth: 1
                                        )
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            // Removed advice text for more space

            Spacer()
        }
        .frame(maxWidth: .infinity, minHeight: 0, alignment: .leading)
        .padding(.top, 16)
        .padding(.bottom, 16)
        .padding(.horizontal, 28)
        .glassCard()
    }

    private var footer: some View {
        VStack(spacing: 18) {
            HStack(spacing: 8) {
                ForEach(0..<pages.count, id: \.self) { index in
                    Capsule()
                        .fill(index == currentPage ? Color.white : Color.white.opacity(0.24))
                        .frame(width: index == currentPage ? 26 : 8, height: 8)
                        .animation(.spring(response: 0.28, dampingFraction: 0.82), value: currentPage)
                }
            }
            .padding(.top, 18)

            Button(action: advance) {
                HStack {
                    Text(currentPage < pages.count - 1 ? "Continue" : "Get Started")
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                    Spacer()
                    Image(systemName: currentPage < pages.count - 1 ? "arrow.right" : "checkmark")
                        .font(.system(size: 15, weight: .bold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 22)
                .padding(.vertical, 18)
                .background(
                    LinearGradient(
                        colors: [Color.blue, Color.cyan],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(.top, 20)
    }

    private func durationDescription(for minutes: Int) -> String {
        switch minutes {
        case 15: return "Quick restart"
        case 25: return "Balanced focus"
        case 45: return "Deep work block"
        case 60: return "Long session"
        default: return "Custom pace"
        }
    }

    private func advance() {
        if currentPage < pages.count - 1 {
            withAnimation(.easeInOut(duration: 0.25)) {
                currentPage += 1
            }
        } else {
            finishOnboarding()
        }
    }

    private func finishOnboarding() {
        var settings = TimerSettings.load()
        settings.studyMinutes = selectedMinutes
        settings.save()

        NotificationService.shared.requestPermission()
        UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")

        withAnimation(.easeInOut(duration: 0.35)) {
            hasCompletedOnboarding = true
        }
    }
}

#Preview {
    OnboardingView(hasCompletedOnboarding: .constant(false))
}
