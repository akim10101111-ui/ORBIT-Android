extends Control

const COLS := 7
const ROWS := 9
const CELL := 82.0
const GAP := 7.0
const BOARD_X := 43.0
const BOARD_Y := 300.0
const COLORS := [
    Color("#ffd166"), Color("#ff8b5e"), Color("#ef5da8"),
    Color("#a78bfa"), Color("#59c3ff"), Color("#57d6a1"),
    Color("#f5f0d7"), Color("#f7a8a8")
]

var grid: Array = []
var score := 0
var best := 0
var shots := 0
var current_value := 2
var next_value := 4
var paused := false
var game_over := false
var toast := ""
var toast_time := 0.0
var pulse := 0.0
var combo := 0

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_STOP
    _load_best()
    randomize()
    new_game()

func _load_best() -> void:
    var cfg := ConfigFile.new()
    if cfg.load("user://merge_blast.cfg") == OK:
        best = int(cfg.get_value("stats", "best", 0))

func _save_best() -> void:
    var cfg := ConfigFile.new()
    cfg.set_value("stats", "best", best)
    cfg.save("user://merge_blast.cfg")

func _roll() -> int:
    var n := randi_range(0, 99)
    if n < 66:
        return 2
    if n < 91:
        return 4
    return 8

func _process(delta: float) -> void:
    pulse += delta
    toast_time = maxf(0.0, toast_time - delta)
    queue_redraw()

func _draw() -> void:
    var scale_factor := minf(size.x / 720.0, size.y / 1280.0)
    var offset := Vector2((size.x - 720.0 * scale_factor) / 2.0, (size.y - 1280.0 * scale_factor) / 2.0)
    draw_set_transform(offset, 0.0, Vector2(scale_factor, scale_factor))

    draw_rect(Rect2(0, 0, 720, 1280), Color("#102b4c"))
    draw_circle(Vector2(620, 250), 230, Color("#17436a"))
    draw_circle(Vector2(25, 830), 245, Color("#15385b"))
    draw_circle(Vector2(680, 1180), 150, Color("#15385b"))

    _text("MERGE BLAST", Vector2(150, 72), 39, Color("#fff5dd"), 420, HORIZONTAL_ALIGNMENT_CENTER)
    _text("AIM  •  SHOOT  •  MERGE", Vector2(170, 112), 15, Color("#9fc8e8"), 380, HORIZONTAL_ALIGNMENT_CENTER)
    _button(Rect2(38, 35, 76, 62), "Ⅱ", false)
    _button(Rect2(606, 35, 76, 62), "↻", false)

    _panel(Rect2(48, 150, 300, 112), Color("#1b456c"), 22)
    _panel(Rect2(372, 150, 300, 112), Color("#1b456c"), 22)
    _text("SCORE", Vector2(72, 188), 16, Color("#a8c9e2"), 240)
    _text(str(score), Vector2(72, 239), 38, Color.WHITE, 245)
    _text("BEST", Vector2(396, 188), 16, Color("#a8c9e2"), 240)
    _text(str(maxi(best, score)), Vector2(396, 239), 38, Color.WHITE, 245)

    var board_w := COLS * CELL + (COLS - 1) * GAP
    var board_h := ROWS * CELL + (ROWS - 1) * GAP
    _panel(Rect2(BOARD_X - 13, BOARD_Y - 13, board_w + 26, board_h + 26), Color("#d5a96c"), 27)
    _panel(Rect2(BOARD_X - 4, BOARD_Y - 4, board_w + 8, board_h + 8), Color("#f5e5c9"), 19)

    for y in range(ROWS):
        for x in range(COLS):
            var cell_pos := Vector2(BOARD_X + x * (CELL + GAP), BOARD_Y + y * (CELL + GAP))
            _panel(Rect2(cell_pos.x, cell_pos.y, CELL, CELL), Color("#d9d4c8"), 12)
            if int(grid[y][x]) > 0:
                _draw_block(cell_pos, int(grid[y][x]), CELL)

    _text("TAP ANY COLUMN TO DROP", Vector2(70, 1085), 16, Color("#b9d8ed"), 580, HORIZONTAL_ALIGNMENT_CENTER)
    _panel(Rect2(250, 1110, 220, 100), Color("#1b456c"), 22)
    _text("NEXT", Vector2(270, 1143), 14, Color("#a8c9e2"), 65)
    _draw_block(Vector2(355, 1125), next_value, 66)
    draw_circle(Vector2(360, 1030), 27.0 + sin(pulse * 3.0) * 2.0, Color("#f8c56d"))
    _text(str(current_value), Vector2(330, 1037), 19, Color("#243b50"), 60, HORIZONTAL_ALIGNMENT_CENTER)
    _text("SHOTS  %d     •     BEST  %d" % [shots, best], Vector2(70, 1240), 14, Color("#88b6d6"), 580, HORIZONTAL_ALIGNMENT_CENTER)

    if toast_time > 0.0 and not toast.is_empty():
        _panel(Rect2(150, 270, 420, 54), Color("#fff1d8"), 17)
        _text(toast, Vector2(170, 305), 18, Color("#23415c"), 380, HORIZONTAL_ALIGNMENT_CENTER)

    if paused or game_over:
        draw_rect(Rect2(0, 0, 720, 1280), Color(0.02, 0.07, 0.13, 0.82))
        _panel(Rect2(70, 430, 580, 390), Color("#f7edda"), 32)
        _text("GAME OVER" if game_over else "PAUSED", Vector2(110, 520), 39, Color("#18395b"), 500, HORIZONTAL_ALIGNMENT_CENTER)
        _text("SCORE  " + str(score), Vector2(120, 600), 25, Color("#355a7b"), 480, HORIZONTAL_ALIGNMENT_CENTER)
        _text("BEST  " + str(best), Vector2(120, 646), 19, Color("#52708a"), 480, HORIZONTAL_ALIGNMENT_CENTER)
        _panel(Rect2(170, 690, 380, 76), Color("#f8c56d"), 22)
        _text("PLAY AGAIN" if game_over else "RESUME", Vector2(190, 738), 22, Color("#243b50"), 340, HORIZONTAL_ALIGNMENT_CENTER)

    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _panel(rect: Rect2, color: Color, radius: float) -> void:
    var r := minf(radius, minf(rect.size.x, rect.size.y) / 2.0)
    draw_rect(Rect2(rect.position.x + r, rect.position.y, rect.size.x - 2.0 * r, rect.size.y), color)
    draw_rect(Rect2(rect.position.x, rect.position.y + r, rect.size.x, rect.size.y - 2.0 * r), color)
    draw_circle(rect.position + Vector2(r, r), r, color)
    draw_circle(rect.position + Vector2(rect.size.x - r, r), r, color)
    draw_circle(rect.position + Vector2(r, rect.size.y - r), r, color)
    draw_circle(rect.position + rect.size - Vector2(r, r), r, color)

