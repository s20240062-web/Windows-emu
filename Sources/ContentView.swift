import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @EnvironmentObject private var store: VMStore
    @State private var showingNewVM = false
    @State private var newVMName = ""

    var body: some View {
        NavigationStack {
            List {
                if store.machines.isEmpty {
                    ContentUnavailableView(
                        "仮想マシンがありません",
                        systemImage: "desktopcomputer",
                        description: Text("右上の + から仮想マシンを作成してください")
                    )
                }
                ForEach(store.machines) { machine in
                    NavigationLink(value: machine.id) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(machine.name).font(.headline)
                            Text("RAM \(machine.ramMB) MB ・ CPU \(machine.cpuCores) コア")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(machine.diskFileName ?? "ディスク未設定")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .onDelete(perform: store.remove)
            }
            .navigationTitle("Windows-emu")
            .navigationDestination(for: UUID.self) { id in
                if let machine = store.machines.first(where: { $0.id == id }) {
                    VMDetailView(machine: machine)
                }
            }
            .toolbar {
                Button {
                    newVMName = "Windows \(store.machines.count + 1)"
                    showingNewVM = true
                } label: {
                    Image(systemName: "plus")
                }
            }
            .alert("新しい仮想マシン", isPresented: $showingNewVM) {
                TextField("名前", text: $newVMName)
                Button("作成") {
                    let name = newVMName.trimmingCharacters(in: .whitespaces)
                    store.add(name: name.isEmpty ? "Windows" : name)
                }
                Button("キャンセル", role: .cancel) {}
            }
        }
    }
}

struct VMDetailView: View {
    @EnvironmentObject private var store: VMStore
    @State var machine: VirtualMachine
    @State private var showingImporter = false
    @State private var poweredOn = false
    @State private var consoleText = ""
    @State private var cpuInfo = ""

    var body: some View {
        Form {
            Section("画面") {
                ZStack {
                    Color.black
                    if consoleText.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: poweredOn ? "hourglass" : "power")
                                .font(.largeTitle)
                                .foregroundStyle(.white.opacity(0.7))
                            Text(poweredOn ? "ディスク未設定" : "電源オフ")
                                .foregroundStyle(.white.opacity(0.7))
                        }
                    } else {
                        Text(consoleText)
                            .font(.system(.caption, design: .monospaced))
                            .foregroundStyle(.green)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                            .padding(8)
                    }
                }
                .aspectRatio(16.0 / 9.0, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .listRowInsets(EdgeInsets())

                Button(poweredOn ? "電源を切る" : "電源を入れる") {
                    poweredOn.toggle()
                    if !poweredOn {
                        consoleText = ""
                        cpuInfo = ""
                    }
                }
                Button("テストROM実行（8086コア確認）") {
                    let pc = IBMPC()
                    pc.runTestROM()
                    poweredOn = true
                    consoleText = pc.screenText
                    cpuInfo = pc.cpu.registerDump
                        + "\n実行命令数: \(pc.cpu.executed)"
                        + (pc.cpu.lastError.map { "\nエラー: \($0)" } ?? "")
                }
                if !cpuInfo.isEmpty {
                    Text(cpuInfo)
                        .font(.system(.caption2, design: .monospaced))
                }
            }

            Section("ハードウェア") {
                Stepper("RAM: \(machine.ramMB) MB", value: $machine.ramMB, in: 16...8192, step: 16)
                Stepper("CPU: \(machine.cpuCores) コア", value: $machine.cpuCores, in: 1...8)
            }

            Section("ディスク") {
                Text(machine.diskFileName ?? "未設定")
                    .foregroundStyle(machine.diskFileName == nil ? .secondary : .primary)
                Button("ディスクイメージを取り込む") {
                    showingImporter = true
                }
            }
        }
        .navigationTitle(machine.name)
        .onChange(of: machine) { _, newValue in
            store.update(newValue)
        }
        .fileImporter(
            isPresented: $showingImporter,
            allowedContentTypes: [.data],
            allowsMultipleSelection: false
        ) { result in
            if case .success(let urls) = result, let url = urls.first {
                machine.diskFileName = url.lastPathComponent
            }
        }
    }
}
