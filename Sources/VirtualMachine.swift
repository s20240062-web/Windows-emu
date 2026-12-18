import Foundation

struct VirtualMachine: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var ramMB: Int = 512
    var cpuCores: Int = 1
    var diskFileName: String? = nil
    var createdAt: Date = Date()
}

@MainActor
final class VMStore: ObservableObject {
    @Published var machines: [VirtualMachine] = [] {
        didSet { save() }
    }

    private var fileURL: URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return dir.appendingPathComponent("machines.json")
    }

    init() {
        if let data = try? Data(contentsOf: fileURL),
           let decoded = try? JSONDecoder().decode([VirtualMachine].self, from: data) {
            machines = decoded
        }
    }

    func add(name: String) {
        machines.append(VirtualMachine(name: name))
    }

    func remove(at offsets: IndexSet) {
        machines.remove(atOffsets: offsets)
    }

    func update(_ machine: VirtualMachine) {
        if let index = machines.firstIndex(where: { $0.id == machine.id }) {
            machines[index] = machine
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(machines) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }
}
