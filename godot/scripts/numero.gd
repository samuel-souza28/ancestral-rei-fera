extends RefCounted
# 12345 -> "12.345"
static func n(v: int) -> String:
	var s := str(v)
	var r := ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0:
			r += "."
		r += s[i]
	return r
