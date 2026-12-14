extends VBoxContainer

const HabitAlbum := preload("res://scripts/idle_game/idle_resident_habit_album.gd")
const Staff := preload("res://scripts/idle_game/idle_venue_staff.gd")
const Facades := preload("res://scripts/idle_game/idle_facility_exteriors.gd")
const ClockStar := preload("res://scripts/idle_game/idle_black_clock_star.gd")
const CHAPTERS := ["내 장면", "주민 몸짓", "괴물·이웃", "마을·갑옷"]
const GoblinGroup := preload("res://scripts/idle_game/idle_goblin_group.gd")
const CHICKEN_SHEET := "res://assets/candidates/v2_encounter_models/goblin_chicken.png"
const CHICKEN_CELL := 320
const CHICKEN_FRAMES := 8
const ENCOUNTERS := {
	"X18": ["고블린 넷", "아침엔 숲길과 강변에서,\n낮엔 버섯 곁에서 만나요."],
	"X27": ["아노코", "큰 토벌에 실패하면 연기로 신호를 보내요. 마을에서는 집게를 타고 입구로 돌아와요."],
	"X22": ["기치기치 벌레", "풀숲에 숨어요. 표를 받고 벌레를 쫓거나 발자국을 찾아요."],
	"X15": ["데카츠요", "저녁 숲에 나타나요. 몸을 두른 노란 털이 눈에 띄어요."],
	"X16": ["가면 키메라", "낮의 숲 공터에서 붉은 가면을 눈여겨보세요."],
	"X20": ["카부토무시", "아침에 바위틈을 살펴보세요. 이 마을에는 작은 모습으로 나타나요."],
	"X21": ["산할머니", "해가 기울 때 숲 안쪽에서 잠시 마주쳐요."],
	"X17": ["오데", "버섯을 찾는 손님이에요. 몸집이 크다고 모두 토벌 대상은 아니에요."],
	"X19": ["노란 별 셋", "저녁에 동쪽 초원에 나란히 나타나요."],
	"X23": ["켄다마 아저씨", "낮에 초원으로 가면 주민들과 함께 공연을 구경할 수 있어요."],
	"X24": ["꿈속 코끼리", "밤의 숲길에 잠깐 나타났다가 사라져요."],
	"X13": ["이끼바위 · 게임 전용", "토벌장에서 ‘토벌 상대 찾기’를 누르면 연습 중에 만날 수 있어요."],
	"V30": ["들짐승 · 게임 전용", "토벌장에서 ‘토벌 상대 찾기’를 눌러 연습할 때만 나타나요."],
}

var page := 0
var book := preload("res://scripts/idle_game/idle_memory_album.gd").new()
var _pages := VBoxContainer.new()
var ticket := Button.new()
var goblin_watch: Button
var goblin_chicken: Button
var _goblin_preview: GoblinGroup
var _chicken_preview: AnimatedSprite2D
var close_button := Button.new()
var _tabs := HBoxContainer.new()
var _entries := HabitAlbum.new()
var _world: Node


