import Foundation

public enum SXXWDateError: Error, Equatable { case invalidDate, invalidRange, invalidBounds }

/// A strict Gregorian calendar key. No Date/Calendar normalization or timezone
/// conversion is used by validation, comparison, arithmetic, or coding.
public struct SXXWCivilDate: Hashable, Comparable, Codable, Sendable {
    public let year: Int, month: Int, day: Int
    public init(year: Int,month: Int,day: Int) throws {
        guard (1...9999).contains(year),(1...12).contains(month),(1...Self.days(in: month,year: year)).contains(day) else { throw SXXWDateError.invalidDate }
        self.year = year; self.month = month; self.day = day
    }
    public init(key: String) throws {
        let units = Array(key.utf8)
        guard units.count == 10,units[4] == 45,units[7] == 45,units.enumerated().allSatisfy({ $0.offset == 4 || $0.offset == 7 || (48...57).contains($0.element) }),let year = Int(key.prefix(4)),let month = Int(key.dropFirst(5).prefix(2)),let day = Int(key.suffix(2)) else { throw SXXWDateError.invalidDate }
        try self.init(year: year,month: month,day: day)
    }
    public var key: String { String(format: "%04d-%02d-%02d",year,month,day) }
    public static func isLeapYear(_ year: Int) -> Bool { year%4 == 0 && (year%100 != 0 || year%400 == 0) }
    public static func days(in month: Int,year: Int) -> Int {
        guard (1...12).contains(month) else { return 0 }
        if month == 2 { return isLeapYear(year) ? 29 : 28 }; return [4,6,9,11].contains(month) ? 30 : 31
    }
    /// One is Monday, 0001-01-01, matching the other platform models.
    public var ordinal: Int {
        let prior = year-1
        return prior*365+prior/4-prior/100+prior/400+(1..<month).reduce(0) { $0+Self.days(in: $1,year: year) }+day
    }
    public var weekday: Int { (ordinal-1)%7 }
    public var firstOfMonth: SXXWCivilDate { try! .init(year: year,month: month,day: 1) }
    public static func < (lhs: Self,rhs: Self) -> Bool { lhs.ordinal < rhs.ordinal }
    public func addingDays(_ count: Int) -> SXXWCivilDate? {
        let sum = ordinal.addingReportingOverflow(count); guard !sum.overflow else { return nil }; return Self.fromOrdinal(sum.partialValue)
    }
    public func addingMonths(_ count: Int) -> SXXWCivilDate? {
        let total = (year-1)*12+month-1, sum = total.addingReportingOverflow(count)
        guard !sum.overflow,(0..<9999*12).contains(sum.partialValue) else { return nil }
        let y = sum.partialValue/12+1,m = sum.partialValue%12+1
        return try? .init(year: y,month: m,day: min(day,Self.days(in: m,year: y)))
    }
    public static func fromOrdinal(_ ordinal: Int) -> SXXWCivilDate? {
        guard (1...3652059).contains(ordinal) else { return nil }
        let dayIndex = ordinal-1
        var low = 1,high = 9999
        while low < high { let mid = (low+high+1)/2,p = mid-1,start = p*365+p/4-p/100+p/400; if start <= dayIndex { low = mid } else { high = mid-1 } }
        let p = low-1; var rest = dayIndex-(p*365+p/4-p/100+p/400),month = 1
        while rest >= days(in: month,year: low) { rest -= days(in: month,year: low); month += 1 }
        return try? .init(year: low,month: month,day: rest+1)
    }
    private enum CodingKeys: String,CodingKey { case year,month,day }
    public init(from decoder: Decoder) throws { let c = try decoder.container(keyedBy: CodingKeys.self); try self.init(year: c.decode(Int.self,forKey: .year),month: c.decode(Int.self,forKey: .month),day: c.decode(Int.self,forKey: .day)) }
}

public struct SXXWDateRange: Hashable, Codable, Sendable {
    public let start: SXXWCivilDate, end: SXXWCivilDate
    public init(start: SXXWCivilDate,end: SXXWCivilDate) throws { guard start <= end else { throw SXXWDateError.invalidRange }; self.start = start; self.end = end }
    private enum CodingKeys: String,CodingKey { case start,end }
    public init(from decoder: Decoder) throws { let c = try decoder.container(keyedBy: CodingKeys.self); try self.init(start: c.decode(SXXWCivilDate.self,forKey: .start),end: c.decode(SXXWCivilDate.self,forKey: .end)) }
}

public struct SXXWDateConstraints: Equatable, Sendable {
    public let minimum: SXXWCivilDate?,maximum: SXXWCivilDate?,disabledDates: Set<SXXWCivilDate>
    public init(minimum: SXXWCivilDate? = nil,maximum: SXXWCivilDate? = nil,disabledDates: Set<SXXWCivilDate> = []) throws {
        if let minimum,let maximum,minimum > maximum { throw SXXWDateError.invalidBounds }
        self.minimum = minimum; self.maximum = maximum; self.disabledDates = disabledDates
    }
    public func allows(_ date: SXXWCivilDate) -> Bool { (minimum.map { date >= $0 } ?? true) && (maximum.map { date <= $0 } ?? true) && !disabledDates.contains(date) }
    public func allows(_ range: SXXWDateRange) -> Bool { allows(range.start) && allows(range.end) && !disabledDates.contains { $0 >= range.start && $0 <= range.end } }
}

public enum SXXWCalendarSelectionMode { case single, range }

/// Pure draft ownership shared by the inline calendar and component presenter.
public struct SXXWDateSelectionDraft {
    public let mode: SXXWCalendarSelectionMode
    public private(set) var committedDate: SXXWCivilDate?
    public private(set) var committedRange: SXXWDateRange?
    public private(set) var start: SXXWCivilDate?,end: SXXWCivilDate?
    public var constraints: SXXWDateConstraints
    public init(date: SXXWCivilDate?,constraints: SXXWDateConstraints = try! .init()) { mode = .single; committedDate = date; start = date; self.constraints = constraints }
    public init(range: SXXWDateRange?,constraints: SXXWDateConstraints = try! .init()) { mode = .range; committedRange = range; start = range?.start; end = range?.end; self.constraints = constraints }
    public var range: SXXWDateRange? { guard let start,let end else { return nil }; return try? .init(start: start,end: end) }
    public var canConfirm: Bool { mode == .single ? start.map(constraints.allows) ?? false : range.map(constraints.allows) ?? false }
    public mutating func synchronize(date: SXXWCivilDate?) { guard mode == .single,committedDate != date else { return }; committedDate = date; start = date; end = nil }
    public mutating func synchronize(range: SXXWDateRange?) { guard mode == .range,committedRange != range else { return }; committedRange = range; start = range?.start; end = range?.end }
    @discardableResult public mutating func select(_ date: SXXWCivilDate) -> Bool {
        guard constraints.allows(date) else { return false }
        if mode == .single { start = date; return true }
        guard let start, end == nil,constraints.allows(start) else { start = date; end = nil; return true }
        if date < start { self.start = date; return true }
        guard let range = try? SXXWDateRange(start: start,end: date),constraints.allows(range) else { self.start = date; end = nil; return true }
        end = date; return true
    }
    public mutating func cancel() { start = committedDate ?? committedRange?.start; end = committedRange?.end }
}
