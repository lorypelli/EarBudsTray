#if canImport(CoreBluetooth)
    import CoreBluetooth

    struct BluetoothDevice {
        let peripheral: CBPeripheral

        var id: String { peripheral.identifier.uuidString }

        var name: String? { peripheral.name }

        var isConnected: Bool { peripheral.state == .connected }
    }

    final class BluetoothTransport: NSObject, CBCentralManagerDelegate, CBPeripheralDelegate {
        var onEvent: ((BluetoothEvent) -> Void)?

        private static let service = CBUUID(string: "AE00")
        private static let input = CBUUID(string: "AE01")
        private static let output = CBUUID(string: "AE02")

        private lazy var central = CBCentralManager(delegate: self, queue: .main)
        private var peripheral: CBPeripheral?
        private var writer: CBCharacteristic?

        var isPoweredOn: Bool { central.state == .poweredOn }

        func knownDevice(_ id: String?) -> BluetoothDevice? {
            let known =
                if let id = id.flatMap(UUID.init) {
                    central.retrievePeripherals(withIdentifiers: [id])
                } else {
                    central.retrieveConnectedPeripherals(withServices: [Self.service])
                }
            return known.first.map(BluetoothDevice.init)
        }

        func scan() {
            guard !central.isScanning else { return }
            central.scanForPeripherals(
                withServices: nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: true]
            )
        }

        func connect(_ device: BluetoothDevice) {
            central.stopScan()
            peripheral = device.peripheral
            device.peripheral.delegate = self
            central.connect(device.peripheral)
        }

        func disconnect(_ device: BluetoothDevice) {
            peripheral = nil
            writer = nil
            if isPoweredOn {
                central.cancelPeripheralConnection(device.peripheral)
            }
        }

        func write(_ bytes: [UInt8]) {
            guard let writer else { return }
            peripheral?.writeValue(Data(bytes), for: writer, type: .withoutResponse)
        }

        func centralManagerDidUpdateState(_ central: CBCentralManager) {
            switch central.state {
            case .poweredOn: onEvent?(.poweredOn)
            case .poweredOff: onEvent?(.poweredOff)
            case .unauthorized: onEvent?(.unauthorized)
            default: onEvent?(.unavailable)
            }
        }

        func centralManager(
            _: CBCentralManager, didDiscover found: CBPeripheral,
            advertisementData: [String: Any], rssi: NSNumber
        ) {
            let data = advertisementData[CBAdvertisementDataManufacturerDataKey] as? Data ?? Data()
            onEvent?(.found(BluetoothDevice(peripheral: found), [UInt8](data)))
        }

        func centralManager(_: CBCentralManager, didConnect connected: CBPeripheral) {
            onEvent?(.connected(BluetoothDevice(peripheral: connected)))
            connected.discoverServices([Self.service])
        }

        func centralManager(
            _: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?
        ) {
            onEvent?(.connectionFailed)
        }

        func centralManager(
            _: CBCentralManager, didDisconnectPeripheral lost: CBPeripheral, error: Error?
        ) {
            onEvent?(.disconnected(BluetoothDevice(peripheral: lost)))
        }

        func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
            guard error == nil, let services = peripheral.services, !services.isEmpty else {
                fail(peripheral)
                return
            }
            for service in services {
                peripheral.discoverCharacteristics([Self.input, Self.output], for: service)
            }
        }

        func peripheral(
            _ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService,
            error: Error?
        ) {
            writer = service.characteristics?.first { $0.uuid == Self.input }
            let notifier = service.characteristics?.first { $0.uuid == Self.output }
            guard error == nil, writer != nil, let notifier else {
                fail(peripheral)
                return
            }
            peripheral.setNotifyValue(true, for: notifier)
        }

        func peripheral(
            _ peripheral: CBPeripheral,
            didUpdateNotificationStateFor characteristic: CBCharacteristic, error: Error?
        ) {
            guard error == nil else {
                fail(peripheral)
                return
            }
            onEvent?(.subscribed)
        }

        func peripheral(
            _: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic,
            error: Error?
        ) {
            onEvent?(.received([UInt8](characteristic.value ?? Data())))
        }

        private func fail(_ failed: CBPeripheral) {
            onEvent?(.failed(BluetoothDevice(peripheral: failed)))
        }
    }
#endif
