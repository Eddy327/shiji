import XCTest
@testable import ShijiCore

final class HomeAggregatorTests: XCTestCase {

    private var calendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        return cal
    }

    private var now: Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: 7, hour: 10))!
    }

    private func day(_ offset: Int, hour: Int = 9) -> Date {
        let base = calendar.date(from: DateComponents(year: 2026, month: 12, day: 7, hour: hour))!
        return calendar.date(byAdding: .day, value: offset, to: base)!
    }

    private func plan(_ id: Int, due: Date?, completed: Bool = false) -> HomePlanInput {
        HomePlanInput(
            id: UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", id))!,
            title: "计划 \(id)",
            dueDate: due,
            isCompleted: completed
        )
    }

    func testTodayOnlyIncludesTodayDue() {
        let plans = [
            plan(1, due: day(0, hour: 15)),
            plan(2, due: day(1)),
            plan(3, due: day(-1))
        ]
        let result = HomeAggregator.today(plans, now: now, calendar: calendar)
        XCTAssertEqual(result.map(\.title), ["计划 1"])
    }

    func testTodayExcludesCompleted() {
        let plans = [plan(1, due: day(0), completed: true)]
        XCTAssertTrue(HomeAggregator.today(plans, now: now, calendar: calendar).isEmpty)
    }

    func testUpcomingIncludesOverdueFirst() {
        let plans = [
            plan(1, due: day(2)),
            plan(2, due: day(-2)),
            plan(3, due: day(1))
        ]
        let result = HomeAggregator.upcoming(plans, now: now, calendar: calendar)
        XCTAssertEqual(result.first?.title, "计划 2", "逾期项必须排在最前")
        XCTAssertTrue(result.first?.isOverdue == true)
        XCTAssertEqual(result.first?.remainingText, "已逾期 2 天")
    }

    func testUpcomingRespectsWindow() {
        let plans = [
            plan(1, due: day(2)),
            plan(2, due: day(5))
        ]
        let result = HomeAggregator.upcoming(plans, now: now, calendar: calendar)
        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result.first?.title, "计划 1")
    }

    func testUpcomingExcludesUndatedAndCompleted() {
        let plans = [
            plan(1, due: nil),
            plan(2, due: day(1), completed: true)
        ]
        XCTAssertTrue(HomeAggregator.upcoming(plans, now: now, calendar: calendar).isEmpty)
    }

    func testUpcomingIsSortedByDueDateAfterOverdue() {
        let plans = [
            plan(1, due: day(2)),
            plan(2, due: day(1))
        ]
        let result = HomeAggregator.upcoming(plans, now: now, calendar: calendar)
        XCTAssertEqual(result.map(\.title), ["计划 2", "计划 1"])
    }

    func testSectionsAreCapped() {
        let plans = (1...20).map { plan($0, due: day(0, hour: 9)) }
        XCTAssertEqual(HomeAggregator.today(plans, now: now, calendar: calendar).count, HomeAggregator.maxItems)
    }

    func testItemCarriesRemainingText() {
        let plans = [plan(1, due: day(1))]
        let result = HomeAggregator.upcoming(plans, now: now, calendar: calendar)
        XCTAssertEqual(result.first?.remainingText, "明天")
        XCTAssertEqual(result.first?.isOverdue, false)
    }
}
