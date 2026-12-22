import LoomCompiler
import LoomCore
import XCTest

final class TypedDictionarySpreadTests: XCTestCase {
    private func texts(_ source: String) throws -> [String?] {
        let document = try Document(data: LoomCompiler.compile(source).encoded())
        return LoomRuntime(document: document).root.children.map(\.style.text)
    }

    func testSpreadAfterFieldsKeepsTheDictionaryType() throws {
        XCTAssertEqual(try texts("""
        state scores: [string: int] = ["ann": 3]
        func withDefaults(s: [string: int]) -> [string: int] = ["zoe": 0, "ann": 1, ...s]
        VStack {
            Text(str(withDefaults(scores)["zoe"]))
            Text(str(withDefaults(scores)["ann"]))
        }
        """), ["0", "3"])
    }

    func testAnOptionalDictionaryCanBeSpread() throws {
        XCTAssertEqual(try texts("""
        state extra: [string: int]? = nil
        func withDefaults(s: [string: int]?) -> [string: int] = ["zoe": 5, ...s]
        VStack { Text(str(withDefaults(extra)["zoe"])) }
        """), ["5"])
    }

    func testAConditionalSpreadKeepsTheDictionaryType() throws {
        XCTAssertEqual(try texts("""
        state on = true
        func totals(flag: bool) -> [string: int] = ["ann": 1, ...(flag ? ["zoe": 2] : nil)]
        VStack { Text(str(totals(on)["zoe"])); Text(str(totals(!on)["ann"])) }
        """), ["2", "1"])
    }

    func testAFunctionNamedMergeRecordKeepsItsOwnArguments() throws {
        XCTAssertEqual(try texts("""
        state n: int = 4
        func mergeRecord(n: int) -> [string: int] = ["ann": n]
        func totals(n: int) -> [string: int] = mergeRecord(n)
        VStack { Text(str(totals(n)["ann"])) }
        """), ["4"])
    }

    func testARecordWithMatchingFieldsCanBeSpread() throws {
        let source = """
        type Patch { bonus: int, extra: int }
        state scores: [string: int] = ["ann": 3]
        func patched(s: [string: int], p: Patch) -> [string: int] = [...s, ...p]
        VStack { Text(str(patched(scores, ["bonus": 2, "extra": 4])["bonus"])); Text(str(patched(scores, ["bonus": 2, "extra": 4])["ann"])) }
        """
        XCTAssertEqual(try texts(source), ["2", "3"])
        for type in ["string", "int?"] {
            XCTAssertThrowsError(try LoomCompiler.compile(source.replacingOccurrences(of: "extra: int", with: "extra: \(type)")), type) {
                XCTAssertTrue("\($0)".contains("expected [string: int], got Patch"), "\($0)")
            }
        }
    }

    func testNonoptionalValuesCanBeSpreadIntoOptionalOnes() throws {
        XCTAssertEqual(try texts("""
        type Patch { bonus: int }
        state scores: [string: int?] = ["ann": 3]
        state more: [string: int] = ["zoe": 4]
        func patched(s: [string: int?], m: [string: int], p: Patch) -> [string: int?] = [...s, ...m, ...p]
        VStack {
            Text(str(patched(scores, more, ["bonus": 2])["ann"]))
            Text(str(patched(scores, more, ["bonus": 2])["zoe"]))
            Text(str(patched(scores, more, ["bonus": 2])["bonus"]))
        }
        """), ["3", "4", "2"])
    }

    func testFieldsAroundASpreadAreChecked() {
        let values = [
            #"[...s, "zoe": "bad"]"#,
            #"["zoe": "bad", ...s]"#,
            #"["zoe": 1, ...(count(s) == 0 ? ["ann": "bad"] : ["ann": 2])]"#
        ]
        for type in ["[string: int]", "[string: int]?"] {
            for value in values {
                XCTAssertThrowsError(try LoomCompiler.compile("""
                state scores: [string: int] = ["ann": 3]
                func patched(s: \(type)) -> \(type) = \(value)
                Text(str(patched(scores)))
                """), "\(type) \(value)") { XCTAssertTrue("\($0)".contains("expected int, got string"), "\($0)") }
            }
        }
    }
}