func _text(value: String, pos: Vector2, font_size: int, color: Color, width: float, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
    draw_string(ThemeDB.fallback_font, pos, value, alignment, width, font_size, color)

func _button(rect: Rect2, label: String, active: bool) -> void:
    _panel(rect, Color("#f8c56d") if active else Color("#1b456c"), 18)
    _text(label, rect.position + Vector2(0, 42), 30, Color("#243b50") if active else Color("#fff5dd"), rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)

func _draw_block(pos: Vector2, value: int, cell_size: float) -> void:
    var level := clampi(int(log(float(value)) / log(2.0)) - 1, 0, COLORS.size() - 1)
    var color: Color = COLORS[level]
    _panel(Rect2(pos.x + 3, pos.y + 7, cell_size - 6, cell_size - 13), Color(0, 0, 0, 0.20), 13)
    _panel(Rect2(pos.x + 2, pos.y + 1, cell_size - 4, cell_size - 10), color, 13)
    _panel(Rect2(pos.x + 9, pos.y + 7, cell_size - 18, 8), color.lightened(0.28), 4)
    var font_size := 27 if value < 1000 else 20
    _text(str(value), Vector2(pos.x + 5, pos.y + cell_size * 0.64), font_size, Color("#243b50"), cell_size - 10, HORIZONTAL_ALIGNMENT_CENTER)

func _gui_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch and event.pressed:
        _handle_tap(event.position)
    elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        _handle_tap(event.position)

func _handle_tap(screen_pos: Vector2) -> void:
    var scale_factor := minf(size.x / 720.0, size.y / 1280.0)
    var offset := Vector2((size.x - 720.0 * scale_factor) / 2.0, (size.y - 1280.0 * scale_factor) / 2.0)
    var p := (screen_pos - offset) / scale_factor

    if paused or game_over:
        if Rect2(150, 670, 420, 110).has_point(p):
            if game_over:
                new_game()
            else:
                paused = false
        queue_redraw()
        return

    if Rect2(25, 20, 105, 95).has_point(p):
        paused = true
        queue_redraw()
        return
    if Rect2(590, 20, 105, 95).has_point(p):
        new_game()
        return

    var board_width := COLS * CELL + (COLS - 1) * GAP
    var board_height := ROWS * CELL + (ROWS - 1) * GAP
    if p.x >= BOARD_X and p.x <= BOARD_X + board_width and p.y >= BOARD_Y and p.y <= BOARD_Y + board_height:
        var col := clampi(int((p.x - BOARD_X) / (CELL + GAP)), 0, COLS - 1)
        fire_column(col)

func fire_column(column: int) -> void:
    if paused or game_over:
        return

    var landing := -1
    for y in range(ROWS - 1, -1, -1):
        if int(grid[y][column]) == 0:
            landing = y
            break

    if landing < 0:
        toast = "COLUMN FULL — PICK ANOTHER"
        toast_time = 1.2
        _check_game_over()
        return

    grid[landing][column] = current_value
    shots += 1
    combo = 0
    var moving_value := current_value

    while true:
        var group := _collect_matching(landing, column, moving_value)
        if group.is_empty():
            break

        for cell in group:
            grid[cell.y][cell.x] = 0

        moving_value *= 2
        grid[landing][column] = moving_value
        combo += 1
        score += moving_value * (group.size() + 1)

        if moving_value >= 16:
            score += _blast_neighbors(landing, column, moving_value)

    if combo == 0:
        score += current_value
        toast = "+" + str(current_value)
    elif combo > 1:
        toast = "CHAIN x" + str(combo) + "!"
    else:
        toast = "MERGED TO " + str(moving_value)

    toast_time = 1.15
    if score > best:
        best = score
        _save_best()

    current_value = next_value
    next_value = _roll()
    _check_game_over()
    queue_redraw()

func _collect_matching(start_y: int, start_x: int, value: int) -> Array[Vector2i]:
    var found: Array[Vector2i] = []
    var visited := {}
    var queue: Array[Vector2i] = [Vector2i(start_x, start_y)]
    visited[Vector2i(start_x, start_y)] = true

    while not queue.is_empty():
        var point: Vector2i = queue.pop_front()
        for direction in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
            var neighbor: Vector2i = point + direction
            if neighbor.x < 0 or neighbor.x >= COLS or neighbor.y < 0 or neighbor.y >= ROWS:
                continue
            if visited.has(neighbor):
                continue
            if int(grid[neighbor.y][neighbor.x]) != value:
                continue
            visited[neighbor] = true
            found.append(neighbor)
            queue.append(neighbor)

    return found

func _blast_neighbors(center_y: int, center_x: int, power: int) -> int:
    var bonus := 0
    for y in range(maxi(0, center_y - 1), mini(ROWS, center_y + 2)):
        for x in range(maxi(0, center_x - 1), mini(COLS, center_x + 2)):
            if y == center_y and x == center_x:
                continue
            var value := int(grid[y][x])
            if value > 0 and value <= power / 2:
                bonus += value * 2
                grid[y][x] = 0
    return bonus

func _check_game_over() -> void:
    for x in range(COLS):
        if int(grid[0][x]) == 0:
            return
    game_over = true
    if score > best:
        best = score
        _save_best()

func new_game() -> void:
    grid.clear()
    for y in range(ROWS):
        var row: Array[int] = []
        for x in range(COLS):
            row.append(0)
        grid.append(row)

    score = 0
    shots = 0
    combo = 0
    paused = false
    game_over = false
    toast = "GOOD LUCK!"
    toast_time = 1.0
    current_value = _roll()
    next_value = _roll()
    queue_redraw()
