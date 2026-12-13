const r=require('./brief_completion_script').build({text:'מספר משימה: 123456_2\nעברית 😀',targets:['smb://fileserver2/go/2026/test/123456/123456-2%20%D7%90'],images:['http://go-srv:92/YTBWA/ref.jpg'],csv:''})
process.stdout.write(r.plain)
