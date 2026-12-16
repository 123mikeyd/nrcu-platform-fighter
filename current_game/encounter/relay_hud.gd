extends Control
const DARK:=Color("091723f0")
const MINT:=Color("86f5db")
const GOLD:=Color("ffca83")
const PAPER:=Color("fff3d9")
var arena
var font=ThemeDB.fallback_font
func advance():
    modulate.a=0
    show()
    create_tween().tween_property(self,"modulate:a",1,.22)
func _process(_dt):
    if visible:queue_redraw()
func card(x,y,w,h,c,r=12):
    var style=StyleBoxFlat.new()
    style.bg_color=c
    style.set_corner_radius_all(r)
    draw_style_box(style,Rect2(x,y,w,h))
func text(x,y,s,n,c):draw_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,n,c)
func _draw():
    if not is_instance_valid(arena.player_one):return
    for j in 2:
        var f=arena.fighters[j]
        var tint=GOLD if j==0 else MINT
        var tx=40 if j==0 else 975
        card(tx,621,265,71,DARK)
        card(tx+14,635,5,43,tint,2)
        text(tx+31,652,f.fighter_name,19,tint)
        text(tx+31,676,str(f.stocks)+(" STOCK" if f.stocks==1 else " STOCKS"),15,PAPER)
        text(tx+167,669,str(roundi(f.damage_percent))+"%",30,PAPER)
