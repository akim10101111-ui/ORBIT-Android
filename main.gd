extends Control
const C := 7
const R := 9
const CELL := 82.0
const GAP := 7.0
const COLORS := [Color("#ffd166"),Color("#ff8b5e"),Color("#ef5da8"),Color("#a78bfa"),Color("#59c3ff"),Color("#57d6a1"),Color("#f5f0d7")]
var grid := []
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

func _ready():
    for y in range(R):
        var row := []
        for x in range(C): row.append(0)
        grid.append(row)
    var cfg := ConfigFile.new()
    if cfg.load("user://merge_blast.cfg") == OK: best = int(cfg.get_value("stats","best",0))
    randomize()
    current_value = _roll()
    next_value = _roll()
    var title := Label.new()
    title.text = "MERGE BLAST"
    title.position = Vector2(30,28)
    title.size = Vector2(660,65)
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size",42)
    title.add_theme_color_override("font_color",Color("#fff5dd"))
    add_child(title)
    var restart := Button.new()
    restart.text = "↻"
    restart.position = Vector2(598,32)
    restart.size = Vector2(76,60)
    restart.pressed.connect(new_game)
    add_child(restart)
    var pause_btn := Button.new()
    pause_btn.text = "Ⅱ"
    pause_btn.position = Vector2(46,32)
    pause_btn.size = Vector2(76,60)
    pause_btn.pressed.connect(toggle_pause)
    add_child(pause_btn)
    var sub := Label.new()
    sub.text = "AIM  •  SHOOT  •  MERGE"
    sub.position = Vector2(30,90)
    sub.size = Vector2(660,28)
    sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    sub.add_theme_font_size_override("font_size",16)
    sub.add_theme_color_override("font_color",Color("#9fc8e8"))
    add_child(sub)

func _roll() -> int:
    var n := randi_range(0,99)
    return 2 if n < 66 else (4 if n < 91 else 8)

func _process(dt):
    pulse += dt
    toast_time = maxf(0.0,toast_time-dt)
    queue_redraw()

func _draw():
    var sf := minf(size.x/720.0,size.y/1280.0)
    var offset := Vector2((size.x-720*sf)/2,(size.y-1280*sf)/2)
    draw_set_transform(offset,0,Vector2(sf,sf))
    draw_rect(Rect2(0,0,720,1280),Color("#102b4c"))
    draw_circle(Vector2(620,260),220,Color("#17436a"))
    draw_circle(Vector2(30,820),240,Color("#15385b"))
    _rr(Rect2(48,155,300,112),Color("#1b456c"),22)
    _rr(Rect2(372,155,300,112),Color("#1b456c"),22)
    _txt("SCORE",Vector2(72,192),17,Color("#a8c9e2"),250)
    _txt(str(score),Vector2(72,243),38,Color.WHITE,250)
    _txt("BEST",Vector2(396,192),17,Color("#a8c9e2"),250)
    _txt(str(maxi(best,score)),Vector2(396,243),38,Color.WHITE,250)
    var bx := 43.0
    var by := 310.0
    var bw := C*CELL+(C-1)*GAP
    var bh := R*CELL+(R-1)*GAP
    _rr(Rect2(bx-13,by-13,bw+26,bh+26),Color("#d5a96c"),27)
    _rr(Rect2(bx-4,by-4,bw+8,bh+8),Color("#f5e5c9"),19)
    for y in range(R):
        for x in range(C):
            var p := Vector2(bx+x*(CELL+GAP),by+y*(CELL+GAP))
            _rr(Rect2(p.x,p.y,CELL,CELL),Color("#d9d4c8"),12)
            if grid[y][x] > 0: _block(p,grid[y][x],CELL)
    _txt("TAP A COLUMN TO FIRE",Vector2(70,1070),18,Color("#b9d8ed"),580)
    _rr(Rect2(250,1090,220,92),Color("#1b456c"),24)
    _txt("NEXT",Vector2(270,1120),14,Color("#a8c9e2"),70)
    _block(Vector2(355,1099),next_value,66)
    draw_circle(Vector2(360,1030),28+sin(pulse*3)*2,Color("#f8c56d"))
    _txt(str(current_value),Vector2(340,1038),19,Color("#243b50"),50)
    _txt("BEST STREAK  •  %d SHOTS"%shots,Vector2(70,1230),14,Color("#88b6d6"),580)
    if toast_time > 0:
        _rr(Rect2(150,280,420,58),Color("#fff1d8"),18)
        _txt(toast,Vector2(170,317),20,Color("#23415c"),380)
    if paused or game_over:
        draw_rect(Rect2(0,0,720,1280),Color(0.02,0.07,0.13,0.8))
        _rr(Rect2(75,470,570,300),Color("#f7edda"),34)
        _txt("GAME OVER" if game_over else "PAUSED",Vector2(120,555),42,Color("#18395b"),480)
        _txt("SCORE  %d"%score,Vector2(120,630),25,Color("#355a7b"),480)
        _txt("Tap ↻ to play again",Vector2(120,690),18,Color("#52708a"),480)
    draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func _rr(r:Rect2,c:Color,rad:float):
    draw_rect(Rect2(r.position.x+rad,r.position.y,r.size.x-2*rad,r.size.y),c)
    draw_rect(Rect2(r.position.x,r.position.y+rad,r.size.x,r.size.y-2*rad),c)
    draw_circle(r.position+Vector2(rad,rad),rad,c)
    draw_circle(r.position+Vector2(r.size.x-rad,rad),rad,c)
    draw_circle(r.position+Vector2(rad,r.size.y-rad),rad,c)
    draw_circle(r.position+r.size-Vector2(rad,rad),rad,c)

