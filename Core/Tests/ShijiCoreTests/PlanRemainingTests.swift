import XCTest
@testable import ShijiCore

final class PlanRemainingTests: XCTestCase {

    private var calendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        return cal
    }

    private var now: Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: 7, hour: 10))!
    }

    private func day(_ offset: Int, hour: Int = 9) -> Date {
        calendar.date(byAdding: .day, value: offset, to: calendar.date(from: DateComponents(year: 2026, month: 12, day: 7, hour: hour))!)!
    }

    private func describe(due: Date?, completed: Bool = false) -> String {
        PlanRemaining.describe(dueDate: due, isCompleted: completed, now: now, calendar: calendar)
    }

    func testCompleted() {
        XCTAssertEqual(describe(due: day(0), completed: true), "已完成")
    }

    func testUndated() {
        XCTAssertEqual(describe(due: nil), "无期限")
    }

    func testToday() {
        XCTAssertEqual(describe(due: day(0)), "今天")
    }

    func testTomorrow() {
        XCTAssertEqual(describe(due: day(1)), "明天")
    }

    func testWithinAWeek() {
        XCTAssertEqual(describe(due: day(5)), "还有 5 天")
        XCTAssertEqual(describe(due: day(7)), "还有 7 天")
    }

    func testBeyondAWeekShowsDate() {
        XCTAssertEqual(describe(due: calendar.date(from: DateComponents(year: 2026, month: 12, day: 20, hour: 9))!), "12月20日")
    }

    func testOverdue() {
        XCTAssertEqual(describe(due: day(-1)), "已逾期 1 天")
        XCTAssertEqual(describe(due: day(-3)), "已逾期 3 天")
    }

    func testOverdueFlag() {
        XCTAssertTrue(PlanRemaining.isOverdue(dueDate: day(-1), isCompleted: false, now: now, calendar: calendar))
        XCTAssertFalse(PlanRemaining.isOverdue(dueDate: day(0), isCompleted: false, now: now, calendar: calendar))
        XCTAssertFalse(PlanRemaining.isOverdue(dueDate: day(-1), isCompleted: true, now: now, calendar: calendar))
        XCTAssertFalse(PlanRemaining.isOverdue(dueDate: nil, isCompleted: false, now: now, calendar: calendar))
    }

    func testIsToday() {
        XCTAssertTrue(PlanRemaining.isToday(dueDate: day(0), now: now, calendar: calendar))
        XCTAssertFalse(PlanRemaining.isToday(dueDate: day(1), now: now, calendar: calendar))
        XCTAssertFalse(PlanRemaining.isToday(dueDate: nil, now: now, calendar: calendar))
    }
}
