extends Node2D
const SPEED = 155.0
const COLORS = [Color.SLATE_GRAY, Color.ORANGE, Color.CORAL, Color.CRIMSON, Color.HOT_PINK]
var players: Array[Dictionary] = []
var camera: Camera2D
var aim := Vector2.RIGHT
var dragging := false
func _ready():
	camera = Camera2D.new()
	add_child(camera)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 12
	for i in range(12):
		var p = Vector2(500,500) if i == 0 else Vector2(500,500)+Vector2.from_angle(i*TAU/11)*360
		var poly := PackedVector2Array()
		for j in range(64):
			poly.append(p+Vector2.from_angle(j*TAU/64)*55)
		players.append({"pos":p,"dir":Vector2.RIGHT.rotated(i),"land":[poly],"trail":PackedVector2Array(),"alive":true,"color":COLORS[i%5]})
func _input(event):
	if event is InputEventScreenTouch:
		dragging = event.pressed
		if dragging:
			aim = (event.position-get_viewport_rect().size/2).normalized()
	elif event is InputEventScreenDrag:
		aim = (event.position-get_viewport_rect().size/2).normalized()
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		aim = (event.position-get_viewport_rect().size/2).normalized()
func owns(p: Dictionary, pos: Vector2) -> bool:
	for poly in p.land:
		if Geometry2D.is_point_in_polygon(pos,poly):
			return true
	return false
func _physics_process(delta):
	var keys = Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	if keys.length()>0:
		aim=keys
	for i in range(players.size()):
		var p=players[i]
		if not p.alive:
			continue
		var old: Vector2=p.pos
		if i==0:
			p.dir=p.dir.lerp(aim,min(1.0,delta*12)).normalized()
		else:
			p.dir=p.dir.rotated(sin(Time.get_ticks_msec()*0.001+i)*delta*1.8)
		p.pos += p.dir*SPEED*delta
		if p.pos.x<20 or p.pos.x>980 or p.pos.y<20 or p.pos.y>980:
			p.dir=(Vector2(500,500)-p.pos).normalized()
			p.pos=p.pos.clamp(Vector2(20,20),Vector2(980,980))
		for j in range(players.size()):
			if j==i or not players[j].alive:
				continue
			var victim=players[j]
			for k in range(1,victim.trail.size()):
				if Geometry2D.segment_intersects_segment(old,p.pos,victim.trail[k-1],victim.trail[k])!=null:
					p.land.append_array(victim.land)
					if victim.trail.size()>2:
						var hull=Geometry2D.convex_hull(victim.trail)
						p.land.append(hull)
					victim.alive=false
					break
		if owns(p,p.pos):
			if p.trail.size()>2:
				var poly: PackedVector2Array=p.trail.duplicate()
				poly.append(p.pos)
				var hull=Geometry2D.convex_hull(poly)
				p.land.append(hull)
			p.trail=PackedVector2Array()
		else:
			if p.trail.is_empty():
				p.trail.append(old)
			if p.trail[-1].distance_to(p.pos)>3:
				p.trail.append(p.pos)
	camera.position=players[0].pos
	queue_redraw()
func _draw():
	draw_rect(Rect2(0,0,1000,1000),Color("#d9f7eb"))
	for p in players:
		if not p.alive:
			continue
		for poly in p.land:
			if poly.size()>2:
				draw_colored_polygon(poly,p.color)
				var outline: PackedVector2Array=poly.duplicate()
				outline.append(poly[0])
				draw_polyline(outline,p.color,2,true)
		if p.trail.size()>1:
			draw_polyline(p.trail,p.color,12,true)
		var pos: Vector2=p.pos
		draw_circle(pos+Vector2(3,5),17,Color(0,0,0,0.18),true,-1,true)
		draw_circle(pos,16,p.color,true,-1,true)
		draw_circle(pos+Vector2(-5,-4),3,Color.WHITE,true,-1,true)
		draw_circle(pos+Vector2(5,-4),3,Color.WHITE,true,-1,true)
