import IOBluetooth
import Observation

@Observable
final class AudioConnection: NSObject {
    private static let pageTimeout: BluetoothHCIPageTimeout = 8000
    private static let countdownTail = Duration.milliseconds(150)

    private(set) var isConnected = false
    private(set) var target: Bool?
    private(set) var countdown: ClosedRange<Date>?
    private(set) var cooldown: ClosedRange<Date>?
    private(set) var failure: String?
    private(set) var address: String?
    private(set) var isSettling = false

    @ObservationIgnored private let store: EarbudsStore
    @ObservationIgnored private var isHeld = false
    @ObservationIgnored private var pendingAttempt: Task<Void, Never>?
    @ObservationIgnored private var awayTimer: Task<Void, Never>?
    @ObservationIgnored private var settleTimer: Task<Void, Never>?
    @ObservationIgnored private var cooldownTimer: Task<Void, Never>?

    init(store: EarbudsStore) {
        self.store = store
        super.init()
        store.onEarbudsConnect = { [weak self] in self?.begin() }
        store.onEarbudsAddress = { [weak self] in self?.learn($0) }
        store.onEarbudsLose = { [weak self] in self?.lose() }
        IOBluetoothDevice.register(
            forConnectNotifications: self, selector: #selector(deviceConnected(_:device:)))
    }

    func request(open: Bool) {
        cancelPendingAttempt()
        awayTimer?.cancel()
        isHeld = !open
        pendingAttempt = Task { await attempt(open: open) }
    }

    func refresh() {
        let device = address.flatMap { IOBluetoothDevice(addressString: $0) }
        let wasConnected = isConnected
        isConnected = device?.isConnected() == true
        if !wasConnected && isConnected {
            coolDown()
        }
        if wasConnected && !isConnected && target == nil {
            settle()
        }
        if isConnected && failure == t.audioUnreachable {
            failure = nil
        }
    }

    private func settle() {
        isSettling = true
        settleTimer?.cancel()
        settleTimer = Task {
            try? await Task.sleep(for: .seconds(3))
            if !Task.isCancelled {
                isSettling = false
            }
        }
    }

    private func coolDown() {
        cooldownTimer?.cancel()
        cooldown = interval(lasting: 1)
        let connection = pendingAttempt
        cooldownTimer = Task {
            await connection?.value
            if Task.isCancelled { return }
            let wait = interval(lasting: 1)
            cooldown = wait
            await finish(wait)
            if !Task.isCancelled {
                cooldown = nil
            }
        }
    }

    private func interval(lasting seconds: TimeInterval) -> ClosedRange<Date> {
        let now = Date.now
        return now...now.addingTimeInterval(seconds)
    }

    private func finish(_ wait: ClosedRange<Date>) async {
        let remaining = Duration.seconds(wait.upperBound.timeIntervalSinceNow)
        try? await Task.sleep(for: remaining + Self.countdownTail)
    }

    private func begin() {
        awayTimer?.cancel()
        refresh()
        guard !isHeld, !isConnected, target == nil else { return }
        cancelPendingAttempt()
        let wait = interval(lasting: 3)
        countdown = wait
        pendingAttempt = Task {
            await finish(wait)
            if Task.isCancelled { return }
            while !store.isReady || address == nil {
                try? await Task.sleep(for: .milliseconds(200))
                if Task.isCancelled { return }
            }
            countdown = nil
            await attempt(open: true)
        }
    }

    private func learn(_ found: String) {
        address = found
        refresh()
    }

    private func lose() {
        cancelPendingAttempt()
        failure = nil
        awayTimer?.cancel()
        awayTimer = Task {
            try? await Task.sleep(for: .seconds(10))
            if !Task.isCancelled {
                isHeld = false
            }
        }
    }

    private func cancelPendingAttempt() {
        pendingAttempt?.cancel()
        countdown = nil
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
