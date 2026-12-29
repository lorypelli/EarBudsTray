import Foundation

nonisolated struct Apple: Sendable {
    private let path: String
    private let table: String
    private let key: String

    private init(_ path: String, _ table: String, _ key: String) {
        self.path = path
        self.table = table
        self.key = key
    }

    func callAsFunction(_ fallback: String) -> String {
        Bundle(path: path)?.localizedString(forKey: key, value: fallback, table: table) ?? fallback
    }

    static let cancel = Apple(
        "/System/Library/Frameworks/AppKit.framework", "Common", "Cancel")
    static let restoreDefaults = Apple(
        "/System/Library/Frameworks/AppKit.framework", "Common", "Reset to Defaults")
    static let quit = Apple(
        "/System/Library/Frameworks/AppKit.framework", "Document", "Quit")
    static let restart = Apple(
        "/System/Library/Frameworks/AppKit.framework", "Menus", "Restart")
    static let powerOff = Apple(
        "/System/Library/Frameworks/AppKit.framework", "Menus", "Shut Down")
    static let restore = Apple(
        "/System/Library/Frameworks/AppKit.framework", "Revisions", "Restore")
    static let custom = Apple(
        "/System/Library/Frameworks/AppKit.framework", "Accessibility", "Custom")
    static let none = Apple(
        "/System/Library/Frameworks/AppKit.framework", "TextTouchBar", "None")
    static let connect = Apple(
        "/System/Library/Frameworks/IOBluetoothUI.framework", "Localizable", "MENU_CONNECT")
    static let disconnect = Apple(
        "/System/Library/Frameworks/IOBluetoothUI.framework", "Localizable", "MENU_DISCONNECT")
    static let connected = Apple(
        "/System/Library/Frameworks/IOBluetoothUI.framework", "Localizable", "STATUS_CONNECTED")
    static let connecting = Apple(
        "/System/Library/Frameworks/IOBluetoothUI.framework", "Localizable", "STATUS_CONNECTING")
    static let connectionFailed = Apple(
        "/System/Library/Frameworks/IOBluetoothUI.framework", "Localizable", "PAIRING_FAIL_GENERAL")
    static let audio = Apple(
        "/System/Library/Frameworks/IOBluetoothUI.framework", "Localizable", "Audio")
    static let device = Apple(
        "/System/Library/Frameworks/IOBluetoothUI.framework", "Localizable", "Device")
    static let earbuds = Apple(
        "/System/Library/Frameworks/IOBluetoothUI.framework", "Localizable", "Headphones")
    static let earbudsNotConnected = Apple(
        "/System/Library/Frameworks/IOBluetoothUI.framework", "Localizable", "NOT_CONNECTED")
    static let rename = Apple(
        "/System/Library/Frameworks/SwiftUI.framework", "Localizable", "Rename")
    static let play = Apple(
        "/System/Library/Frameworks/SwiftUI.framework", "Localizable", "Play")
    static let find = Apple(
        "/System/Library/Frameworks/SwiftUI.framework", "MainMenu", "Find")
    static let stop = Apple(
        "/System/Library/Frameworks/AVKit.framework", "Localizable",
        "TOUCHBAR_STOP_RECORDING_BUTTON_TITLE")
    static let left = Apple(
        "/System/Library/Frameworks/AudioToolbox.framework", "AudioChannelLabels", "Left")
    static let right = Apple(
        "/System/Library/Frameworks/AudioToolbox.framework", "AudioChannelLabels", "Right")
    static let rock = Apple(
        "/System/Library/Frameworks/MediaPlayer.framework", "MediaPlayer", "EQ_ROCK")
    static let pop = Apple(
        "/System/Library/Frameworks/MediaPlayer.framework", "MediaPlayer", "EQ_POP")
    static let classical = Apple(
        "/System/Library/Frameworks/MediaPlayer.framework", "MediaPlayer", "EQ_CLASSICAL")
    static let jazz = Apple(
        "/System/Library/Frameworks/MediaPlayer.framework", "MediaPlayer", "EQ_JAZZ")
    static let standard = Apple(
        "/System/Library/Frameworks/ReplayKit.framework", "Localizable",
        "CONTROL_CENTER_STANDARD_AUDIO")
    static let touch = Apple(
        "/System/Library/Frameworks/ReplayKit.framework", "Localizable_XROS",
        "CONTROL_CENTER_GESTURES")
    static let authenticationRejected = Apple(
        "/System/Library/Frameworks/BusinessChat.framework", "Localizable",
        "ERROR_AUTHENTICATION_FAILED")
    static let tools = Apple(
        "/System/Library/Frameworks/PassKit.framework", "Localizable",
        "USER_GENERATED_PASS_ICONS_TOOLS")
    static let previous = Apple(
        "/System/Library/PrivateFrameworks/HeadphoneAssets.framework",
        "HeadphoneSettings-MacOS-Localizable", "PREVIOUS_TRACK")
    static let next = Apple(
        "/System/Library/PrivateFrameworks/HeadphoneAssets.framework",
        "HeadphoneSettings-MacOS-Localizable", "NEXT_TRACK")
    static let playPause = Apple(
        "/System/Library/PrivateFrameworks/HeadphoneAssets.framework",
        "HeadphoneSettings-MacOS-Localizable", "PLAY_PAUSE")
    static let doubleTap = Apple(
        "/System/Library/PrivateFrameworks/HeadphoneAssets.framework",
        "HeadphoneSettings-MacOS-Localizable", "DOUBLE_TAP")
    static let equalizer = Apple(
        "/System/Library/PrivateFrameworks/HeadphoneAssets.framework", "Equalizer-Localizable",
        "EQUALIZER")
    static let longPress = Apple(
        "/System/Library/PrivateFrameworks/HeadphoneSettingsUI.framework", "Localizable",
        "Press and Hold")
    static let leftEarbud = Apple(
        "/System/Library/PrivateFrameworks/HeadphoneSettingsUI.framework", "Localizable",
        "Left Earbud")
    static let rightEarbud = Apple(
        "/System/Library/PrivateFrameworks/HeadphoneSettingsUI.framework", "Localizable",
        "Right Earbud")
    static let battery = Apple(
        "/System/Library/PrivateFrameworks/HeadphoneSettingsUI.framework", "Localizable", "Battery")
    static let name = Apple(
        "/System/Library/PrivateFrameworks/HeadphoneSettingsUI.framework", "Localizable", "Name")
    static let changeEarbuds = Apple(
        "/System/Library/PrivateFrameworks/HeadphoneSettingsUI.framework", "Localizable",
        "Forget This Device")
    static let volumeUp = Apple(
        "/System/Library/ExtensionKit/Extensions/HeadphoneSettingsExtension.appex", "Localizable",
        "Volume Up")
    static let volumeDown = Apple(
        "/System/Library/ExtensionKit/Extensions/HeadphoneSettingsExtension.appex", "Localizable",
        "Volume Down")
    static let assistant = Apple(
        "/System/Library/ExtensionKit/Extensions/HeadphoneSettingsExtension.appex", "Localizable",
        "Siri")
    static let singleTap = Apple(
        "/System/Library/PrivateFrameworks/AccessibilitySettingsUI.framework",
        "AccessibilitySettingsUI", "SINGLE_TAP_ACTION")
    static let tripleTap = Apple(
        "/System/Library/PrivateFrameworks/ScreenReader.framework", "SCRSidecarCommander",
        "SCRSidecarCommander_SCRGestureTripleTap-1")
    static let gesture = Apple(
        "/System/Library/PrivateFrameworks/GameControllerSettingsUI.framework", "Localizable",
        "GESTURE")
    static let notResponding = Apple(
        "/System/Library/PrivateFrameworks/AppIntentSchemas.framework", "Localizable",
        "findMy_PlaySoundStatusCode_1.0.0_enum_case_notResponding_display_representation")
    static let bluetoothOff = Apple(
        "/System/Library/PrivateFrameworks/HearingUtilities.framework", "HearingAidSupport",
        "BluetoothDisabledTitle")
    static let bass = Apple(
        "/System/Library/PrivateFrameworks/HearingUtilities.framework", "HearingAidSupport",
        "HearingAidBass")
    static let treble = Apple(
        "/System/Library/PrivateFrameworks/HearingUtilities.framework", "HearingAidSupport",
        "HearingAidTreble")
    static let unableToPlay = Apple(
        "/System/Library/PrivateFrameworks/MediaPlaybackCore.framework", "MediaPlaybackCore",
        "QOS_DEFAULT_ALERT_TITLE")
    static let notDetected = Apple(
        "/System/Library/PrivateFrameworks/HomeDataModel.framework", "HFLocalizable",
        "HFStatusDescriptionMotionAlarm_Normal")
    static let inCall = Apple(
        "/System/Library/PrivateFrameworks/MobileBluetooth.framework", "Localizable", "ACTIVE_CALL")
    static let charging = Apple(
        "/System/Library/PrivateFrameworks/BatteryCenterUI.framework", "Localizable",
        "BATTERY_WIDGET_CHARGING_STRING")
    static let gameMode = Apple(
        "/System/Library/PrivateFrameworks/GameStoreKit.framework", "Localizable", "GAME_MODE_TITLE"
    )
    static let restarting = Apple(
        "/System/Library/PrivateFrameworks/OSUpdate.framework", "Localizable", "RESTARTING")
    static let allowInSettings = Apple(
        "/System/Library/PrivateFrameworks/VideosUI.framework", "Localizable",
        "TV.Button.LiveUpdates.AllowInSettings")
    static let status = Apple(
        "/System/Library/PrivateFrameworks/iCloudQuotaUI.framework", "Localizable", "SYNC_STATUS")
    static let remaining = Apple(
        "/System/Library/PrivateFrameworks/GameControllerFoundation.framework", "Localizable",
        "NOTIFY_CONTROLLER_LOW_BATTERY_MESSAGE")
    static let launchAtLogin = Apple(
        "/System/Library/ExtensionKit/Extensions/LoginItemsIntentsExtension.appex", "Localizable",
        "Open at Login")
    static let power = Apple(
        "/System/Library/ExtensionKit/Extensions/PowerPreferences.appex", "BatteryUI",
        "POWER_ADAPTER_ES")
    static let lowBattery = Apple(
        "/System/Library/CoreServices/BluetoothUIService.app", "Localizable", "LOW_BATTERY")
    static let change = Apple(
        "/System/Library/CoreServices/BluetoothUIServer.app", "Localizable",
        "kBTUIServerUSBPairedWhileLoggedOffActionButtonTitle")
    static let newName = Apple(
        "/System/Applications/Stocks.app/Contents/PlugIns/StocksWidget.appex", "Localizable",
        "New Name")
    static let preset = Apple(
        "/System/Library/PrivateFrameworks/HearingUtilities.framework", "HearingAidSupport",
        "DefaultProgramName")
    static let section = Apple(
        "/System/Library/Frameworks/ClassKit.framework", "ClassKit", "CONTEXT_TYPE_SECTION")
    static let home = Apple(
        "/System/Library/PrivateFrameworks/GameStoreKit.framework", "Localizable", "TAB_HOME")
    static let leftInitial = Apple(
        "/System/Library/PrivateFrameworks/AvatarKit.framework", "memoji_editor",
        "CATEGORY_PAIR_SHORT_LEFT")
    static let rightInitial = Apple(
        "/System/Library/PrivateFrameworks/AvatarKit.framework", "memoji_editor",
        "CATEGORY_PAIR_SHORT_RIGHT")
    static let bluetoothNotAllowed = Apple(
        "/System/Library/Frameworks/AppIntents.framework", "PrebuiltAppIntentErrorMessages",
        "BLUETOOTH_PERMISSION_ERROR")
}
