//
//  CgmEvent.swift
//  LoopKit
//
//  Created by Pete Schwamb on 9/9/23.
//  Copyright © 2023 LoopKit Authors. All rights reserved.
//

import Foundation
import HealthKit

public enum CgmEventType: String {
    case sensorStart
    case sensorEnd
    case transmitterStart
    case transmitterEnd
    case calibration
    /// The device reports a state without reliable glucose, from warmup to a sensor failure; `error`
    /// holds the device's name for the state. Reported by the device when the state changes, not
    /// for communication loss.
    case sensorIssue
}

public struct CgmCalibration: Equatable {
    /// The value given to the device, usually a fingerstick.
    public var glucose: HKQuantity
    /// The device's own reading when it was calibrated, if known.
    public var sensorGlucose: HKQuantity?

    public init(glucose: HKQuantity, sensorGlucose: HKQuantity? = nil) {
        self.glucose = glucose
        self.sensorGlucose = sensorGlucose
    }
}

public struct CgmEventError: Equatable, Codable {
    /// The device's own code or name for the state, if it has one.
    public var code: String?
    public var message: String?
    /// Whether the error ends the sensor session.
    public var isFatal: Bool

    public init(code: String? = nil, message: String? = nil, isFatal: Bool = false) {
        self.code = code
        self.message = message
        self.isFatal = isFatal
    }
}

public struct PersistedCgmEvent {
    public var date: Date
    public var type: CgmEventType
    public var deviceIdentifier: String
    public var expectedLifetime: TimeInterval?
    public var warmupPeriod: TimeInterval?
    public var failureMessage: String?
    // From LoopKit `next-dev`; stored JSON-encoded in the CgmEvent `details` column.
    public var calibration: CgmCalibration?
    public var error: CgmEventError?
    /// Device-specific values that have no field of their own.
    public var metadata: [String: String]?

    public init(
        date: Date,
        type: CgmEventType,
        deviceIdentifier: String,
        expectedLifetime: TimeInterval? = nil,
        warmupPeriod: TimeInterval? = nil,
        failureMessage: String? = nil,
        calibration: CgmCalibration? = nil,
        error: CgmEventError? = nil,
        metadata: [String: String]? = nil
    ) {
        self.date = date
        self.type = type
        self.deviceIdentifier = deviceIdentifier
        self.expectedLifetime = expectedLifetime
        self.warmupPeriod = warmupPeriod
        self.failureMessage = failureMessage
        self.calibration = calibration
        self.error = error
        self.metadata = metadata
    }

}

/// The event fields with no column of their own, JSON-encoded into `CgmEvent.details`.
struct CgmEventDetails: Codable, Equatable {
    var calibration: Calibration?
    var error: CgmEventError?
    var metadata: [String: String]?

    struct Calibration: Codable, Equatable {
        var glucoseMgdl: Double
        var sensorGlucoseMgdl: Double?
    }

    init(event: PersistedCgmEvent) {
        calibration = event.calibration.map {
            Calibration(
                glucoseMgdl: $0.glucose.doubleValue(for: .milligramsPerDeciliter),
                sensorGlucoseMgdl: $0.sensorGlucose?.doubleValue(for: .milligramsPerDeciliter)
            )
        }
        error = event.error
        metadata = event.metadata
    }

    var isEmpty: Bool {
        calibration == nil && error == nil && metadata == nil
    }

    var cgmCalibration: CgmCalibration? {
        calibration.map {
            CgmCalibration(
                glucose: HKQuantity(unit: .milligramsPerDeciliter, doubleValue: $0.glucoseMgdl),
                sensorGlucose: $0.sensorGlucoseMgdl.map { HKQuantity(unit: .milligramsPerDeciliter, doubleValue: $0) }
            )
        }
    }
}

extension PersistedCgmEvent {
    init?(managedObject: CgmEvent) {
        guard let type = managedObject.type else {
            return nil
        }
        let details = managedObject.details.flatMap { try? JSONDecoder().decode(CgmEventDetails.self, from: $0) }
        self.init(
            date: managedObject.date,
            type: type,
            deviceIdentifier: managedObject.deviceIdentifier,
            expectedLifetime: managedObject.expectedLifetime,
            warmupPeriod: managedObject.warmupPeriod,
            failureMessage: managedObject.failureMessage,
            calibration: details?.cgmCalibration,
            error: details?.error,
            metadata: details?.metadata
        )
    }

    var encodedDetails: Data? {
        let details = CgmEventDetails(event: self)
        guard !details.isEmpty else {
            return nil
        }
        return try? JSONEncoder().encode(details)
    }
}

extension CgmEvent {
    var persistedCgmEvent: PersistedCgmEvent? {
        return PersistedCgmEvent(managedObject: self)
    }
}
