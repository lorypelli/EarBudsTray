#if SWIFT_PACKAGE
    final class BatteryAlerts {
        func check(_: String, _: Battery?) {}
    }
#else
    import UserNotifications

    final class BatteryAlerts: NSObject, UNUserNotificationCenterDelegate {
        private static let thresholds: [Double] = [5, 10, 20]
        private static let rearmLevel = 30.0

        private var notified: [String: Double] = [:]

        override init() {
            super.init()
            let center = UNUserNotificationCenter.current()
            center.delegate = self
            Task {
                try? await center.requestAuthorization(options: [.alert, .sound])
            }
        }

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
            content.title = t.lowBattery
            content.subtitle = part
            content.body = t.remaining(percentage(battery.level))
            content.sound = .default
            UNUserNotificationCenter.current().add(
                UNNotificationRequest(identifier: part, content: content, trigger: nil)
            )
        }

        func userNotificationCenter(
            _: UNUserNotificationCenter, willPresent notification: UNNotification
        ) async -> UNNotificationPresentationOptions {
            [.banner, .list, .sound]
        }
    }
#endif
