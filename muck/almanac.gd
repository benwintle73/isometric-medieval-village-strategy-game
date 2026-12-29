class_name Almanac
## What day it is. The four seasons go round in 365 days, and the years run from 10,000 BC to now, quickly at first
const POINTS := [[0, -10000], [30, -2600], [65, 1066], [200, 1700], [440, 1850], [700, 1980]]      # years played: year. The ages change at these, and once more at 840, which is 2050
const MONTHS := [["January", 31], ["February", 28], ["March", 31], ["April", 30], ["May", 31], ["June", 30], ["July", 31], ["August", 31], ["September", 30], ["October", 31], ["November", 30], ["December", 31]]
## Minus for BC. There was no year nought
static func year(time: float) -> int:
	var y := time * D.AGE; var o := POINTS[-1][1] + (y - POINTS[-1][0]) * 0.5
	for i in POINTS.size() - 1:
		var a: Array = POINTS[i]; var b: Array = POINTS[i + 1]
		if y < b[0]: o = lerpf(a[1], b[1], (y - a[0]) / float(b[0] - a[0])); break
	return floori(o) if floori(o) != 0 else 1
static func said(y: int) -> String:
	var n := str(absi(y)); if n.length() > 4: n = n.substr(0, n.length() - 3) + "," + n.right(3)
	return n + (" BC" if y < 0 else " AD")
static func when(time: float) -> String: return said(year(time))
## Day of the year, 0 to 364. Spring starts on the first of March
static func day(time: float) -> int: return (59 + int(fposmod(time / D.YEAR, 1.0) * 365.0)) % 365
static func date(time: float) -> Array:      # [day of the month, month from 0]
	var d := day(time); var m := 0
	while d >= MONTHS[m][1]: d -= MONTHS[m][1]; m += 1
	return [d + 1, m]
static func short(time: float) -> String: var d := date(time); return "%d %s" % [d[0], MONTHS[d[1]][0].left(3)]
