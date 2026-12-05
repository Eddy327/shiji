import XCTest
@testable import ShijiCore

/// 中文日期解析测试。
///
/// 参考时间固定为 2026-12-07 10:00（周一，Asia/Shanghai），
/// 因此所有期望值都是确定值，不受运行时间影响。
final class ChineseDateParserTests: XCTestCase {

    private var calendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        cal.locale = Locale(identifier: "zh_CN")
        return cal
    }

    private var reference: Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: 7, hour: 10, minute: 0))!
    }

    private func parse(_ text: String) -> ParsedDate? {
        ChineseDateParser.parseFirst(in: text, reference: reference, calendar: calendar)
    }

    private func assertDate(
        _ text: String,
        year: Int,
        month: Int,
        day: Int,
        hour: Int = 9,
        minute: Int = 0,
        hasTime: Bool = false,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        guard let parsed = parse(text) else {
            XCTFail("无法解析日期：\(text)", file: file, line: line)
            return
        }
        let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: parsed.date)
        XCTAssertEqual(parts.year, year, "年不符：\(text)", file: file, line: line)
        XCTAssertEqual(parts.month, month, "月不符：\(text)", file: file, line: line)
        XCTAssertEqual(parts.day, day, "日不符：\(text)", file: file, line: line)
        XCTAssertEqual(parts.hour, hour, "时不符：\(text)", file: file, line: line)
        XCTAssertEqual(parts.minute, minute, "分不符：\(text)", file: file, line: line)
        XCTAssertEqual(parsed.hasTime, hasTime, "是否含时刻判断错误：\(text)", file: file, line: line)
    }

    // MARK: - 相对日

    func testToday() { assertDate("今天", year: 2026, month: 12, day: 7) }
    func testTomorrow() { assertDate("明天", year: 2026, month: 12, day: 8) }
    func testDayAfterTomorrow() { assertDate("后天", year: 2026, month: 12, day: 9) }
    func testThreeDaysAfterTomorrow() { assertDate("大后天", year: 2026, month: 12, day: 10) }
    func testYesterday() { assertDate("昨天", year: 2026, month: 12, day: 6) }
    func testDaysLater() { assertDate("3天后", year: 2026, month: 12, day: 10) }

    // MARK: - 星期

    func testBareWeekdayRollsForward() {
        // 参考日是周一，本应落在本週三（12-09）
        assertDate("周三", year: 2026, month: 12, day: 9)
    }

    func testThisWeekFriday() {
        assertDate("这周五", year: 2026, month: 12, day: 11)
    }

    func testSundayUsesCalendarConvention() {
        assertDate("周日", year: 2026, month: 12, day: 13)
    }

    func testNextWeekMonday() {
        assertDate("下周一", year: 2026, month: 12, day: 14)
    }

    func testNextWeekWednesday() {
        assertDate("下周三", year: 2026, month: 12, day: 16)
    }

    // MARK: - 绝对日期

    func testMonthDay() { assertDate("12月20日", year: 2026, month: 12, day: 20) }

    func testMonthDayWithYear() { assertDate("2027年1月1日", year: 2027, month: 1, day: 1) }

    func testPastMonthDayRollsToNextYear() {
        // 12月1日已过去，滚到明年
        assertDate("12月1日", year: 2027, month: 12, day: 1)
    }

    // MARK: - 日期 + 时刻

    func testDateWithClock() {
        assertDate("明天 14:30", year: 2026, month: 12, day: 8, hour: 14, minute: 30, hasTime: true)
    }

    func testDateWithChineseClock() {
        assertDate("下周三 3 点跟老张吃饭", year: 2026, month: 12, day: 16, hour: 3, minute: 0, hasTime: true)
    }

    func testAfternoonClock() {
        assertDate("12月20日下午3点", year: 2026, month: 12, day: 20, hour: 15, minute: 0, hasTime: true)
    }

    func testEveningHalfPast() {
        assertDate("后天晚上8点半", year: 2026, month: 12, day: 9, hour: 20, minute: 30, hasTime: true)
    }

    // MARK: - 不该识别的情况

    func testPlainTextReturnsNil() {
        XCTAssertNil(parse("记一下买牛奶"))
    }

    func testTimeOnlyReturnsNil() {
        // 只有时刻没有日期，无法确定是哪天，不猜测
        XCTAssertNil(parse("下午3点开会"))
    }

    func testEmptyStringReturnsNil() {
        XCTAssertNil(parse(""))
    }

    // MARK: - 命中文本

    func testMatchedTextCoversDateAndTime() {
        guard let parsed = parse("下周三 3 点跟老张吃饭") else {
            return XCTFail("应能解析")
        }
        XCTAssertEqual(parsed.matchedText, "下周三 3 点")
    }

    func testRangeMatchesMatchedText() {
        let text = "明天记得问物业电梯维修的事"
        guard let parsed = parse(text) else { return XCTFail("应能解析") }
        XCTAssertEqual(String(text[parsed.range]), parsed.matchedText)
        XCTAssertEqual(parsed.matchedText, "明天")
    }
}
