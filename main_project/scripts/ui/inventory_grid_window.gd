extends Control
## Full scroll extent, bounded classic cells. Keep two spare rows on either
## side for focus navigation, plus one for a partially visible row.
const ROW_HEIGHT := 19
const PAGE_ROWS := 8
const BUFFER := 2
const WINDOW_ROWS := PAGE_ROWS + 2*BUFFER + 1

var _skin: RefCounted
var _pane: Dictionary
var _key: String
var _entries: Array
var _rows: int
var _generation: int
var _first := -1
var _cells := {}
var _pending := false

func bind(skin: RefCounted, scroll: ScrollContainer, pane: Dictionary, key: String, entries: Array, top: int) -> void:
	_skin = skin
	_pane = pane
	_key = key
	_entries = entries
	_rows = ceili(entries.size()/2.0)
	_generation = skin.view._generation
	custom_minimum_size = Vector2(50,ROW_HEIGHT*_rows)
	_fill(top)
	# A selected item can be outside the visible page on a full repaint.
	var selected: Dictionary = skin.view.selection
	if selected.get("inventory") == pane.inventory and selected.get("generation") != _generation:
		for record: Dictionary in entries:
			if record.id == selected.id:
				skin.view.selection = skin.view._capture(record,pane)
				break
	scroll.get_v_scroll_bar().value_changed.connect(_scrolled)

func _scrolled(_value: float) -> void:
	# Thumb drags can cross several pages before one draw. Bind just the
	# final range, after the scroll container has applied its new offset.
	if _pending: return
	_pending = true
	_apply_scroll.call_deferred()

func _apply_scroll() -> void:
	_pending = false
	var view: RefCounted = _skin.view
	if not is_inside_tree() or view.shell == null or view._generation != _generation or not view.active(): return
	if not view.feedback.is_empty() or not view.quantity_draft.is_empty(): return
	_fill(get_parent().scroll_vertical)

func _fill(offset: int) -> void:
	var first := 2*clampi(offset/ROW_HEIGHT-BUFFER,0,_rows-WINDOW_ROWS)
	if first == _first: return
	var forward := first > _first
	_first = first
	var end := first+2*WINDOW_ROWS
	var spare := []
	for index: int in _cells.keys():
		if index >= first and index < end: continue
		var cell: Control = _cells[index]
		if index < _entries.size():
			_skin.view.buttons.erase(_skin.grid_key(_key,_entries[index]))
		_cells.erase(index)
		if cell.recycle():
			spare.append(cell)
		else:
			remove_child(cell)
			cell.queue_free()
	# Keep overlapping controls and their item captures. Child order also
	# defines Tab traversal when the player scrolls back toward the top.
	for index in range(first,end):
		if _cells.has(index): continue
		var reused: Control = spare.pop_back() if index < _entries.size() else null
		var cell: Control = _skin.grid_cell(self,_pane,_key,_entries,index,reused)
		cell.position = Vector2(25*(index%2),ROW_HEIGHT*(index/2))
		cell.size = Vector2(25,ROW_HEIGHT)
		_cells[index] = cell
		move_child(cell,-1 if forward else index-first)
	for cell: Control in spare:
		remove_child(cell)
		cell.queue_free()
