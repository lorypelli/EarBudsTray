import SwiftUI

public struct EarBudsTrayRootView: View {
    @State private var store = EarbudsStore()

    public init() {}

    public var body: some View {
        MobileView()
            .environment(store)
    }
}

#if os(Android)
    import CSimpleBLE

    @_cdecl("Java_ear_buds_tray_MainActivity_prepareBluetooth")
    package nonisolated func prepareBluetooth(
        _ environment: UnsafeMutablePointer<JNIEnv?>, _: UnsafeMutableRawPointer
    ) {
        var machine: UnsafeMutablePointer<JavaVM?>?
        guard environment.pointee?.pointee.GetJavaVM(environment, &machine) == JNI_OK else {
            return
        }
        checked { simpleble_advanced_android_set_jvm(machine, $0) }
        var adapters: UnsafeMutableRawPointer?
        checked { simpleble_adapter_get_adapters(&adapters, $0) }
        simpleble_adapter_list_release(adapters)
    }
#endif
