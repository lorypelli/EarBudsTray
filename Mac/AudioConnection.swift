import IOBluetooth
import Observation

@Observable
final class AudioConnection: NSObject {
    private static let pageTimeout: BluetoothHCIPageTimeout = 8000

    private(set) var isConnected = false
    private(set) var target: Bool?
    private(set) var failure: String?

    @ObservationIgnored private let store: EarbudsStore
    @ObservationIgnored private var address: String?
    @ObservationIgnored private var hasTried = false
    @ObservationIgnored private var automaticAttempt: Task<Void, Never>?
    @ObservationIgnored private var awayTimer: Task<Void, Never>?

    init(store: EarbudsStore) {
        self.store = store
        super.init()
        store.onEarbudsAppear = { [weak self] in self?.appear($0) }
        store.onEarbudsLose = { [weak self] in self?.lose() }
        IOBluetoothDevice.register(
            forConnectNotifications: self, selector: #selector(deviceConnected(_:device:)))
    }

    func request(open: Bool) {
        automaticAttempt?.cancel()
        awayTimer?.cancel()
        hasTried = true
        Task { await attempt(open: open) }
    }

    func refresh() {
        let device = address.flatMap { IOBluetoothDevice(addressString: $0) }
        isConnected = device?.isConnected() == true
        if isConnected && failure == t.audioUnreachable {
            failure = nil
        }
    }

    private func appear(_ found: String) {
        awayTimer?.cancel()
        if found != address {
            hasTried = false
        }
        address = found
        refresh()
        guard !hasTried else { return }
        automaticAttempt?.cancel()
        automaticAttempt = Task {
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled else { return }
            hasTried = true
            await attempt(open: true)
            if Task.isCancelled {
                hasTried = false
            }
        }
    }

    private func lose() {
        automaticAttempt?.cancel()
        failure = nil
        awayTimer?.cancel()
        awayTimer = Task {
            try? await Task.sleep(for: .seconds(10))
            if !Task.isCancelled {
                hasTried = false
            }
        }
    }

    private func attempt(open: Bool) async {
        failure = nil
        if await !setConnection(open: open) && !Task.isCancelled {
            failure = open ? t.audioUnreachable : t.disconnectFailed
        }
    }

    private func setConnection(open: Bool) async -> Bool {
        guard let address else { return false }
        target = open
        defer { target = nil }
        refresh()
        if isConnected == open {
            return true
        }
        if open {
            IOBluetoothDevice(addressString: address)?.openConnection(
                self, withPageTimeout: Self.pageTimeout, authenticationRequired: false)
        } else {
            await Task.detached {
                _ = IOBluetoothDevice(addressString: address)?.closeConnection()
            }.value
        }
        let deadline = ContinuousClock.now + .seconds(6)
        while isConnected != open && ContinuousClock.now < deadline && !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(200))
            refresh()
        }
        return isConnected == open
    }

    private func watch(_ connected: String) {
        IOBluetoothDevice(addressString: connected)?.register(
            forDisconnectNotification: self, selector: #selector(deviceDisconnected(_:device:)))
        refresh()
    }

    @objc nonisolated private func deviceConnected(
        _ notification: IOBluetoothUserNotification, device: IOBluetoothDevice
    ) {
        guard let connected = device.addressString else { return }
        Task { await watch(connected) }
    }

    @objc nonisolated private func deviceDisconnected(
        _ notification: IOBluetoothUserNotification, device: IOBluetoothDevice
    ) {
        notification.unregister()
        Task { await refresh() }
    }

    @objc nonisolated private func connectionComplete(_ device: IOBluetoothDevice, status: IOReturn)
    {
        Task { await refresh() }
    }
}
