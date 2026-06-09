import SwiftUI

// MARK: - AI 报告视图

struct AIReportView: View {
    @Environment(AIViewModel.self) private var viewModel
    @State private var selectedType: ReportType = .daily
    @State private var showExportSheet: Bool = false

    var body: some View {
        VStack(spacing: DesignSystem.Spacing.lg) {
            Picker(loc("Report Type"), selection: $selectedType) {
                Text(loc("Daily")).tag(ReportType.daily)
                Text(loc("Weekly")).tag(ReportType.weekly)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(.horizontal, DesignSystem.Spacing.md)
            .disabled(!viewModel.isAvailable)

            if viewModel.isAvailable {
                Button {
                    let data = viewModel.buildReportData(type: selectedType)
                    Task { await viewModel.generateReport(type: selectedType, data: data) }
                } label: {
                    Label(loc("Generate Report"), systemImage: "wand.and.stars")
                }
                .buttonStyle(.borderedProminent)
                .disabled(viewModel.isLoading)
            }

            // 报告内容
            if !viewModel.reportContent.isEmpty {
                GlassmorphismCard {
                    ScrollView {
                        Text(viewModel.reportContent)
                            .font(.callout)
                            .textSelection(.enabled)
                    }
                    .frame(maxHeight: 400)
                }

                // 导出按钮
                HStack {
                    Button {
                        showExportSheet = true
                    } label: {
                        Label(loc("Export as Markdown"), systemImage: "arrow.down.doc")
                    }

                    Button {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(viewModel.reportContent, forType: .string)
                    } label: {
                        Label(loc("Copy"), systemImage: "doc.on.doc")
                    }
                }
            }
        }
        .padding(DesignSystem.Spacing.lg)
    }
}
