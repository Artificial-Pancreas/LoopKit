//
//  HKUnit.swift
//  Naterade
//
//  Created by Nathan Racklyeft on 1/17/16.
//  Copyright © 2016 Nathan Racklyeft. All rights reserved.
//

import HealthKit


extension HKUnit {
    public static let milligramsPerDeciliter: HKUnit = {
        return HKUnit.gramUnit(with: .milli).unitDivided(by: .literUnit(with: .deci))
    }()

    public static let millimolesPerLiter: HKUnit = {
        return HKUnit.moleUnit(with: .milli, molarMass: HKUnitMolarMassBloodGlucose).unitDivided(by: .liter())
    }()

    public static let milligramsPerDeciliterPerMinute: HKUnit = {
        return HKUnit.milligramsPerDeciliter.unitDivided(by: .minute())
    }()

    public static let millimolesPerLiterPerMinute: HKUnit = {
        return HKUnit.millimolesPerLiter.unitDivided(by: .minute())
    }()

    /// `LoopUnit.internationalUnit` on `next-dev`; HealthKit only has the method.
    public static let internationalUnit: HKUnit = {
        return HKUnit.internationalUnit()
    }()

    public static let internationalUnitsPerHour: HKUnit = {
        return HKUnit.internationalUnit().unitDivided(by: .hour())
    }()

    public static let gramsPerUnit: HKUnit = {
        return HKUnit.gram().unitDivided(by: .internationalUnit())
    }()
    
    var foundationUnit: Unit? {
        if self == HKUnit.milligramsPerDeciliter {
            return UnitConcentrationMass.milligramsPerDeciliter
        }

        if self == HKUnit.millimolesPerLiter {
            return UnitConcentrationMass.millimolesPerLiter(withGramsPerMole: HKUnitMolarMassBloodGlucose)
        }

        if self == HKUnit.gram() {
            return UnitMass.grams
        }

        return nil
    }
    
    /// The smallest value expected to be visible on a chart
    var chartableIncrement: Double {
        if self == .milligramsPerDeciliter {
            return 1
        } else {
            return 1 / 25
        }
    }
}

// MARK: - LoopQuantity / LoopUnit

/// LoopKit `next-dev` owns `LoopQuantity` and `LoopUnit` as its own value types (LoopKit/LoopKit#674),
/// and the CGM kits written against it (G7SensorKit, LibreLoop) use those names. On this `dev`
/// line glucose quantities are still `HKQuantity`/`HKUnit`, so the names are aliases, and the
/// unit constants above are public for the same reason.
public typealias LoopQuantity = HKQuantity
public typealias LoopUnit = HKUnit

public extension LoopUnit {
    var localizedShortUnitString: String {
        switch self {
        case .millimolesPerLiter:
            return LocalizedString("mmol/L", comment: "The short unit display string for millimoles per liter")
        case .milligramsPerDeciliter:
            return LocalizedString("mg/dL", comment: "The short unit display string for milligrams of glucose per decilter")
        case .internationalUnit():
            return LocalizedString("U", comment: "The short unit display string for international units of insulin")
        case .gram():
            return LocalizedString("g", comment: "The short unit display string for grams")
        default:
            return String(describing: self)
        }
    }
}
