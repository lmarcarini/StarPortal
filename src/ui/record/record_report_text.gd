class_name RecordReportText
extends RefCounted
## The words of the record's REPORT key (M11-07): "Report · $340k" with what a report would pay
## now, or "Report" greyed with "Nothing new to report."; its hover lists each finding and what
## it pays ("Climate: $60k"). Translated with the TranslationServer so it stays static.
## Bible: docs/content/location-record.md section 6 (reports)

## Most lines the hover lists before "and N more".
const MAX_LINES: int = 12


## The key's text for [param lines].
static func key_text(lines: Array[ReportRules.Line]) -> String:
	var total: int = ReportRules.total_k(lines)
	if total <= 0:
		return _tr(&"RECORD_REPORT")
	return _tr(&"RECORD_REPORT_SUM").format({"amount": MoneyLabel.format_k(total)})


## The key's hover for [param lines]: each finding and its amount, or why there is nothing.
static func hover(lines: Array[ReportRules.Line]) -> String:
	if lines.is_empty():
		return _tr(&"RECORD_REPORT_NOTHING")
	var parts: PackedStringArray = [_tr(&"RECORD_REPORT_HEAD")]
	for index: int in mini(lines.size(), MAX_LINES):
		parts.append(line_text(lines[index]))
	if lines.size() > MAX_LINES:
		parts.append(_tr(&"RECORD_REPORT_MORE").format({"n": lines.size() - MAX_LINES}))
	return "\n".join(parts)


## "Climate: $60k" for [param line].
static func line_text(line: ReportRules.Line) -> String:
	var name: String = _tr(
		StringName("REPORT_FINDING_" + String(line.finding.price_key).to_upper())
	)
	return _tr(&"RECORD_REPORT_LINE").format(
		{"name": name, "amount": MoneyLabel.format_k(line.amount_k)}
	)


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
