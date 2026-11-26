//
//  DeviceManager.swift
//  LoopKit
//
//  Copyright © 2018 LoopKit Authors. All rights reserved.
//

import Foundation
import UserNotifications

public protocol DeviceManagerDelegate: AlertIssuer, PersistedAlertStore {
    // This will be called from an unspecified queue
    func deviceManager(_ manager: DeviceManager, logEventForDeviceIdentifier deviceIdentifier: String?, type: DeviceLogEntryType, message: String, completion: ((Error?) -> Void)?)

    /// Records an event with the app's analytics services. This will be called from an unspecified queue
    func deviceManager(_ manager: DeviceManager, recordAnalyticsEvent name: String, properties: [AnyHashable: Any]?)
}

public extension DeviceManagerDelegate {
    func deviceManager(_ manager: DeviceManager, recordAnalyticsEvent name: String, properties: [AnyHashable: Any]?) {}
}

public protocol DeviceManager: CustomDebugStringConvertible, AlertResponder, AlertSoundVendor, Pluggable {
    typealias RawStateValue = [String: Any]
    
    /// A title describing this manager
    var localizedTitle: String { get }

    /// Initializes the manager with its previously-saved state
    ///
    /// Return nil if the saved state is invalid to prevent restoration
    ///
    /// - Parameter rawState: The last state
    init?(rawState: RawStateValue)

    /// The current, serializable state of the manager
    var rawState: RawStateValue { get }

    /// Is the device manager onboarded and ready for use?
    var isOnboarded: Bool { get }
}

// MARK: - Sharing a device with another controller
// From LoopKit `next-dev`: what G7SensorKit exports so a watch can read the sensor itself.

/// What another controller needs to use a device, plus a header the host can read.
public struct SharedDeviceConfiguration: RawRepresentable {
    public typealias RawValue = [String: Any]

    /// Which plugin builds from it: the exporting manager's `pluginIdentifier`.
    public let managerIdentifier: String
    /// When it was true.
    public let asOf: Date
    /// Pumps: the last known delivered total at `asOf`.
    public let deliveredUnits: Double?
    /// Opaque: only the kit reads it.
    public let state: [String: Any]

    public init(managerIdentifier: String, asOf: Date, deliveredUnits: Double? = nil, state: [String: Any]) {
        self.managerIdentifier = managerIdentifier
        self.asOf = asOf
        self.deliveredUnits = deliveredUnits
        self.state = state
    }

    public init?(rawValue: RawValue) {
        guard let managerIdentifier = rawValue["managerIdentifier"] as? String,
              let asOf = rawValue["asOf"] as? Date,
              let state = rawValue["state"] as? [String: Any] else {
            return nil
        }
        self.init(managerIdentifier: managerIdentifier, asOf: asOf,
                  deliveredUnits: rawValue["deliveredUnits"] as? Double, state: state)
    }

    public var rawValue: RawValue {
        var raw: RawValue = ["managerIdentifier": managerIdentifier, "asOf": asOf, "state": state]
        raw["deliveredUnits"] = deliveredUnits
        return raw
    }
}

/// A device manager that can export what another controller needs and be built from such an
/// export. Managers that cannot simply don't conform; callers find it by conditional cast.
public protocol DeviceConfigurationSharing: DeviceManager {
    /// Export for another controller. The kit leaves out what is local to this controller.
    func exportConfiguration() -> SharedDeviceConfiguration
    /// Build a manager from another controller's export ("passed the configuration"), with the
    /// `localState` an earlier manager of this plugin left here.
    init?(adopting configuration: SharedDeviceConfiguration, localState: [String: Any]?)
    /// What this controller learned about the device that is its own (for example its Bluetooth
    /// handle): never in the export, and it should outlive this manager. Default: nil.
    var localState: [String: Any]? { get }
    /// Whether the user wants this device shared with another controller (for example a watch reading
    /// a CGM itself). The host exports only while it is true. Default: true.
    var isConfigurationSharingEnabled: Bool { get }
}

public extension DeviceConfigurationSharing {
    var localState: [String: Any]? { nil }
    var isConfigurationSharingEnabled: Bool { true }
}

/// A device several controllers use at once (for example a CGM a phone and a watch both read). The
/// controller that set it up can change its configuration at any time, and the others follow.
public protocol ShareableDeviceControl: DeviceConfigurationSharing, DeviceManager {
    /// The export this manager was built from changed (for example a new sensor or pairing code). Take
    /// it on in place, keeping this manager and what it holds open (such as its Bluetooth central).
    /// The host calls it only on a manager built with `init(adopting:localState:)`, with an export
    /// whose `managerIdentifier` is this manager's `pluginIdentifier`.
    func adoptConfiguration(_ configuration: SharedDeviceConfiguration)
}
