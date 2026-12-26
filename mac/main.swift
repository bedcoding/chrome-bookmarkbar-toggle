// 북마크바 토글 확장의 맥 쪽 도우미다.
// 확장 아이콘을 누르면 Chrome이 네이티브 메시징으로 이 프로그램을 실행한다.
// 프로그램은 북마크바 단축키 Cmd+Shift+B를 대신 누르고 결과를 Chrome에 돌려준다.
// Chrome 확장 API에는 북마크바 표시 여부를 바꾸는 기능이 없어서 이렇게 우회한다.

import CoreGraphics
import Foundation

// B 키의 가상 키 코드(kVK_ANSI_B)다.
// 문자 대신 키 코드를 보내므로 한글 입력 상태에서도 같은 키로 전달된다.
let keyCodeB: CGKeyCode = 11

// 터미널에서 Chrome과의 통신 형식만 시험할 때 쓰는 인자다.
// 이 인자가 있으면 권한을 묻거나 키를 누르지 않는다.
let dryRun = CommandLine.arguments.contains("--dry-run")

func readExactly(_ count: Int) -> Data? {
    var data = Data()
    while data.count < count {
        guard let chunk = try? FileHandle.standardInput.read(upToCount: count - data.count),
              !chunk.isEmpty
        else { return nil }
        data.append(chunk)
    }
    return data
}

// Chrome 메시지는 4바이트 길이(이 기기의 바이트 순서) 뒤에 UTF-8 JSON이 붙는다.
func readMessage() -> [String: Any]? {
    guard let header = readExactly(4) else { return nil }
    let length = Int(header.withUnsafeBytes { $0.loadUnaligned(as: UInt32.self) })
    // 이 확장의 요청은 수십 바이트라서 그보다 훨씬 큰 길이는 잘못된 입력으로 본다.
    guard length <= 1 << 20, let body = readExactly(length) else { return nil }
    return (try? JSONSerialization.jsonObject(with: body)) as? [String: Any]
}

func reply(_ payload: [String: Any]) {
    guard let body = try? JSONSerialization.data(withJSONObject: payload) else { return }
    var length = UInt32(body.count)
    var frame = Data(bytes: &length, count: 4)
    frame.append(body)
    FileHandle.standardOutput.write(frame)
}

func pressCommandShiftB() -> Bool {
    guard let source = CGEventSource(stateID: .hidSystemState),
          let down = CGEvent(keyboardEventSource: source, virtualKey: keyCodeB, keyDown: true),
          let up = CGEvent(keyboardEventSource: source, virtualKey: keyCodeB, keyDown: false)
    else { return false }
    let flags: CGEventFlags = [.maskCommand, .maskShift]
    down.flags = flags
    up.flags = flags
    down.post(tap: .cghidEventTap)
    // 실제로 키를 누를 때처럼 누름과 뗌 사이에 짧은 간격을 둔다.
    usleep(10_000)
    up.post(tap: .cghidEventTap)
    return true
}

guard let message = readMessage() else {
    // Chrome은 항상 요청을 보낸다.
    // 요청 없이 실행됐다면 키를 누르지 않고 끝낸다.
    exit(1)
}

guard (message["cmd"] as? String) == "toggle" else {
    reply(["ok": false, "error": "unknown_command"])
    exit(0)
}

if dryRun {
    reply(["ok": true, "dryRun": true])
    exit(0)
}

// 키 입력을 만들려면 손쉬운 사용 목록에 있는 권한이 필요하다.
// 권한이 없으면 macOS 허용 창을 띄우고 이번 클릭은 실패로 알린다.
// 허용한 뒤 다시 누르면 그때부터 동작한다.
guard CGPreflightPostEventAccess() else {
    _ = CGRequestPostEventAccess()
    reply(["ok": false, "error": "accessibility"])
    exit(0)
}

if pressCommandShiftB() {
    reply(["ok": true])
} else {
    reply(["ok": false, "error": "event_failed"])
}
