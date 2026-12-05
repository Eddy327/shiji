import XCTest
@testable import ShijiCore

/// 通知排期规则测试。
///
/// 参考时间固定为 2026-12-07 10:00（周一，Asia/Shanghai），全部为确定值。
final class NotificationRulesTests: XCTestCase {

    private var calendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        cal.locale = Locale(identifier: "zh_CN")
        return cal
    }

    private var now: Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: 7, hour: 10, minute: 0))!
    }

    private func date(_ y: Int, _ mo: Int, _ d: Int, _ h: Int = 9, _ mi: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: y, month: mo, day: d, hour: h, minute: mi))!
    }

    private func input(
        due: Date?,
        hasTime: Bool = false,
        createdAt: Date? = nil,
        completed: Bool = false,
        title: String = "交房租"
    ) -> PlanNotificationInput {
        PlanNotificationInput(
            id: UUID(uuidString: "11111111-2222-3333-4444-555555555555")!,
            title: title,
            dueDate: due,
            hasDueTime: hasTime,
            createdAt: createdAt ?? now,
            isCompleted: completed
        )
    }

    private func plan(
        _ input: PlanNotificationInput,
        settings: NotificationSettings = .default
    ) -> [PlannedNotification] {
        NotificationRules.plan(input, settings: settings, now: now, calendar: calendar)
    }

    private func identifiers(_ list: [PlannedNotification]) -> [String] {
        list.map(\.identifier)
    }

    // MARK: - 基础

    func testCompletedPlanProducesNothing() {
        XCTAssertTrue(plan(input(due: date(2026, 12, 10), completed: true)).isEmpty)
    }

    func testEmptyTitleProducesNothing() {
        XCTAssertTrue(plan(input(due: date(2026, 12, 10), title: "")).isEmpty)
    }

    // MARK: - 无期限计划

    func testUndatedPlanRemindsOnceAfterInterval() {
        let list = plan(input(due: nil))
        XCTAssertEqual(list.count, 1)
        XCTAssertTrue(list[0].identifier.hasSuffix("-undated"))
        XCTAssertEqual(list[0].fireDate, date(2026, 12, 10))
        XCTAssertEqual(list[0].body, "还没有定期限，要不要定一个？")
    }

    func testUndatedPlanRespectsConfigurableInterval() {
        let settings = NotificationSettings(defaultReminderIntervalDays: 1)
        let list = plan(input(due: nil), settings: settings)
        XCTAssertEqual(list.first?.fireDate, date(2026, 12, 8))
    }

    // MARK: - 有期限计划

    func testDatedPlanProducesDayBeforeAndDueDay() {
        let list = plan(input(due: date(2026, 12, 10)))
        XCTAssertTrue(identifiers(list).contains { $0.hasSuffix("-due1d") })
        XCTAssertTrue(identifiers(list).contains { $0.hasSuffix("-dueDay") })

        XCTAssertEqual(list.first { $0.identifier.hasSuffix("-due1d") }?.fireDate, date(2026, 12, 9))
        XCTAssertEqual(list.first { $0.identifier.hasSuffix("-dueDay") }?.fireDate, date(2026, 12, 10))
    }

    func testDatedPlanWithoutTimeHasNoThirtyMinuteReminder() {
        let list = plan(input(due: date(2026, 12, 10)))
        XCTAssertFalse(identifiers(list).contains { $0.hasSuffix("-dueSoon") })
    }

    func testDatedPlanWithTimeAddsThirtyMinuteReminder() {
        let due = date(2026, 12, 10, 15, 0)
        let list = plan(input(due: due, hasTime: true))
        let soon = list.first { $0.identifier.hasSuffix("-dueSoon") }
        XCTAssertEqual(soon?.fireDate, date(2026, 12, 10, 14, 30))
    }

    func testOverdueStartsAfterDueDayEnds() {
        // 无具体时刻：12-10 当天不算逾期，12-11 起才提醒
        let list = plan(input(due: date(2026, 12, 10)))
        let overdue = list.filter { $0.identifier.contains("-overdue-") }
        XCTAssertFalse(overdue.isEmpty)
        XCTAssertTrue(overdue.allSatisfy { $0.fireDate > date(2026, 12, 10, 23, 59) })
        XCTAssertEqual(overdue.first?.fireDate, date(2026, 12, 11))
        XCTAssertEqual(overdue.first?.body, "已逾期 1 天")
    }

    func testOverdueCanBeDisabled() {
        let settings = NotificationSettings(remindOnOverdueDaily: false)
        let list = plan(input(due: date(2026, 12, 10)), settings: settings)
        XCTAssertFalse(identifiers(list).contains { $0.contains("-overdue-") })
        XCTAssertEqual(list.count, 2)
    }

    func testPastDueDateKeepsOnlyFutureOverdueReminders() {
        let list = plan(input(due: date(2026, 12, 1)))
        XCTAssertFalse(identifiers(list).contains { $0.hasSuffix("-due1d") })
        XCTAssertFalse(identifiers(list).contains { $0.hasSuffix("-dueDay") })
        XCTAssertFalse(list.isEmpty)
        XCTAssertTrue(list.allSatisfy { $0.fireDate > now })
    }

    // MARK: - 免打扰

    func testQuietHoursShiftLateNightToMorning() {
        // 12-10 23:30 到期，提前 30 分钟是 23:00，落在免打扰内 → 顺延到次日 08:00
        let due = date(2026, 12, 10, 23, 30)
        let list = plan(input(due: due, hasTime: true))
        let soon = list.first { $0.identifier.hasSuffix("-dueSoon") }
        XCTAssertEqual(soon?.fireDate, date(2026, 12, 11, 8, 0))
    }

    func testQuietHoursDisabledKeepsOriginalTime() {
        let settings = NotificationSettings(quietHours: QuietHours(enabled: false, startHour: 22, endHour: 8))
        let due = date(2026, 12, 10, 23, 30)
        let list = plan(input(due: due, hasTime: true), settings: settings)
        let soon = list.first { $0.identifier.hasSuffix("-dueSoon") }
        XCTAssertEqual(soon?.fireDate, date(2026, 12, 10, 23, 0))
    }

    func testQuietHoursAdjustmentForEarlyMorning() {
        let quiet = QuietHours(enabled: true, startHour: 22, endHour: 8)
        let earlyMorning = date(2026, 12, 10, 3, 0)
        XCTAssertEqual(
            NotificationRules.adjustedForQuietHours(earlyMorning, quiet: quiet, calendar: calendar),
            date(2026, 12, 10, 8, 0)
        )
    }

    func testQuietHoursLeavesDaytimeUntouched() {
        let quiet = QuietHours(enabled: true, startHour: 22, endHour: 8)
        let noon = date(2026, 12, 10, 12, 0)
        XCTAssertEqual(
            NotificationRules.adjustedForQuietHours(noon, quiet: quiet, calendar: calendar),
            noon
        )
    }

    // MARK: - 结果质量

    func testResultsAreSortedAscending() {
        let list = plan(input(due: date(2026, 12, 10), hasTime: true))
        let dates = list.map(\.fireDate)
        XCTAssertEqual(dates, dates.sorted())
    }

    func testIdentifiersAreUnique() {
        let list = plan(input(due: date(2026, 12, 10), hasTime: true))
        XCTAssertEqual(identifiers(list).count, Set(identifiers(list)).count)
    }

    func testAllNotificationsCarryPlanTitle() {
        let list = plan(input(due: date(2026, 12, 10)))
        XCTAssertTrue(list.allSatisfy { $0.title == "交房租" })
    }
}
