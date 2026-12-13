extends GdUnitTestSuite
## Which typographic marks each font can draw. monogram (body text) has only
## ASCII, so body strings keep "-", "...", "'" and "x"; Press Start 2P (titles)
## has ’ – … ×, so titles use them. A missing glyph shows as an empty box on the web.


func test_the_title_font_has_the_marks_titles_use() -> void:
	for c in ["’", "–", "…", "×"]:
		assert_bool(Style.DISPLAY.has_char(c.unicode_at(0))).override_failure_message(c).is_true()


func test_the_body_font_has_no_curly_marks_so_body_text_stays_ascii() -> void:
	for c in ["’", "–", "…", "×"]:
		assert_bool(Style.BODY.has_char(c.unicode_at(0))).override_failure_message(c).is_false()
