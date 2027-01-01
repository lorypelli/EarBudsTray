import SwiftUI

public struct EarBudsTrayRootView: View {
    fileprivate static let store = EarbudsStore()

    public init() {}

    public var body: some View {
        MobileView()
            .environment(Self.store)
    }
}

#if os(Android)
    import CSimpleBLE

    @_cdecl("Java_ear_buds_tray_MainActivity_prepareActivity")
    package nonisolated func prepareActivity(
        _ environment: UnsafeMutablePointer<JNIEnv?>, _: UnsafeMutableRawPointer
    ) {
        reloadLanguage()
        var machine: UnsafeMutablePointer<JavaVM?>?
        guard environment.pointee?.pointee.GetJavaVM(environment, &machine) == JNI_OK else {
            return
        }
        checked { simpleble_advanced_android_set_jvm(machine, $0) }
        var adapters: UnsafeMutableRawPointer?
        checked { simpleble_adapter_get_adapters(&adapters, $0) }
        simpleble_adapter_list_release(adapters)
    }

    @_cdecl("Java_ear_buds_tray_MainActivity_refreshEarbuds")
    package nonisolated func refreshEarbuds(
        _: UnsafeMutablePointer<JNIEnv?>, _: UnsafeMutableRawPointer
    ) {
        MainActor.assumeIsolated {
            EarBudsTrayRootView.store.refresh()
        }
    }
#endif