func setup(world: Node, scroll: ScrollContainer, album: Label) -> void:
	_world = world
	add_theme_constant_override("separation", 10)
	add_child(_tabs)
	var group := ButtonGroup.new()
	for i in CHAPTERS.size():
		var tab := Button.new()
		tab.text = CHAPTERS[i]
		tab.add_theme_font_size_override("font_size", 15)
		tab.size_flags_horizontal = SIZE_EXPAND_FILL
		tab.toggle_mode = true
		tab.button_group = group
		tab.pressed.connect(select.bind(i))
		_tabs.add_child(tab)
	close_button.text = "닫기"
	close_button.tooltip_text = "앨범 닫기"
	close_button.add_theme_font_size_override("font_size", 14)
	close_button.custom_minimum_size = Vector2(50, 32)
	close_button.pressed.connect(world.album_panel.hide)
	_tabs.add_child(close_button)
	add_child(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.get_v_scroll_bar().value_changed.connect(_sync_goblin_playback.unbind(1))
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(370, 420)
	_pages.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(_pages)
	_pages.add_child(book)
	book.setup(world)
	_pages.add_child(album)
	album.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	album.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(_entries)
	_entries.size_flags_horizontal = SIZE_EXPAND_FILL
	_entries.add_theme_constant_override("separation", 10)
	ticket.text = "아노코 토벌 의뢰"
	ticket.custom_minimum_size.y = 38
	ticket.pressed.connect(world._request_anoko)
	add_child(ticket)
	select(0)


func select(index: int) -> void:
	page = index
	_tabs.get_child(index).button_pressed = true
	_pages.visible = index == 0
	_world.album_contents.visible = index == 0
	if index == 0 and _world.album_panel.visible:
		book.refresh()
	_entries.visible = index != 0
	ticket.visible = index == 2
	if ticket.visible:
		ticket.text = "아노코 토벌 의뢰"
		_world._refresh_album()
	_entries.clear_rows()
	match index:
		1:
			_entries.show_cast(_world.roster_catalog)
		2:
			for id: String in ENCOUNTERS:
				var data: Array = ENCOUNTERS[id]
				_entry(data[0], data[1], _world.world_event_creatures.portrait(id), id == "X18")
			_entry("검은 유성", "밤에 치이카와의 집 안에서 자명종을 살펴보세요.", ClockStar.SHAPE)
			_entry("이야기 속 다른 존재들", "여기부터는 마을에서 만날 수 없어요. 작품 속에서 누구와 마주쳤는지 읽어 보세요.")
			_entry("날개 달린 키메라와 마녀", "16화에는 가면을 쓴 키메라와 날개 달린 키메라가 따로 나와요. 22화의 마녀는 친구들을 인형으로 바꿔요.")
			_entry("가위바위보 의태형과 벌레들", "의태형은 다른 모습으로 위장해요. 포켓에는 두 발로 걷는 벌레, 여섯 발 벌레와 뿔이 달린 벌레도 있어요.")
			_entry("큰 새와 개미귀신", "큰 새가 파자마 파티즈 멤버들을 데려가요. 개미귀신이 파 놓은 모래 구덩이에는 치이카와가 빠져요.")
			_entry("별 셋 레스토랑의 요리사", "레스토랑에서 만난 요리사와 노란 별 셋은 서로 다른 존재예요.")
			_entry("세이렌과 인어", "영화 속 섬에는 노래를 잘하는 세이렌과 함께 다니는 인어가 있어요.")
			_entry("그 밖의 낯선 만남", "스핑크스와 애벌레, 중지를 알리는 존재, 그물지방이나 두부, 생크림을 닮은 큰 생물도 있어요. 생김새로 설명한 이름도 섞여 있어요.")
		3:
			_entry("노동 담당 갑옷 씨", "나무 일감표를 골라요. 일을 마치고 돌아오면 보고를 확인하고 주머니를 건네요.", Staff.pose_texture(Staff.ASSETS.labor.ticket))
			_entry("세션을 접수할 때", "노동 담당이 파란 서류철을 들고 방향을 가리켜요. 실제 작업은 마을 일감과 따로 관리해요.", Staff.pose_texture(Staff.ASSETS.labor.point))
			_entry("포셰트 갑옷 씨", "분홍 가방을 멘 직원이 천막 아래 앉아 있어요. 손님에게 양손으로 잠옷을 펼쳐 보여줘요.", Staff.seated_texture("work"))
			_entry("로우의 라멘 갑옷 씨", "노란 갑옷에 흰 수건을 둘렀어요. 점주가 손님에게 그릇을 내고 시사가 일을 도와요.", Staff.pose_texture(Staff.ASSETS.ramen.work))
			_entry("치이카와의 집과 하치와레의 동굴", "둥근 집은 청록색 문과 작은 표지로, 동굴은 회색 바위와 낮은 턱으로 구별해요.")
			_entry("헌책방과 공부 자리", "나무 책장 앞에 펼친 책이 보여요. 집 앞에는 검정 공부를 할 수 있는 낮은 책상이 있어요.", Facades.FACADES.bookshop_v2[0])
			_entry("공동 그늘막과 들판", "간식 바구니를 놓고 둘이 간식을 나누는 모습을 보면 그늘막을 복원할 수 있어요. 방석은 맑은 낮에 하치와레가 가끔 찾아와요.")
			_entry("토벌장에서 돌아오는 길", "동쪽 흙길의 나무 표지에서 랏코 일행을 따라가 보세요. 토벌에 실패해도 마을 창구에 보고할 수 있어요.", Facades.FACADES.hunt[0])
	_world.album_scroll.scroll_vertical = 0


func _entry(title: String, note: String, portrait: Texture2D = null, quartet := false) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	if not quartet and portrait != null:
		var icon := TextureRect.new()
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		icon.texture = portrait
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(73, 74)
		row.add_child(icon)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = SIZE_EXPAND_FILL
	var title_label := Label.new()
	var note_label := Label.new()
	for heading in [true, false]:
		var label := title_label if heading else note_label
		label.text = title if heading else note
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override("font_size", 17 if heading else 15)
		label.add_theme_color_override("font_color", Color("#784a31") if heading else Color("#493d43"))
		copy.add_child(label)
	if quartet:
		_add_goblin_preview(row, copy, title_label, note_label)
		goblin_watch = Button.new()
		goblin_watch.text = "고블린 따라보기" if _world.map_mode == "full" else "전체 지도에서 관찰해요"
		goblin_watch.disabled = _world.save_read_only or _world.map_mode != "full"
		goblin_watch.custom_minimum_size.y = 32
		goblin_watch.pressed.connect(_world.request_goblin_observation)
		copy.add_child(goblin_watch)
	row.add_child(copy)
	if _entries.get_child_count() > 0:
		var rule := HSeparator.new()
		var line := StyleBoxLine.new()
		line.color = Color("#ebddc8")
		rule.add_theme_stylebox_override("separator", line)
		_entries.add_child(rule)
	_entries.add_child(row)


# Album-only frames are never registered as a field creature or event.
func _chicken_frames() -> SpriteFrames:
	var sheet: Texture2D
	if FileAccess.file_exists(CHICKEN_SHEET):
		var image := Image.new()
		if image.load_png_from_buffer(FileAccess.get_file_as_bytes(CHICKEN_SHEET)) != OK:
			return null
		image.generate_mipmaps()
		sheet = ImageTexture.create_from_image(image)
	elif ResourceLoader.exists(CHICKEN_SHEET):
		sheet = load(CHICKEN_SHEET) as Texture2D
	if sheet == null or sheet.get_size() != Vector2(CHICKEN_CELL * CHICKEN_FRAMES, CHICKEN_CELL):
		return null
	var frames := SpriteFrames.new()
	frames.set_animation_speed(&"default", 6.0)
	for i in CHICKEN_FRAMES:
		var tile := AtlasTexture.new()
		tile.atlas = sheet
		tile.region = Rect2(i * CHICKEN_CELL, 0, CHICKEN_CELL, CHICKEN_CELL)
		tile.filter_clip = true
		frames.add_frame(&"default", tile)
	return frames


func _add_goblin_preview(row: HBoxContainer, copy: VBoxContainer, title: Label, note: Label) -> void:
	var slot := Control.new()
	slot.custom_minimum_size = Vector2(154, 154)
	slot.size_flags_vertical = SIZE_SHRINK_CENTER
	slot.clip_contents = true
	row.add_child(slot)
	var zoom := slot.custom_minimum_size.x / GoblinGroup.CELL.x
	_goblin_preview = GoblinGroup.new()
	_goblin_preview.setup(zoom, 0.0, true)
	_goblin_preview.position = GoblinGroup.PIVOT * zoom
	slot.add_child(_goblin_preview)
	slot.visibility_changed.connect(_sync_goblin_playback)
	var chicken := _chicken_frames()
	if chicken != null:
		_chicken_preview = AnimatedSprite2D.new()
		_chicken_preview.sprite_frames = chicken
		_chicken_preview.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_chicken_preview.position = slot.custom_minimum_size * .5
		_chicken_preview.scale = slot.custom_minimum_size / CHICKEN_CELL
		_chicken_preview.hide()
		slot.add_child(_chicken_preview)
		goblin_chicken = Button.new()
		goblin_chicken.text = "치킨 보기"
		goblin_chicken.custom_minimum_size.y = 32
		goblin_chicken.pressed.connect(_toggle_goblin.bind(title, note))
		copy.add_child(goblin_chicken)
	_sync_goblin_playback()


func _toggle_goblin(title: Label, note: Label) -> void:
	var show_chicken := _goblin_preview.visible
	title.text = "치킨을 든 고블린" if show_chicken else ENCOUNTERS.X18[0]
	note.text = "한 손에 든 프라이드치킨을\n슬쩍 들어 보여요." if show_chicken else ENCOUNTERS.X18[1]
	goblin_chicken.text = "넷이 보기" if show_chicken else "치킨 보기"
	_goblin_preview.visible = not show_chicken
	_chicken_preview.visible = show_chicken
	_sync_goblin_playback()


func _sync_goblin_playback() -> void:
	if not is_instance_valid(_goblin_preview):
		return
	# This is the first entry. A ScrollContainer clips offscreen children without hiding them.
	var slot: Control = _goblin_preview.get_parent()
	var in_view: bool = slot.is_visible_in_tree() and _world.album_scroll.scroll_vertical < slot.position.y + slot.custom_minimum_size.y
	for member in _goblin_preview.members:
		if in_view and _goblin_preview.visible:
			member.play()
		else:
			member.pause()
	if is_instance_valid(_chicken_preview):
		if in_view and _chicken_preview.visible:
			_chicken_preview.play()
		else:
			_chicken_preview.pause()
