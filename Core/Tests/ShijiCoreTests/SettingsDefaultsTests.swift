import XCTest
@testable import ShijiCore

/// 设置默认值测试：数值必须与 PRD §5.5 完全一致。
final class SettingsDefaultsTests: XCTestCase {

    func testDefaultReminderIntervalIsThreeDays() {
        XCTAssertEqual(SettingsDefaults.defaultReminderIntervalDays, 3, "PRD §5.5：无期限提醒默认 3 天")
    }

    func testOverdueDailyReminderIsOnByDefault() {
        XCTAssertTrue(SettingsDefaults.remindOnOverdueDaily, "PRD §5.5：逾期每日提醒默认开启")
    }

    func testQuietHoursDefaultTo22To8() {
        XCTAssertTrue(SettingsDefaults.quietHoursEnabled)
        XCTAssertEqual(SettingsDefaults.quietStartHour, 22)
        XCTAssertEqual(SettingsDefaults.quietEndHour, 8)
    }

    func testSnapshotDefaults() {
        XCTAssertTrue(SettingsDefaults.autoSnapshotEnabled, "默认开启自动快照")
        XCTAssertEqual(SettingsDefaults.snapshotKeepCount, 7, "PRD §5.5：保留 7 份快照")
    }

    func testAppearanceDefaultsToSystem() {
        XCTAssertEqual(SettingsDefaults.appearance, .system)
    }

    func testSettingsKeysAreDistinct() {
        let keys = [
            SettingsKey.defaultReminderIntervalDays,
            SettingsKey.remindOnOverdueDaily,
            SettingsKey.quietHoursEnabled,
            SettingsKey.quietStartHour,
            SettingsKey.quietEndHour,
            SettingsKey.appearance,
            SettingsKey.autoSnapshotEnabled,
            SettingsKey.snapshotKeepCount
        ]
        XCTAssertEqual(keys.count, Set(keys).count, "设置项的持久化键不能重复")
        XCTAssertTrue(keys.allSatisfy { $0.hasPrefix("settings.") }, "设置键统一使用 settings. 前缀")
    }

    func testPlanStatusRawValuesAreStable() {
        XCTAssertEqual(PlanStatus.pending.rawValue, "pending")
        XCTAssertEqual(PlanStatus.completed.rawValue, "completed")
        XCTAssertEqual(PlanStatus.allCases.count, 2)
    }

    func testAppearanceHasThreeOptions() {
        XCTAssertEqual(AppAppearance.allCases.count, 3)
        XCTAssertEqual(AppAppearance.system.title, "跟随系统")
    }
}
