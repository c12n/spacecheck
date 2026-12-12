import SwiftUI
import Charts

/// Liquid Glass card on iOS 26+, material card before that.
struct GlassCard: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: .rect(cornerRadius: 20))
        } else {
            content.background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
        }
    }
}

extension View {
    func glassCard() -> some View { modifier(GlassCard()) }
}

struct ContentView: View {
    @State private var result: ScanResult? = nil
    @State private var scanning = false
    @State private var pendingClear: FolderStat? = nil
    @State private var freedMessage: String? = nil

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    header
                    if scanning {
                        ProgressView("Scanning this app's sandbox…")
                            .padding()
                    } else if let result {
                        deviceCard(result)
                        folderCard(result)
                        if !result.categories.isEmpty { categoryCard(result) }
                        if !result.largest.isEmpty { largestCard(result) }
                        iCloudCard(result)
                    } else {
                        Text("Tap Scan to measure this app's own storage.")
                            .foregroundStyle(.secondary)
                            .padding()
                    }
                    scanButton
                }
                .padding()
            }
            .background(
                LinearGradient(colors: [.teal.opacity(0.18), .clear, .indigo.opacity(0.16)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                    .ignoresSafeArea()
            )
            .navigationTitle("SpaceCheck")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear { if result == nil { scan() } }
            .confirmationDialog(
                pendingClear.map { "Clear \($0.name)?" } ?? "",
                isPresented: Binding(get: { pendingClear != nil },
                                     set: { if !$0 { pendingClear = nil } }),
                titleVisibility: .visible
            ) {
                if let folder = pendingClear {
                    Button("Clear \(formatBytes(folder.bytes))", role: .destructive) {
                        clear(folder)
                    }
                }
                Button("Cancel", role: .cancel) { pendingClear = nil }
            } message: {
                if let folder = pendingClear {
                    Text("This deletes the contents of \(folder.name) inside this app's sandbox and frees about \(formatBytes(folder.bytes)). The app may recreate cache files as needed.")
                }
            }
            .alert("Cleared", isPresented: Binding(get: { freedMessage != nil },
                                                    set: { if !$0 { freedMessage = nil } })) {
                Button("OK", role: .cancel) { freedMessage = nil }
            } message: {
                Text(freedMessage ?? "")
            }
        }
    }

    private var header: some View {
        VStack(spacing: 6) {
            Image(systemName: "internaldrive")
                .font(.system(size: 40))
                .foregroundStyle(.teal)
            Text("SpaceCheck")
                .font(.system(size: 36, weight: .bold, design: .rounded))
            Text("Storage analyzer for this app's own sandbox. No other app's data is read, ever.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
    }

    private var scanButton: some View {
        Button {
            scan()
        } label: {
            Label(scanning ? "Scanning…" : "Scan again", systemImage: "arrow.clockwise")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
        }
        .buttonStyle(.borderedProminent)
        .tint(.teal)
        .disabled(scanning)
    }

    private func deviceCard(_ result: ScanResult) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Device storage", systemImage: "iphone")
                .font(.headline)
            if result.deviceTotal > 0 {
                let used = result.deviceTotal - result.deviceFree
                ProgressView(value: Double(used), total: Double(result.deviceTotal))
                    .tint(.teal)
                HStack {
                    Text("\(formatBytes(result.deviceFree)) free")
                    Spacer()
                    Text("of \(formatBytes(result.deviceTotal))")
                        .foregroundStyle(.secondary)
                }
                .font(.subheadline)
            } else {
                Text("Device capacity unavailable.")
                    .foregroundStyle(.secondary)
            }
            Divider()
            HStack {
                Text("This app's sandbox")
                Spacer()
                Text("\(formatBytes(result.totalBytes)) | \(result.totalFiles) files")
                    .foregroundStyle(.secondary)
            }
            .font(.subheadline)
            Text("Scanned \(result.scannedAt.formatted(date: .abbreviated, time: .shortened))")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .glassCard()
    }

    private func folderCard(_ result: ScanResult) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Sandbox folders", systemImage: "folder")
                .font(.headline)
            ForEach(result.folders) { folder in
                HStack(spacing: 10) {
                    Image(systemName: folder.clearable ? "trash.circle" : "folder.fill")
                        .foregroundStyle(folder.clearable ? .orange : .teal)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(folder.name)
                            .font(.subheadline.weight(.semibold))
                        Text("\(folder.fileCount) files")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(formatBytes(folder.bytes))
                        .font(.subheadline.monospacedDigit())
                    if folder.clearable && folder.bytes > 0 {
                        Button("Clear") { pendingClear = folder }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .glassCard()
    }

    private func categoryCard(_ result: ScanResult) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("By category", systemImage: "chart.pie")
                .font(.headline)
            Chart(result.categories) { category in
                SectorMark(
                    angle: .value("Bytes", category.bytes),
                    innerRadius: .ratio(0.55),
                    angularInset: 1.5
                )
                .cornerRadius(4)
                .foregroundStyle(by: .value("Category", category.name))
            }
            .frame(height: 220)
            ForEach(result.categories) { category in
                HStack {
                    Text(category.name)
                    Spacer()
                    Text(formatBytes(category.bytes))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                .font(.subheadline)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .glassCard()
    }

    private func largestCard(_ result: ScanResult) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Largest files", systemImage: "list.number")
                .font(.headline)
            ForEach(result.largest) { file in
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(file.name)
                            .font(.subheadline.weight(.medium))
                            .lineLimit(1)
                        Spacer()
                        Text(formatBytes(file.bytes))
                            .font(.subheadline.monospacedDigit())
                    }
                    Text(file.path)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .glassCard()
    }

    private func iCloudCard(_ result: ScanResult) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("iCloud container", systemImage: "icloud")
                .font(.headline)
            if let bytes = result.iCloudBytes {
                HStack {
                    Text("This app's container")
                    Spacer()
                    Text(formatBytes(bytes))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                .font(.subheadline)
            }
            Text(result.iCloudNote)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .glassCard()
    }

    private func scan() {
        scanning = true
        DispatchQueue.global(qos: .userInitiated).async {
            let scanned = StorageScanner.scan()
            DispatchQueue.main.async {
                result = scanned
                scanning = false
            }
        }
    }

    private func clear(_ folder: FolderStat) {
        pendingClear = nil
        scanning = true
        DispatchQueue.global(qos: .userInitiated).async {
            let freed = StorageScanner.clearFolder(at: folder.path)
            let scanned = StorageScanner.scan()
            DispatchQueue.main.async {
                result = scanned
                scanning = false
                freedMessage = "Cleared \(folder.name) and freed \(formatBytes(freed))."
            }
        }
    }
}
