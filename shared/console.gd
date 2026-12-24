class_name Console
extends RefCounted
## Lines for whoever watches a server's terminal, in colour where that shows.
##
## print_rich() would write its colour codes into log files too, and would take
## a "[" in a player's name for markup.

enum { GREEN = 92, YELLOW = 93, RED = 91 }


static func say(line: String, color: int) -> void:
	print(paint(line, color) if in_color() else line)


static func paint(line: String, color: int) -> String:
	return "\u001b[%dm%s\u001b[0m" % [color, line]


## Only on a real terminal, and not for people who turned colour off
## (https://no-color.org).
static func in_color() -> bool:
	return OS.get_stdout_type() == OS.STD_HANDLE_CONSOLE and OS.get_environment("NO_COLOR") == ""


## Text somebody else sent, without the characters that would steer a terminal
## or turn the line around.
static func tidy(theirs: String) -> String:
	var out := ""
	for c in theirs:
		var u := c.unicode_at(0)
		if u >= 32 and not (u >= 127 and u < 160) and not (u >= 0x200B and u <= 0x200F) and not (u >= 0x2028 and u <= 0x202E) and not (u >= 0x2060 and u <= 0x206F):
			out += c
	return out
