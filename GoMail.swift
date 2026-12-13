import AppKit

// Plain-text input only. Never render HTML or load remote resources.
func makeDraft(_ plain: String, mission: String) -> Data? {
    let lines = plain.components(separatedBy: "\n")
    let ids = mission.split(separator: "_")
    guard ids.count == 2, lines.count >= 7, lines[0].hasPrefix("היי"),
          lines[2] == "סיימתי לעבוד על המשימה, מצורף בגו.",
          lines[6] == "תוכן המשימה — מה התבקשתי לבצע:" else { return nil }
    let mac = "לפתיחה ב־Mac", pc = "לפתיחה ב־PC"
    guard lines[3].hasPrefix(mac + ": "), lines[4].hasPrefix(pc + ": ") else { return nil }
    let smb = String(lines[3].dropFirst(mac.count+2))
    let file = String(lines[4].dropFirst(pc.count+2))
    guard smb.lowercased().hasPrefix("smb://fileserver2/go/"),
          file == "file:" + smb.dropFirst(4), !smb.contains("?"), !smb.contains("#"),
          let url = URL(string: smb), let win = URL(string: file),
          url.absoluteString == smb, win.absoluteString == file else { return nil }
    let parts = smb.dropFirst("smb://fileserver2/".count).components(separatedBy:"/")
    for part in parts {
        guard let decoded = part.removingPercentEncoding, !decoded.isEmpty,
              ![".", ".."].contains(decoded),
              decoded.rangeOfCharacter(from: CharacterSet(charactersIn:"/\\").union(.controlCharacters)) == nil else {return nil}
    }
    guard let leaf = parts.last?.removingPercentEncoding,
          leaf.range(of: "^" + ids[0] + "[-_]0*" + ids[1] + "([^0-9].*)?$", options:.regularExpression) != nil else {return nil}
    let paragraph = NSMutableParagraphStyle()
    paragraph.alignment = .right
    paragraph.baseWritingDirection = .rightToLeft
    let result = NSMutableAttributedString()
    let normal = NSFont(name:"Arial",size:12) ?? NSFont.systemFont(ofSize:12)
    var refs = false
    for (n,line) in lines.enumerated() {
        var attrs:[NSAttributedString.Key:Any] = [.paragraphStyle:paragraph, .font:normal]
        if n > 0 { result.append(NSAttributedString(string:"\n",attributes:attrs)) }
        var text = line
        if n == 3 { text = mac; attrs[.link] = url }
        if n == 4 { text = pc; attrs[.link] = win }
        if n == 6 { attrs[.font] = NSFontManager.shared.convert(normal,toHaveTrait:.boldFontMask) }
        if line == "תמונות ורפרנסים:" { refs = true }
        else if refs && line.hasPrefix("http://go-srv:92/"), let ref = URL(string:line), ref.host == "go-srv" {
            text = "תמונה / רפרנס מהמשימה"; attrs[.link] = ref
        } else { refs = false }
        result.append(NSAttributedString(string:text,attributes:attrs))
    }
    let full = NSRange(location:0,length:result.length)
    guard let data = result.rtf(from:full,documentAttributes:[:]),
          let check = NSAttributedString(rtf:data,documentAttributes:nil), check.string == result.string else { return nil }
    for (label,target) in [(mac,url),(pc,win)] {
        let index = (result.string as NSString).range(of:label).location
        guard index != NSNotFound, check.attribute(.link, at:index,effectiveRange:nil) as? URL == target else { return nil }
    }
    return data
}

func markedTask(_ html:String, now:Int) -> String? {
    let regex = try! NSRegularExpression(pattern:#"data-go-draft="([0-9]{5,7}_[0-9]+):([0-9]{10})""#)
    let head = String(html.prefix(1024)) as NSString
    guard let match = regex.firstMatch(in:head as String,range:NSRange(location:0,length:head.length)),
          let timestamp = Int(head.substring(with:match.range(at:2))), (0...15).contains(now-timestamp) else { return nil }
    return head.substring(with:match.range(at:1))
}

func convertDraft() {
    let board = NSPasteboard.general
    let revision = board.changeCount
    guard board.types?.contains(.html) == true, board.types?.contains(.rtf) == false,
          let html = board.string(forType:.html),
          let id = markedTask(html, now:Int(Date().timeIntervalSince1970)),
          let plain = board.string(forType:.string), plain.utf8.count < 1_000_000,
          let data = makeDraft(plain,mission:id) else {return}
    let item = NSPasteboardItem()
    guard item.setData(data,forType:.rtf), item.setString(plain,forType:.string),
          board.changeCount == revision else {return}
    board.clearContents()
    if !board.writeObjects([item]) {board.setString(plain, forType:.string)}
}

if CommandLine.arguments.contains("--test") {
    let sample = String(decoding:FileHandle.standardInput.readDataToEndOfFile(),as:UTF8.self)
    precondition(makeDraft(sample,mission:"123456_2") != nil)
    precondition(makeDraft(sample,mission:"123456_3") == nil)
    precondition(makeDraft(sample.replacingOccurrences(of:"file://fileserver2",with:"file://example.org"),mission:"123456_2") == nil)
    let mark = #"data-go-draft="123456_2:1780000000""#
    precondition(markedTask(mark,now:1780000001) == "123456_2")
    precondition(markedTask(mark,now:1780000020) == nil)
    precondition(markedTask("",now:1780000000) == nil)
    print("OK: RTF, both destinations, task isolation, host, timestamp")
} else if CommandLine.arguments.contains("--once") {
    convertDraft()
} else {
    let workspace = NSWorkspace.shared
    var previous = workspace.frontmostApplication?.bundleIdentifier
    _ = workspace.notificationCenter.addObserver(forName:NSWorkspace.didActivateApplicationNotification,object:nil,queue:.main) { note in
        let current = (note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.bundleIdentifier
        defer { previous = current }
        if previous == "com.google.Chrome" && current == "com.apple.mail" { convertDraft() }
    }
    RunLoop.main.run()
}
