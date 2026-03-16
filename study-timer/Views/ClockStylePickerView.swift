//
//  ClockStylePickerView.swift
//  study-timer
//
//  Focus Study Timer – Clock style selection screen.
//

import SwiftUI

struct ClockStylePickerView: View {
    @EnvironmentObject var timerVM: TimerViewModel
    @Environment(\.dismiss) private var dismiss
    
    private let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header
                VStack(spacing: 8) {
                    Text("Choose Your Style")
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    
                    Text("Pick a clock display that suits your focus")
                        .font(.system(size: 14, design: .rounded))
                        .foregroundStyle(.white.opacity(0.5))
                }
                .padding(.top, 12)
                
                // Style grid
                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(ClockStyle.allCases) { style in
                        ClockStyleCard(
                            style: style,
                            isSelected: timerVM.clockStyle == style
                        ) {
                            timerVM.clockStyle = style
                            var newSettings = timerVM.settings
                            newSettings.clockStyle = style
                            timerVM.settings = newSettings
                            timerVM.saveSettings()
                            HapticsService.shared.selectionChanged()
                        }
                    }
                }
                .padding(.horizontal)
            }
            .padding(.bottom, 24)
        }
        .background(
            LinearGradient(
                colors: [Color(red: 0.06, green: 0.07, blue: 0.14), Color(red: 0.08, green: 0.09, blue: 0.18)],
                startPoint: .top, endPoint: .bottom
            ).ignoresSafeArea()
        )
        .navigationTitle("Clock Style")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
    }
}

struct ClockStyleCard: View {
    let style: ClockStyle
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 14) {
                // Preview area
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.white.opacity(0.04))
                        .frame(height: 120)
                    
                    clockPreview(for: style)
                }
                
                // Label
                VStack(spacing: 4) {
                    HStack(spacing: 6) {
                        Image(systemName: style.icon)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(isSelected ? .blue : .white.opacity(0.6))
                        
                        Text(style.rawValue)
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white)
                    }
                    
                    Text(style.description)
                        .font(.system(size: 11, design: .rounded))
                        .foregroundStyle(.white.opacity(0.4))
                        .lineLimit(1)
                }
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color.white.opacity(isSelected ? 0.08 : 0.03))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .strokeBorder(
                        isSelected ? Color.blue : Color.white.opacity(0.08),
                        lineWidth: isSelected ? 2 : 1
                    )
            )
        }
        .buttonStyle(.plain)
    }
    
    @ViewBuilder
    private func clockPreview(for style: ClockStyle) -> some View {
        switch style {
        case .ring:
            ringPreview
        case .minimal:
            minimalPreview
        case .analog:
            analogPreview
        case .flip:
            flipPreview
        case .arc:
            arcPreview
        }
    }
    
    private var ringPreview: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.1), lineWidth: 6)
                .frame(width: 70, height: 70)
            
            Circle()
                .trim(from: 0, to: 0.65)
                .stroke(
                    LinearGradient(colors: [.blue, .cyan], startPoint: .topLeading, endPoint: .bottomTrailing),
                    style: StrokeStyle(lineWidth: 5, lineCap: .round)
                )
                .frame(width: 70, height: 70)
                .rotationEffect(.degrees(-90))
            
            Text("25:00")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
        }
    }
    
    private var minimalPreview: some View {
        VStack(spacing: 6) {
            Text("25:00")
                .font(.system(size: 28, weight: .thin, design: .rounded))
                .foregroundStyle(.white)
            
            HStack(spacing: 2) {
                ForEach(0..<10, id: \.self) { i in
                    Circle()
                        .fill(i < 6 ? Color.blue : Color.white.opacity(0.2))
                        .frame(width: 4, height: 4)
                }
            }
        }
    }
    
    private var analogPreview: some View {
        ZStack {
            Circle()
                .strokeBorder(Color.white.opacity(0.2), lineWidth: 2)
                .frame(width: 70, height: 70)
            
            // Hour marks
            ForEach([0, 3, 6, 9], id: \.self) { i in
                Rectangle()
                    .fill(Color.white.opacity(0.4))
                    .frame(width: 2, height: 6)
                    .offset(y: -28)
                    .rotationEffect(.degrees(Double(i) * 30))
            }
            
            // Hand
            Rectangle()
                .fill(Color.blue)
                .frame(width: 2, height: 24)
                .offset(y: -12)
                .rotationEffect(.degrees(234))
            
            Circle()
                .fill(Color.blue)
                .frame(width: 6, height: 6)
        }
    }
    
    private var flipPreview: some View {
        HStack(spacing: 4) {
            ForEach(["2", "5"], id: \.self) { digit in
                ZStack {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.white.opacity(0.1))
                    Rectangle()
                        .fill(Color.black.opacity(0.2))
                        .frame(height: 1)
                    Text(digit)
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }
                .frame(width: 24, height: 36)
            }
            
            Text(":")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.blue)
            
            ForEach(["0", "0"], id: \.self) { digit in
                ZStack {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.white.opacity(0.1))
                    Rectangle()
                        .fill(Color.black.opacity(0.2))
                        .frame(height: 1)
                    Text(digit)
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }
                .frame(width: 24, height: 36)
            }
        }
    }
    
    private var arcPreview: some View {
        ZStack {
            Circle()
                .trim(from: 0.15, to: 0.85)
                .stroke(Color.white.opacity(0.1), style: StrokeStyle(lineWidth: 8, lineCap: .round))
                .frame(width: 80, height: 80)
                .rotationEffect(.degrees(90))
            
            Circle()
                .trim(from: 0.15, to: 0.60)
                .stroke(
                    LinearGradient(colors: [.blue, .cyan], startPoint: .leading, endPoint: .trailing),
                    style: StrokeStyle(lineWidth: 8, lineCap: .round)
                )
                .frame(width: 80, height: 80)
                .rotationEffect(.degrees(90))
            
            Text("25:00")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .offset(y: -5)
            
            Text("65%")
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundStyle(.blue)
                .offset(y: 28)
        }
    }
}

#Preview {
    NavigationStack {
        ClockStylePickerView()
            .environmentObject(TimerViewModel())
    }
}
