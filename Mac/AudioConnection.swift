import IOBluetooth
import Observation

@Observable
final class AudioConnection: NSObject {
    enum Phase: Equatable {
        case idle
        case waiting(ClosedRange<Date>)
        case switching(Bool)
        case settling(ClosedRange<Date>)
    }

    private static let pageTimeout: BluetoothHCIPageTimeout = 8000
    private static let deviceIDService: BluetoothSDPUUID16 = 0x1200
    private static let versionAttribute: BluetoothSDPServiceAttributeID = 0x0203
    private static let countdownTail = Duration.milliseconds(150)
    private static let countdownLength: TimeInterval = 3
    private static let cooldownLength: TimeInterval = 2

    private(set) var isConnected = false
    private(set) var isArriving = false
    private(set) var phase = Phase.idle
    private(set) var address: String?

    @ObservationIgnored private let store: EarbudsStore
    @ObservationIgnored private var isHeld = false
    @ObservationIgnored private var work: Task<Void, Never>?
    @ObservationIgnored private var awayTimer: Task<Void, Never>?

    init(store: EarbudsStore) {
        self.store = store
        super.init()
        store.onEarbudsConnect = { [weak self] in self?.begin() }
        store.onEarbudsAddress = { [weak self] in self?.learn($0) }
        store.onEarbudsLose = { [weak self] in self?.lose() }
        store.onEarbudsReboot = { [weak self] in self?.reset() }
        store.onEarbudsForget = { [weak self] in self?.forget() }
        IOBluetoothDevice.register(
            forConnectNotifications: self, selector: #selector(deviceConnected(_:device:)))
    }

    func request(open: Bool) {
        awayTimer?.cancel()
        isHeld = !open
        change(open: open)
    }

    func refresh() {
        let device = address.flatMap { IOBluetoothDevice(addressString: $0) }
        let wasConnected = isConnected
        isConnected = device?.isConnected() == true
        store.deviceVersion = device.flatMap(version)
        store.resolve(isConnected ? .connection : .disconnection)
        if wasConnected != isConnected {
            isArriving = isConnected && !store.isReachable
            if !isConnected {
                store.stopTone()
            }
            react()
        }
    }

    private func version(_ device: IOBluetoothDevice) -> String? {
        let service = IOBluetoothSDPUUID(uuid16: Self.deviceIDService)
        let record = device.getServiceRecord(for: service)
        let element = record?.getAttributeDataElement(Self.versionAttribute)
        guard let value = element?.getNumberValue()?.intValue else { return nil }
        return String(format: "%x.%x.%x", value >> 8, value >> 4 & 0x0F, value & 0x0F)
    }

    private func react() {
        if case .switching = phase { return }
        if !store.isReachable || !isConnected && store.rebooting != nil {
            cancel()
            return
        }
        switch phase {
        case .waiting(let wait): settle(wait)
        case .idle: settle(interval(lasting: Self.cooldownLength))
        case .switching, .settling: break
        }
    }

    private func begin() {
        awayTimer?.cancel()
        refresh()
        if case .switching = phase { return }
        if isConnected {
            if phase == .idle {
                settle(interval(lasting: Self.cooldownLength))
            }
            return
        }
        guard !isHeld else { return }
        cancel()
        let wait = interval(lasting: Self.countdownLength)
        phase = .waiting(wait)
        work = Task {
            await finish(wait)
            if Task.isCancelled { return }
            phase = .idle
            while address == nil {
                try? await Task.sleep(for: .milliseconds(200))
                if Task.isCancelled { return }
            }
            change(open: true)
        }
    }

    private func change(open: Bool) {
        cancel()
        if !open {
            store.stopTone()
        }
        phase = .switching(open)
        work = Task {
            let isDone = await setConnection(open: open)
            if Task.isCancelled { return }
            if isDone {
                settle(interval(lasting: Self.cooldownLength))
            } else {
                phase = .idle
                store.report(
                    open ? t.audioUnreachable : t.disconnectFailed,
                    as: open ? .connection : .disconnection)
            }
        }
    }

    private func settle(_ wait: ClosedRange<Date>) {
        cancel()
        phase = .settling(wait)
        work = Task {
            await finish(wait)
            if !Task.isCancelled {
                phase = .idle
            }
        }
    }

    private func cancel() {
        work?.cancel()
        phase = .idle
    }

    private func reset() {
        cancel()
        isArriving = false
    }

    private func interval(lasting seconds: TimeInterval) -> ClosedRange<Date> {
        let now = Date.now
        return now...now.addingTimeInterval(seconds)
    }

    private func finish(_ wait: ClosedRange<Date>) async {
        let remaining = Duration.seconds(wait.upperBound.timeIntervalSinceNow)
        try? await Task.sleep(for: remaining + Self.countdownTail, tolerance: .zero)
    }

    private func learn(_ found: String) {
        address = found
        refresh()
    }

    private func lose() {
        reset()
        awayTimer?.cancel()
        awayTimer = Task {
            try? await Task.sleep(for: .seconds(10))
            if !Task.isCancelled {
                isHeld = false
            }
        }
    }

    private func forget() {
        reset()
        awayTimer?.cancel()
        isHeld = false
        address = nil
        isConnected = false
    }

    private func setConnection(open: Bool) async -> Bool {
        guard let address else { return false }
        refresh()
        if isConnected == open {
            return true
        }
        if open {
            IOBluetoothDevice(addressString: address)?.openConnection(
                self, withPageTimeout: Self.pageTimeout, authenticationRequired: false)
        } else {
            await Task.detached { () -> Void in
                IOBluetoothDevice(addressString: address)?.closeConnection()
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
        _: IOBluetoothUserNotification, device: IOBluetoothDevice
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

    @objc nonisolated private func connectionComplete(_: IOBluetoothDevice, status: IOReturn) {
        Task { await refresh() }
    }
}
