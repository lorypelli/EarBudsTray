#if !canImport(CoreBluetooth)
    import CSimpleBLE
    import Foundation

    nonisolated final class BluetoothDevice: Sendable {
        nonisolated(unsafe) let handle: UnsafeMutableRawPointer
        let id: String
        let name: String?

        init(_ handle: UnsafeMutableRawPointer) {
            self.handle = handle
            id = copiedString { simpleble_peripheral_address(handle, $0) } ?? ""
            name = copiedString { simpleble_peripheral_identifier(handle, $0) }
        }

        var isConnected: Bool {
            checked { simpleble_peripheral_is_connected(handle, $0) } == true
        }

        deinit {
            simpleble_peripheral_set_callback_on_disconnected(handle, nil, nil)
            simpleble_peripheral_release_handle(handle)
        }
    }

    final class BluetoothTransport {
        var onEvent: ((BluetoothEvent) -> Void)?

        private nonisolated static let service = "0000ae00-0000-1000-8000-00805f9b34fb"
        private nonisolated static let input = "0000ae01-0000-1000-8000-00805f9b34fb"
        private nonisolated static let output = "0000ae02-0000-1000-8000-00805f9b34fb"

        private let queue = DispatchQueue(label: "bluetooth")
        private lazy var adapter = makeAdapter()
        private var device: BluetoothDevice?
        private var attempt = 0

        var isPoweredOn: Bool {
            guard let adapter else { return false }
            return checked { simpleble_adapter_is_powered(adapter, $0) } == true
        }

        func knownDevice(_ id: String?) -> BluetoothDevice? {
            guard let adapter else { return nil }
            var list: UnsafeMutableRawPointer?
            let count = checked { simpleble_adapter_get_connected_peripherals(adapter, &list, $0) }
            guard let count, let list else { return nil }
            defer { simpleble_peripheral_list_release(list) }
            return (0..<count).lazy
                .compactMap { index in checked { simpleble_peripheral_list_get(list, index, $0) } }
                .compactMap { $0 }
                .map(BluetoothDevice.init)
                .first { device in
                    if let id { device.id == id } else { self.hasService(device) }
                }
        }

        func scan() {
            guard let adapter else { return }
            if checked({ simpleble_adapter_scan_is_active(adapter, $0) }) == false {
                checked { simpleble_adapter_scan_start(adapter, $0) }
            }
        }

        func connect(_ device: BluetoothDevice) {
            self.device = device
            attempt += 1
            let current = attempt
            let adapter = adapter.map(Handle.init)
            queue.async { @Sendable [self] in
                if let adapter {
                    checked { simpleble_adapter_scan_stop(adapter.pointer, $0) }
                }
                subscribe(device, current)
            }
        }

        func disconnect(_ device: BluetoothDevice) {
            self.device = nil
            attempt += 1
            queue.async { @Sendable in
                simpleble_peripheral_set_callback_on_disconnected(device.handle, nil, nil)
                checked { simpleble_peripheral_disconnect(device.handle, $0) }
            }
        }

        func write(_ bytes: [UInt8]) {
            guard let device else { return }
            queue.async { @Sendable in
                checked {
                    simpleble_peripheral_write_command(
                        device.handle, uuid(Self.service), uuid(Self.input), bytes, bytes.count, $0
                    )
                }
            }
        }

        private nonisolated func subscribe(_ device: BluetoothDevice, _ current: Int) {
            let context = Unmanaged.passUnretained(self).toOpaque()
            guard
                checked({ simpleble_peripheral_connect(device.handle, $0) }) != nil
            else {
                emit(.connectionFailed, current)
                return
            }
            simpleble_peripheral_set_callback_on_disconnected(
                device.handle,
                { handle, context in
                    guard let handle, let context else { return }
                    let transport = Unmanaged<BluetoothTransport>.fromOpaque(context)
                        .takeUnretainedValue()
                    transport.lost(copiedString { simpleble_peripheral_address(handle, $0) })
                }, context
            )
            emit(.connected(device), current)
            let isSubscribed =
                checked {
                    simpleble_peripheral_notify(
                        device.handle, uuid(Self.service), uuid(Self.output),
                        { _, _, _, data, count, context in
                            guard let data, let context else { return }
                            let transport = Unmanaged<BluetoothTransport>.fromOpaque(context)
                                .takeUnretainedValue()
                            transport.emit(
                                .received([UInt8](UnsafeBufferPointer(start: data, count: count)))
                            )
                        }, context, $0
                    )
                } != nil
            emit(isSubscribed ? .subscribed : .failed(device), current)
        }

        private nonisolated func lost(_ id: String?) {
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    if let device = self.device, device.id == id {
                        self.onEvent?(.disconnected(device))
                    }
                }
            }
        }

        private nonisolated func emit(_ event: BluetoothEvent, _ current: Int? = nil) {
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    if current == nil || current == self.attempt {
                        self.onEvent?(event)
                    }
                }
            }
        }

        private nonisolated func makeAdapter() -> UnsafeMutableRawPointer? {
            simpleble_logging_set_level(SIMPLEBLE_LOG_LEVEL_NONE)
            var list: UnsafeMutableRawPointer?
            checked { simpleble_adapter_get_adapters(&list, $0) }
            defer { simpleble_adapter_list_release(list) }
            guard
                let list,
                let adapter = checked({ simpleble_adapter_list_get(list, 0, $0) }) ?? nil
            else {
                emit(.poweredOff)
                return nil
            }
            let context = Unmanaged.passUnretained(self).toOpaque()
            simpleble_adapter_set_callback_on_power_on(
                adapter,
                { _, context in
                    guard let context else { return }
                    Unmanaged<BluetoothTransport>.fromOpaque(context).takeUnretainedValue()
                        .emit(.poweredOn)
                }, context
            )
            simpleble_adapter_set_callback_on_power_off(
                adapter,
                { _, context in
                    guard let context else { return }
                    Unmanaged<BluetoothTransport>.fromOpaque(context).takeUnretainedValue()
                        .emit(.poweredOff)
                }, context
            )
            let found:
                @convention(c) (
                    UnsafeMutableRawPointer?, UnsafeMutableRawPointer?, UnsafeMutableRawPointer?
                ) -> Void = { _, handle, context in
                    guard let handle, let context else { return }
                    Unmanaged<BluetoothTransport>.fromOpaque(context).takeUnretainedValue()
                        .discovered(BluetoothDevice(handle))
                }
            simpleble_adapter_set_callback_on_scan_found(adapter, found, context)
            simpleble_adapter_set_callback_on_scan_updated(adapter, found, context)
            let isPowered = checked { simpleble_adapter_is_powered(adapter, $0) } == true
            emit(isPowered ? .poweredOn : .poweredOff)
            return adapter
        }

        private nonisolated func discovered(_ device: BluetoothDevice) {
            var list: UnsafeMutableRawPointer?
            let count = checked {
                simpleble_peripheral_manufacturer_data(device.handle, &list, $0)
            }
            guard let count, let list else { return }
            defer { simpleble_manufacturer_data_list_release(list) }
            for index in 0..<count {
                var entry = simpleble_manufacturer_data_t()
                guard
                    checked({ simpleble_manufacturer_data_list_get(list, index, &entry, $0) })
                        != nil
                else { continue }
                let id = [UInt8(entry.manufacturer_id & 0xFF), UInt8(entry.manufacturer_id >> 8)]
                let data = [UInt8](UnsafeBufferPointer(start: entry.data, count: entry.data_length))
                simpleble_manufacturer_data_release(&entry)
                emit(.found(device, id + data))
            }
        }

        private nonisolated func hasService(_ device: BluetoothDevice) -> Bool {
            var list: UnsafeMutableRawPointer?
            let count = checked { simpleble_peripheral_services(device.handle, &list, $0) }
            guard let count, let list else { return false }
            defer { simpleble_service_list_release(list) }
            return (0..<count).contains { index in
                var service = simpleble_service_t()
                guard
                    checked({ simpleble_service_list_get(list, index, &service, $0) }) != nil
                else { return false }
                defer { simpleble_service_release(&service) }
                let found = withUnsafeBytes(of: service.uuid.value) {
                    String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self)
                }
                return found.lowercased() == Self.service
            }
        }
    }

    private nonisolated struct Handle: @unchecked Sendable {
        let pointer: UnsafeMutableRawPointer
    }

    @discardableResult
    nonisolated func checked<Value>(
        _ call: (UnsafeMutablePointer<OpaquePointer?>) -> Value
    ) -> Value? {
        var error: OpaquePointer?
        defer { simpleble_error_release(&error) }
        let value = call(&error)
        return error == nil ? value : nil
    }

    private nonisolated func copiedString(
        _ call: (UnsafeMutablePointer<OpaquePointer?>) -> UnsafeMutablePointer<CChar>?
    ) -> String? {
        guard let pointer = checked(call) ?? nil else { return nil }
        defer { simpleble_free(pointer) }
        return String(cString: pointer)
    }

    private nonisolated func uuid(_ text: String) -> simpleble_uuid_t {
        var uuid = simpleble_uuid_t()
        withUnsafeMutableBytes(of: &uuid.value) { $0.copyBytes(from: text.utf8) }
        return uuid
    }
#endif
