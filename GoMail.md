# Shortkeys and Apple Mail

The standalone shortcut copies HTML and plain text. Apple Mail can discard the file URL on HTML paste. On macOS, GoMail converts a fresh, marked copy to RTF, using native link attributes for both destinations. The two labels are short. The Windows path remains available in plain text and in the HTML fallback when GoMail is absent.

GoMail has no send action, network requests, mailbox access or content logs. It checks for a new HTML marker when switching from Google Chrome to Apple Mail. Only matching copies up to 15 seconds old with a matching task ID and both validated server paths are converted. A manual run with --once processes the current copy once and exits. The marker is a format check, not proof of origin.

Build locally on macOS with Swift from the repository directory.

```sh
swiftc GoMail.swift -o GoMail
node sample.cjs | ./GoMail --test
```

Run ./GoMail in a terminal for the current session. Stop it with Control-C. Do not run multiple copies. Run Alt+S in the Chrome task window. Paste using Command-V in a rich text message. The recipient must have access to the share. Server and recipient filtering can still remove links.

The standalone JavaScript updates through the existing loader. The macOS converter is separate and does not self-update.
