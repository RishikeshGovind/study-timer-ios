//
//  ExportShareView.swift
//  study-timer
//
//  Focus Study Timer – Export stats as CSV or share an image card.
//

import SwiftUI

struct ExportShareView: View {
    @EnvironmentObject var statsVM: StatsViewModel
    @EnvironmentObject var theme: ThemeManager

    @State private var showShareSheet = false
    @State private var shareItems: [Any] = []

    var body: some View {
        Form {
            Section {
                // Preview card
                ShareCardView(stats: statsVM.stats, accent: theme.accentTheme.color)
                    .frame(maxWidth: .infinity)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }

            Section("Share") {
                Button(action: shareImage) {
                    Label("Share Stats Card", systemImage: "square.and.arrow.up")
                }

                Button(action: shareCSV) {
                    Label("Export as CSV", systemImage: "doc.text")
                }
            }

            Section {
                Text("Share your progress with friends or save your data for analysis.")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.5))
            }
        }
        .scrollContentBackground(.hidden)
        .background(
            LinearGradient(colors: [Color(red: 0.06, green: 0.07, blue: 0.14), Color(red: 0.08, green: 0.09, blue: 0.18)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
        )
        .navigationTitle("Export")
        .toolbarColorScheme(.dark, for: .navigationBar)
        .sheet(isPresented: $showShareSheet) {
            ActivityView(items: shareItems)
        }
        .onAppear { statsVM.refresh() }
    }

    private func shareImage() {
        let image = ExportService.renderShareCard(
            stats: statsVM.stats,
            accent: theme.accentTheme.color
        )
        shareItems = [image]
        showShareSheet = true
    }

    private func shareCSV() {
        guard let url = ExportService.csvFileURL(from: statsVM.stats) else { return }
        shareItems = [url]
        showShareSheet = true
    }
}

// MARK: - UIKit Activity View Controller wrapper

struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

#Preview {
    NavigationStack {
        ExportShareView()
            .environmentObject(StatsViewModel())
            .environmentObject(ThemeManager())
    }
}