func _txt(t:String,p:Vector2,s:int,c:Color,m:float):
    draw_string(ThemeDB.fallback_font,p,t,HORIZONTAL_ALIGNMENT_LEFT,m,s,c)

func _block(p:Vector2,v:int,cell:float):
    var level := clampi(int(log(float(v))/log(2.0))-1,0,COLORS.size()-1)
    var c:Color = COLORS[level]
    _rr(Rect2(p.x+3,p.y+7,cell-6,cell-13),Color(0,0,0,0.2),13)
    _rr(Rect2(p.x+2,p.y+1,cell-4,cell-10),c,13)
    _rr(Rect2(p.x+9,p.y+7,cell-18,8),c.lightened(0.28),4)
    _txt(str(v),Vector2(p.x+8,p.y+cell*0.64),27 if v<1000 else 20,Color("#243b50"),cell-16)

func _gui_input(e):
    if e is InputEventScreenTouch and e.pressed: _tap(e.position)
    elif e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT: _tap(e.position)

func _tap(pos:Vector2):
    if paused or game_over: return
    var sf := minf(size.x/720.0,size.y/1280.0)
    var p := (pos-Vector2((size.x-720*sf)/2,(size.y-1280*sf)/2))/sf
    if p.y < 310 or p.y > 1070 or p.x < 35 or p.x > 685: return
    fire_column(clampi(int((p.x-43)/(CELL+GAP)),0,C-1))

func fire_column(col:int):
    var landing := -1
    for y in range(R-1,-1,-1):
        if grid[y][col]==0:
            landing=y
            break
    if landing<0:
        toast="COLUMN BLOCKED"
        toast_time=1.1
        _check_over()
        return
    grid[landing][col]=current_value
    shots+=1
    var group := _neighbors(landing,col,current_value)
    if group.size()>=2:
        var merged := current_value*(group.size()+1)
        for q in group: grid[q.y][q.x]=0
        grid[landing][col]=merged
        score+=merged*group.size()
        toast="MERGE x%d  +%d"%(group.size()+1,merged*group.size())
        if merged>=16:
            for yy in range(maxi(0,landing-1),mini(R,landing+2)):
                for xx in range(maxi(0,col-1),mini(C,col+2)):
                    if (yy!=landing or xx!=col) and grid[yy][xx]>0 and grid[yy][xx]<=merged/2:
                        score+=grid[yy][xx]*2
                        grid[yy][xx]=0
            toast="BLAST BONUS!"
    else:
        score+=current_value
        toast=""
    toast_time=1.0
    best=maxi(best,score)
    var cfg:=ConfigFile.new()
    cfg.set_value("stats","best",best)
    cfg.save("user://merge_blast.cfg")
    current_value=next_value
    next_value=_roll()
    _check_over()
    queue_redraw()

func _neighbors(y:int,x:int,v:int)->Array[Vector2i]:
    var out:Array[Vector2i]=[]
    var seen={}
    var todo:Array[Vector2i]=[Vector2i(x,y)]
    while not todo.is_empty():
        var p:Vector2i=todo.pop_front()
        for d in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
            var n:=p+d
            if n.x<0 or n.x>=C or n.y<0 or n.y>=R or seen.has(n) or grid[n.y][n.x]!=v: continue
            seen[n]=true
            out.append(n)
            todo.append(n)
    return out

func _check_over():
    for x in range(C):
        if grid[0][x]==0: return
    game_over=true

func new_game():
    for y in range(R):
        for x in range(C): grid[y][x]=0
    score=0
    shots=0
    game_over=false
    paused=false
    current_value=_roll()
    next_value=_roll()
    queue_redraw()

func toggle_pause():
    paused=not paused
    queue_redraw()
