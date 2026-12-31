#if os(Android)
    import SwiftUI
#else
    import UserNotifications
#endif

final class BatteryAlerts: NSObject {
    private static let thresholds: [Double] = [5, 10, 20]
    private static let rearmLevel = 30.0

    private var notified: [String: Double] = [:]

    #if !os(Android)
        override init() {
            super.init()
            let center = UNUserNotificationCenter.current()
            center.delegate = self
            Task {
                try? await center.requestAuthorization(options: [.alert, .sound])
            }
        }
    #endif

    func check(_ part: String, _ battery: Battery?) {
        guard let battery, !battery.isStale else { return }
        if battery.isCharging || battery.level > Self.rearmLevel {
            notified[part] = nil
            UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: [
                part
            ])
            return
        }
        guard let threshold = Self.thresholds.first(where: { battery.level <= $0 }),
            threshold < notified[part] ?? .infinity
        else { return }
        notified[part] = threshold
        let content = UNMutableNotificationContent()
        #if os(Android)
            content.title = "\(t.lowBattery): \(part)"
        #else
            content.title = t.lowBattery
            content.subtitle = part
        #endif
        content.body = t.remaining(percentage(battery.level))
        content.sound = .default
        let request = UNNotificationRequest(identifier: part, content: content, trigger: nil)
        #if os(Android)
            Task {
                try? await UNUserNotificationCenter.current().add(request)
            }
        #else
            UNUserNotificationCenter.current().add(request)
        #endif
    }
}

#if !os(Android)
    extension BatteryAlerts: UNUserNotificationCenterDelegate {
        func userNotificationCenter(
            _: UNUserNotificationCenter, willPresent notification: UNNotification
        ) async -> UNNotificationPresentationOptions {
            [.banner, .list, .sound]
        }
    }
#endif
