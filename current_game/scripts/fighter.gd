class_name Fighter
extends CharacterBody3D


var costume_id := "01"

const CombatMathScript = preload("res://scripts/combat_math.gd")
const ProjectileScript = preload("res://scripts/projectile.gd")
const GooProjectileScript = preload("res://scripts/goo_projectile.gd")
const BotScript = preload("res://scripts/bot_controller.gd")
const SsbHitFeelScript = preload("res://scripts/ssb_hit_feel.gd")
const SsbClankScript = preload("res://scripts/ssb_clank.gd")
var revival
var ggb_combat
var ggb_basics
var ggb_air  # GGB aerials (neutral spin / up bump / down stinger)

func is_revival_protected() -> bool:
    return revival != null and revival.protected()

func is_ledge_intangible() -> bool:
    return ledge_grab != null and ledge_grab.is_intangible()

func _begin_revival() -> void:
    if revival == null:
        revival = preload("res://scripts/return_to_sender.gd").new()
        revival.name = "ReturnToSender"
        add_child(revival)
    revival.begin(self)
var burn
var don_fireball
var don_hurricane
var don_selected_kit
var doge_flame
var don_reflect
var reaction_recovery
var humanoid_air_basic
var humanoid_air_side
var fitted_reaction
var tumble
var hit_feel # SSB64 hit feel (ssb_hit_feel.gd), created on first hit
var ledge_grab
var hit_source: Node
var last_damage_source: Node
var collateral_hit := false

func receive_hit_from(amount: float, direction: Vector3, push: float, source: Node, collateral := false) -> void:
    hit_source = source
    collateral_hit = collateral
    receive_hit(amount, direction, push)


func receive_contact_hit(amount: float, direction: Vector3, push: float, point: Vector3, region := "") -> void:
    if SsbClankScript.blocks(self, hit_source): hit_source = null; return # SSB clank: this swing was cancelled
    var accepted = controls_enabled and stocks > 0 and not shielding and not is_knockdown_protected() and not is_revival_protected() and not is_ledge_intangible() and amount > 0
    var role = region if region in ["head", "body"] else (fitted_reaction.classify(point) if fitted_reaction else "")
    receive_hit(amount, direction, push)
    if accepted and not counter_blocked_hit and fitted_reaction and controls_enabled and stocks > 0:
        fitted_reaction.begin(role, signf(direction.x))

func is_knockdown_protected() -> bool:
    return reaction_recovery != null and reaction_recovery.is_knockdown_protected()

func begin_uppercut_reaction() -> void:
    if reaction_recovery: reaction_recovery.begin_uppercut_reaction()

func apply_status_damage(amount: float) -> void:
    if is_revival_protected() or is_knockdown_protected(): return
    damage_percent = CombatMathScript.apply_damage(damage_percent, amount)
    state_changed.emit()

func apply_burn(caster: Node3D) -> bool:
    if is_revival_protected(): return false
    if not controls_enabled or stocks <= 0 or shielding or not is_instance_valid(caster) or not caster.controls_enabled or not caster.can_hit(self): return false
    if burn == null:
        burn = preload("res://scripts/burn_status.gd").new()
        add_child(burn)
    burn.refresh()
    return true

var witcheer_clip := ""
var witcheer_finished_pose := "" # Presentation-only owner of a natural grounded finish's residual cooldown.
var witcheer_elapsed := 0.0
var witcheer_facing := 1.0
var witcheer_struck := false
var witcheer_basic_targets: Array = []
var witcheer_moves: Dictionary = {}
var witcheer_clear := false
var witcheer_absorbing := false
var witcheer_air_started := false
var witcheer_boomerang: Node3D
var witcheer_style = preload("res://scripts/witcheer_style.gd").new()
const WITCHEER_BOOMERANG_RATE := 2.25
const WITCHEER_THROW_TAIL := .085
var witcheer_flourish = preload("res://scripts/witcheer_flourish.gd").new()

func witcheer_cane_out() -> bool:
    return is_instance_valid(witcheer_boomerang) and not witcheer_boomerang.is_queued_for_deletion()

func witcheer_cane_returned(_reason: String) -> void:
    witcheer_boomerang = null
    var visual = _visual_root.get_node_or_null("WitcheerVisual") if _visual_root else null
    if visual: visual.cane_away = false

func _latch_witcheer_inputs() -> void:
    if character_id not in ["witcheer", "doge_man", "ggb", "mephisto"] or control_type != "human" or not is_inside_tree(): return
    var held := read_controls(0)
    _attack_was_down = held.attack
    _special_was_down = held.special
    _jump_was_down = held.jump or held.up
    _down_was_down = held.down

func _start_witcheer(clip: String) -> void:
    witcheer_finished_pose = ""
    witcheer_absorbing = false
    witcheer_clip = clip
    witcheer_elapsed = 0
    witcheer_struck = false
    witcheer_basic_targets.clear()
    witcheer_facing = facing
    witcheer_air_started = not is_grounded()
    attack_cooldown = float(witcheer_moves[clip].duration)


    if clip == "CaneUpV002": attack_cooldown -= 12.0 / 24.0
    if clip == "Toss": attack_cooldown -= float(witcheer_moves.Toss.contact_time) * (1.0 - 1.0/3.0)
    if clip == "CaneBoomerang": attack_cooldown = float(witcheer_moves[clip].contact_time) / WITCHEER_BOOMERANG_RATE + WITCHEER_THROW_TAIL
    last_move = clip
    _update_move_visuals()

func _cancel_witcheer() -> void:
    if witcheer_style.stumble > 0 and _visual_root: _visual_root.rotation.z = 0
    witcheer_style.clear()
    witcheer_flourish.clear()
    witcheer_finished_pose = ""
    if _visual_root:
        var visual = _visual_root.get_node_or_null("WitcheerVisual")
        if visual and visual.accent: visual.accent.visible = false
        if visual and visual.cane and witcheer_clip in ["CaneNeutralV003", "CaneUpV002", "CaneDownPokeV002"]:
            visual.cane.visible = false
            visual.cane.transform = visual.cane_idle_transform
            visual.position.y = visual.FLOOR_OFFSET
    witcheer_clip = ""
    witcheer_elapsed = 0
    witcheer_struck = false
    witcheer_basic_targets.clear()
    witcheer_clear = false
    witcheer_absorbing = false

func absorb_witcheer_projectile(owner_fighter: Node3D, amount: float) -> bool:
    if character_id != "witcheer" or witcheer_clip != "Celebration" or not witcheer_absorbing: return false
    if shielding or not controls_enabled or stocks <= 0 or hitstun > 0 or freeze_remaining > 0 or magic_locked(): return false
    if not is_instance_valid(owner_fighter) or not owner_fighter.controls_enabled or not owner_fighter.can_hit(self): return false
    var move: Dictionary = witcheer_moves.Celebration
    if witcheer_elapsed < float(move.contact_time) or witcheer_elapsed >= float(move.active_end): return false
    witcheer_flourish.success_at = witcheer_elapsed
    damage_percent = maxf(0, damage_percent - maxf(0, amount))
    return true

func _drive_witcheer() -> void:
    if witcheer_clip.is_empty() or hitstun > 0 or freeze_remaining > 0 or magic_locked(): return
    facing = witcheer_facing
    if witcheer_style.name == "Vault":
        witcheer_style.drive(self)
    elif witcheer_clip == "AirSwim":
        # Quick lift on each downbeat, fading into a brief stall before gravity resumes.
        var lift := 1.0 - smoothstep(1.62, 1.96, witcheer_elapsed)
        velocity.x = facing * 1.1 * lift
        velocity.y = (2.85 + 1.35 * sin(TAU * 5.0 * witcheer_elapsed)) * lift
    else:
        velocity.x = move_toward(velocity.x, 0, 1.5)

func witcheer_source_time() -> float:
    if not witcheer_style.name.is_empty(): return witcheer_style.source(self)


    if witcheer_clip == "CaneUpV002":
        if witcheer_elapsed < 10.0 / 24.0: return witcheer_elapsed * (18.0 / 10.0)
        if witcheer_elapsed < 14.0 / 24.0: return 18.0 / 24.0 + (witcheer_elapsed - 10.0 / 24.0) * 2.0
        return witcheer_elapsed + 12.0 / 24.0
    if witcheer_clip == "CaneBoomerang": return witcheer_elapsed * WITCHEER_BOOMERANG_RATE
    if witcheer_clip != "Toss": return witcheer_elapsed
    var contact: float = witcheer_moves.Toss.contact_time
    var release := contact / 3.0
    # A false start, a hold, then the wrist snaps through on the same release tick.
    if witcheer_elapsed < release:
        var beat := witcheer_elapsed / release
        return contact * (.42 * smoothstep(0, .38, beat) + .58 * smoothstep(.59, 1, beat))
    return contact + witcheer_elapsed - release

func _tick_witcheer(delta: float) -> void:
    if witcheer_clip.is_empty(): return
    if hitstun > 0 or freeze_remaining > 0 or not controls_enabled or magic_locked():
        _cancel_witcheer()
        return
    var previous_source = witcheer_source_time()
    witcheer_elapsed += delta
    facing = witcheer_facing
    if not witcheer_style.name.is_empty():
        witcheer_style.tick(self, previous_source)
        return
    var move: Dictionary = witcheer_moves[witcheer_clip]
    if witcheer_clip == "CaneBoomerang":
        if not witcheer_struck and witcheer_source_time() + 0.000001 >= float(move.contact_time):
            witcheer_struck = true
            var thrower = _visual_root.get_node("WitcheerVisual")
            thrower.show_move("CaneNeutralV003", float(move.contact_time), facing)
            var flying = preload("res://scripts/witcheer_cane_boomerang.gd").new()
            flying.source = self
            flying.direction = facing
            get_parent().add_child(flying)
            var from: Vector3 = thrower.cane_world()
            flying.global_position = Vector3(from.x, maxf(from.y, global_position.y + 0.8), 0)
            flying.origin = flying.global_position
            witcheer_boomerang = flying
            thrower.cane_away = true
        if witcheer_elapsed >= float(move.contact_time) / WITCHEER_BOOMERANG_RATE + WITCHEER_THROW_TAIL:
            attack_cooldown = 0.0
            _cancel_witcheer()
        return
    if witcheer_clip in ["CaneNeutralV003", "CaneUpV002", "CaneDownPokeV002"]:
        if not is_grounded():
            _cancel_witcheer()
            return
        preload("res://scripts/witcheer_cane_contacts.gd").sample(self, previous_source, witcheer_source_time())
        if witcheer_source_time() >= float(move.duration):
            var finished_poke := witcheer_clip == "CaneDownPokeV002"
            var finished_clip := witcheer_clip
            _cancel_witcheer()
            if not finished_poke: witcheer_finished_pose = finished_clip
            if finished_poke:
                attack_cooldown = 0.0
                crouch_pose.finish_poke()
        return
    if witcheer_clip == "TurnaroundKick":
        preload("res://scripts/witcheer_basic_contacts.gd").sample(self,previous_source,witcheer_source_time())
        if witcheer_source_time() >= float(move.duration):
            facing = -witcheer_facing
            _cancel_witcheer()
            witcheer_finished_pose = "TurnaroundKick"
        return
    if witcheer_clip in ["NeutralHook","HighKick"]:
        if not is_grounded():
            _cancel_witcheer()
            return
        preload("res://scripts/witcheer_basic_contacts.gd").sample(self,previous_source,witcheer_source_time())
        if witcheer_source_time() >= float(move.duration):
            var finished_clip := witcheer_clip
            _cancel_witcheer()
            witcheer_finished_pose = finished_clip
        return
    if not witcheer_struck and witcheer_source_time() + 0.000001 >= float(move.contact_time):
        witcheer_struck = true

        var visual = _visual_root.get_node("WitcheerVisual")
        visual.show_move(witcheer_clip, float(move.contact_time), facing)
        if witcheer_clip == "Toss":
            var shot = preload("res://scripts/witcheer_card.gd").new()
            shot.source = self
            shot.direction = facing
            shot.color = Color(0.8,0.65,0.25)
            get_parent().add_child(shot)
            shot.global_position = visual.hand_world()
            shot.global_position.z = 0
        elif witcheer_clip != "Celebration":
            for target in get_tree().get_nodes_in_group("fighters"):
                if not can_hit(target): continue
                var offset: Vector3 = target.global_position - global_position
                var forward: float = offset.x * facing
                var reaches: bool = absf(offset.z) < 1.0 and forward > 0 and forward < 2.5 and absf(offset.y) < 1.5
                if witcheer_clip == "CaneSweep" and not witcheer_clear:
                    reaches = reaches and offset.y < 0.8 and offset.y > -0.6
                if witcheer_clear:
                    reaches = offset.length() < 2.2
                if witcheer_clip == "SpinRise":
                    reaches = absf(offset.x) < 1.5 and absf(offset.z) < 1 and offset.y > -0.8 and offset.y < 2.2
                if reaches:
                    var direction := Vector3(facing,0.35,0)
                    if witcheer_clear: direction = Vector3(signf(offset.x),0.5,0)
                    if witcheer_clip == "SpinRise": direction = Vector3(facing*0.2,1,0)
                    target.receive_hit_from(7.0 if witcheer_clear else float(move.damage),direction,5.0 if witcheer_clear else 3.8, self)
        attack_flash_time = 0
    if witcheer_source_time() >= float(move.duration):
        var finished_clip := witcheer_clip
        _cancel_witcheer()
        if finished_clip in ["Celebration", "Toss"]:
            witcheer_finished_pose = finished_clip

var teknium_magic
var teknium_specials
var caught_by
var air_doge
var turbofit_snapline
var grab_immunity := 0.0
var electrocution_presentation = preload("res://scripts/electrocution_presentation.gd").new()

func magic_locked() -> bool:
    return is_instance_valid(caught_by) or (teknium_magic != null and teknium_magic.phase != "idle")

func cancel_magic() -> void:
    if air_doge: air_doge.cancel()
    if turbofit_snapline: turbofit_snapline.cancel()
    if doge_counter: doge_counter.cancel()
    if teknium_specials: teknium_specials.cancel()
    if humanoid_air_basic: humanoid_air_basic.cancel()
    if humanoid_air_side: humanoid_air_side.cancel()
    if doge_air_drop: doge_air_drop.cancel()
    if fitted_reaction: fitted_reaction.clear()
    if reaction_recovery: reaction_recovery.clear()
    if mephisto_moves: mephisto_moves.cancel()
    electrocution_presentation.clear()
    if is_instance_valid(caught_by): caught_by.cancel()
    caught_by = null
    if teknium_magic: teknium_magic.cancel()

func _exit_tree() -> void:
    if teknium_specials: teknium_specials.clear()
    cancel_magic()


func cancel_for_clank() -> void:
    if not has_meta("ssb_rebound"): return
    cancel_magic()
    if ggb_combat: ggb_combat.cancel()
    if ggb_basics: ggb_basics.cancel()
    if ggb_air: ggb_air.cancel()
    _cancel_witcheer()
    _cancel_ice_attack()
    _cancel_turbofit_attack()
    _cancel_doge_attack()
    _clear_sound_orb()
    torpedo_phase = "idle"
    torpedo_time = 0
    tackle_active = 0.0
    tackle_targets.clear()
    swing_windup = 0.0
    charging = false
    charge_time = 0.0
    recovery_active = 0.0
    drop_committed = false
    _update_move_visuals()

func cancel_for_grab() -> void:
    if ggb_combat: ggb_combat.cancel()
    if ggb_basics: ggb_basics.cancel()
    if ggb_air: ggb_air.cancel()
    if doge_counter: doge_counter.cancel()
    clear_counter_hitstop()
    if teknium_specials: teknium_specials.cancel()
    if humanoid_air_basic: humanoid_air_basic.cancel()
    if humanoid_air_side: humanoid_air_side.cancel()
    if doge_air_drop: doge_air_drop.cancel()
    if fitted_reaction: fitted_reaction.clear()
    if reaction_recovery: reaction_recovery.clear()
    if mephisto_moves: mephisto_moves.cancel()
    _cancel_witcheer()
    _cancel_ice_attack()
    _cancel_turbofit_attack()
    _cancel_doge_attack()
    _clear_sound_orb()
    torpedo_phase = "idle"
    torpedo_time = 0
    tackle_active = 0
    tackle_targets.clear()
    swing_windup = 0
    swing_followthrough = 0
    charging = false
    charge_time = 0
    recovery_active = 0
    recovery_targets.clear()
    drop_committed = false
    attack_flash_time = 0
    shielding = false
    hitstun = 0
    last_move = ""

    if character_id == "ggb": _update_move_visuals(0, true)

signal state_changed
signal eliminated(fighter: Fighter)

@export var fighter_name := "Fighter"
@export var player_index := 1:
    set(value):
        player_index = value
        _clear_short_input()
@export var character_id := "teknium"
@export var team_id := -1
@export var input_device := -1:
    set(value):
        input_device = value
        _clear_short_input()
@export var control_type := "human":
    set(value):
        control_type = value
        _clear_short_input()
@export var bot_difficulty := "normal"
@export var body_color := Color(0.2, 0.9, 0.35)

var damage_percent := 0.0
var stocks := 3
var spawn_position := Vector3.ZERO
var facing := 1.0
var jumps_used := 0
var hitstun := 0.0
const FREEZE_DURATION := 1.0
const FREEZE_IMMUNITY := 1.0
const ICE_CAST_COOLDOWN := 1.6
var freeze_remaining := 0.0
var freeze_immunity := 0.0
var ice_cast_cooldown := 0.0
var _frozen_shell: MeshInstance3D

func apply_freeze(caster: Node3D) -> bool:
    if is_revival_protected(): return false
    if not controls_enabled or shielding or freeze_remaining > 0 or freeze_immunity > 0 or not is_instance_valid(caster) or not caster.can_hit(self):
        return false
    if ggb_combat: ggb_combat.cancel()
    if ggb_basics: ggb_basics.cancel()
    if ggb_air: ggb_air.cancel()
    if _visual_root:
        var rigid_reaction = _visual_root.get_node_or_null("GGBVisual")
        if rigid_reaction: rigid_reaction.freeze_reaction()
    cancel_magic()
    _cancel_witcheer()
    _cancel_ice_attack()
    _cancel_turbofit_attack()
    _cancel_doge_attack(true)
    _clear_sound_orb()
    torpedo_phase = "idle"
    torpedo_time = 0
    tackle_active = 0
    tackle_targets.clear()
    swing_windup = 0
    swing_followthrough = 0
    charging = false
    charge_time = 0
    recovery_active = 0
    recovery_targets.clear()
    drop_committed = false
    attack_flash_time = 0
    attack_cooldown = 0
    last_move = ""
    shielding = false
    hitstun = 0
    velocity.x = 0
    velocity.y = minf(velocity.y, 0)
    freeze_remaining = FREEZE_DURATION
    _update_move_visuals()
    return true






const SLEEP_MIN := 0.4
const SLEEP_KNEE := 25.0
const SLEEP_SCALE := 0.137
const SLEEP_POWER := 0.55
const SLEEP_MAX := 7.0
const SLEEP_IMMUNITY := 1.5
var sleep_remaining := 0.0
var sleep_total := 0.0
var sleep_immunity := 0.0
var sleep_anchor_owner = null
var _sleep_fx: Node3D

static func sleep_duration_for(percent: float) -> float:
    var over := maxf(0.0, percent - SLEEP_KNEE)
    return clampf(SLEEP_MIN + SLEEP_SCALE * pow(over, SLEEP_POWER), SLEEP_MIN, SLEEP_MAX)

func can_sleep(caster: Node3D) -> bool:
    if is_revival_protected() or is_knockdown_protected(): return false
    if not controls_enabled or stocks <= 0 or shielding or sleep_remaining > 0 or sleep_immunity > 0 or freeze_remaining > 0: return false
    if is_instance_valid(caught_by) or not is_instance_valid(caster) or not caster.can_hit(self): return false
    if doge_counter and doge_counter.phase != "idle": return false
    if mephisto_moves and mephisto_moves.girl_magic and mephisto_moves.girl_magic.protected_window(): return false
    return true

func apply_sleep(caster: Node3D, extra_hold := 0.0, anchor_owner = null) -> bool:
    if not can_sleep(caster): return false
    if ggb_combat: ggb_combat.cancel()
    if ggb_basics: ggb_basics.cancel()
    if ggb_air: ggb_air.cancel()
    cancel_magic()
    _cancel_witcheer()
    _cancel_ice_attack()
    _cancel_turbofit_attack()
    _cancel_doge_attack(true)
    _clear_sound_orb()
    if tumble: tumble.clear()
    if crouch_pose: crouch_pose.cancel()
    torpedo_phase = "idle"
    torpedo_time = 0
    tackle_active = 0
    tackle_targets.clear()
    swing_windup = 0
    swing_followthrough = 0
    charging = false
    charge_time = 0
    recovery_active = 0
    recovery_targets.clear()
    drop_committed = false
    attack_flash_time = 0
    attack_cooldown = 0
    last_move = ""
    shielding = false
    hitstun = 0
    velocity.x *= 0.15
    velocity.y = minf(velocity.y, 0)
    sleep_total = maxf(0.0, extra_hold) + sleep_duration_for(damage_percent)
    sleep_remaining = sleep_total
    sleep_anchor_owner = anchor_owner
    _update_sleep_visual()
    _update_move_visuals()
    state_changed.emit()
    return true

func _wake(grant_immunity := true) -> void:
    if sleep_total <= 0 and sleep_remaining <= 0 and sleep_anchor_owner == null:
        _update_sleep_visual()
        return
    sleep_remaining = 0
    sleep_total = 0
    sleep_anchor_owner = null
    if grant_immunity: sleep_immunity = SLEEP_IMMUNITY
    _update_sleep_visual()

func _clear_sleep() -> void:
    sleep_remaining = 0
    sleep_total = 0
    sleep_immunity = 0
    sleep_anchor_owner = null
    _update_sleep_visual()

func _tick_sleep(delta: float) -> void:
    sleep_immunity = maxf(0, sleep_immunity - delta)
    if sleep_remaining > 0:
        sleep_remaining = maxf(0, sleep_remaining - delta)
        if sleep_anchor_owner != null and (not is_instance_valid(sleep_anchor_owner) or not sleep_anchor_owner.holding(self)):
            sleep_anchor_owner = null
        if sleep_remaining == 0: _wake(true)
    _update_sleep_visual()

func _sleep_anchor() -> Variant:
    if sleep_anchor_owner == null or not is_instance_valid(sleep_anchor_owner): return null
    if not sleep_anchor_owner.holding(self): return null
    return sleep_anchor_owner.hold_anchor(self)

func _update_sleep_visual() -> void:
    var asleep := sleep_remaining > 0 and controls_enabled and stocks > 0
    if not asleep:
        if is_instance_valid(_sleep_fx): _sleep_fx.visible = false
        return
    if not is_instance_valid(_sleep_fx):
        _sleep_fx = preload("res://scripts/sleep_status_fx.gd").new()
        _sleep_fx.name = "SleepStatusFX"
        add_child(_sleep_fx)
    _sleep_fx.visible = true
    _sleep_fx.present(self)
    _ensure_doze_modifiers()



func _ensure_doze_modifiers() -> void:
    var visual_root := get_node_or_null("VisualRoot")
    if visual_root == null: return
    for sk in visual_root.find_children("*", "Skeleton3D", true, false):
        if sk.has_meta("sleep_doze") or "Companion" in str(visual_root.get_path_to(sk)): continue
        var doze = preload("res://scripts/sleep_doze_modifier.gd").new()
        doze.name = "SleepDoze"
        sk.add_child(doze)
        doze.setup(self)
        sk.set_meta("sleep_doze", doze)

func _thaw() -> void:
    _thaw_rigid_reaction()
    _resume_frozen_animation()
    freeze_remaining = 0
    freeze_immunity = FREEZE_IMMUNITY
    _update_freeze_visual()

func _clear_freeze() -> void:
    _thaw_rigid_reaction()
    if freeze_remaining > 0:
        _resume_frozen_animation()
    freeze_remaining = 0
    freeze_immunity = 0
    _update_freeze_visual()

func _thaw_rigid_reaction() -> void:
    if _visual_root:
        var rigid_reaction = _visual_root.get_node_or_null("GGBVisual")
        if rigid_reaction: rigid_reaction.thaw_reaction()

func _resume_frozen_animation() -> void:
    if _visual_root:
        for player in _visual_root.find_children("*", "AnimationPlayer", true, false):
            if not player.assigned_animation.is_empty():
                player.play()

func _update_freeze_visual() -> void:
    if freeze_remaining > 0 and _visual_root:
        for player in _visual_root.find_children("*", "AnimationPlayer", true, false):
            player.pause()
    if freeze_remaining <= 0 and _move_status and _move_status.text == "FROZEN":
        _move_status.text = ""
    if _frozen_shell:
        _frozen_shell.visible = freeze_remaining > 0
    if _move_status and freeze_remaining > 0:
        _move_status.text = "FROZEN"
        _move_status.modulate = Color(0.45, 0.9, 1.0)

func _tick_freeze(delta: float) -> void:
    ice_cast_cooldown = maxf(0, ice_cast_cooldown - delta)
    freeze_immunity = maxf(0, freeze_immunity - delta)
    if freeze_remaining > 0:
        freeze_remaining = maxf(0, freeze_remaining - delta)
        if freeze_remaining == 0:
            _thaw()

func _cast_ice_bolt(aim: Vector2) -> void:
    if ice_cast_cooldown > 0:
        return
    if absf(aim.x) > 0.1:
        facing = signf(aim.x)
    ice_cast_cooldown = ICE_CAST_COOLDOWN
    _start_ice_attack("IceCast", Vector3(facing, 0, 0))
    last_move = "FROST BOLT"
    _update_move_visuals()
var ice_attack_clip := ""
var ice_attack_elapsed := 0.0
var ice_attack_direction := Vector3.RIGHT
var ice_attack_facing := 1.0
var _ice_struck := false

func _start_ice_attack(clip: String, direction: Vector3) -> void:
    ice_attack_clip = clip
    ice_attack_elapsed = 0
    ice_attack_direction = direction
    ice_attack_facing = facing
    _ice_struck = false
    attack_cooldown = 0.55 if clip == "IceStrike" else 0.5
    attack_flash_time = 0
    if _attack_flash:
        _attack_flash.visible = false
    _update_move_visuals()

func _cancel_ice_attack() -> void:
    ice_attack_clip = ""
    ice_attack_elapsed = 0
    _ice_struck = false

func _tick_ice_attack(delta: float) -> void:
    if freeze_remaining > 0 or hitstun > 0 or not controls_enabled:
        _cancel_ice_attack()
        return
    if ice_attack_clip.is_empty():
        return
    ice_attack_elapsed += delta
    facing = ice_attack_facing
    var duration := 0.55 if ice_attack_clip == "IceStrike" else 0.5
    if not _ice_struck and ice_attack_elapsed + 0.000001 >= 0.2:
        _ice_struck = true
        if ice_attack_clip == "IceStrike":
            _directional_hit(8.0, 3.8, 2.5, ice_attack_direction, maxf(0, duration - ice_attack_elapsed))
        elif last_move == "FROST BOLT":
            var projectile = ProjectileScript.new()
            projectile.source = self
            projectile.direction = ice_attack_facing
            projectile.freeze_bolt = true
            projectile.color = Color(0.35, 0.85, 1.0)
            get_parent().add_child(projectile)
            projectile.global_position = global_position + Vector3(ice_attack_facing * 0.85, 1.5, 0)
        attack_flash_time = 0
        if _attack_flash:
            _attack_flash.visible = false
    if ice_attack_elapsed >= duration:
        _cancel_ice_attack()

var attack_cooldown := 0.0
var attack_flash_time := 0.0
var shielding := false
var last_move := ""
var turbo_stage = preload("res://scripts/turbofit_stage.gd").new()
var turbofit_attack_clip := ""
var turbofit_attack_elapsed := 0.0
var turbofit_attack_facing := 1.0
var turbofit_attack_timings: Dictionary = {}
var _turbofit_struck := false
const AIR_KICK_ACTIVE_START := 5.0 / 30.0 # Authored frame41 (clip begins36).
const AIR_KICK_ACTIVE_END := 6.0 / 30.0 # Peak forward extension, frame42.
const AIR_KICK_RADIUS := 0.22 # World units at the approved 1.25 visual scale.
var _air_kick_targets: Array = []
var _air_down_targets: Array = []
var doge_attack_timings: Dictionary = {}
var doge_goalkeeper_power := 0.0
var doge_goalkeeper_hold := 0.0
var doge_goalkeeper_source := 0.0
var _doge_goalkeeper_targets: Array = []
var doge_attack_clip := ""
var doge_attack_elapsed := 0.0
var doge_attack_facing := 1.0
var _doge_struck := false
var _doge_two_piece_event := 0
var doge_combo_reset_seconds := 0.45
var doge_combo_remaining := 0.0
var doge_combo_next := 1
var doge_tyson_followup := false
var doge_punch_buffered := false
var doge_buffer_branch := ""
var doge_counter
var doge_super_punch
var counter_hitstop := 0.0
var _counter_paused_players: Array = []

func begin_counter_hitstop(seconds: float) -> void:
    if counter_hitstop <= 0 and _visual_root:
        for player in _visual_root.find_children("*", "AnimationPlayer", true, false):
            _counter_paused_players.append([player,player.speed_scale])
            player.speed_scale = 0
    counter_hitstop = maxf(counter_hitstop,seconds)

func clear_counter_hitstop() -> void:
    counter_hitstop = 0
    if has_meta("ssb_hitlag"): remove_meta("ssb_hitlag")
    for pair in _counter_paused_players:
        if is_instance_valid(pair[0]): pair[0].speed_scale = pair[1]
    _counter_paused_players.clear()

var counter_blocked_hit := false
var doge_ground_rush
var doge_ground_basic
var doge_cape_attack
var doge_air_drop
var charging := false
var charge_time := 0.0
var recovery_spent := false
var recovery_active := 0.0
var recovery_targets: Array = []

const TORPEDO_LAUNCH_TIME := 0.4 # 20 source frames at ~2.1x.
const TORPEDO_TACKLE_TIME := 0.42
const TORPEDO_BRAKE_TIME := 0.18
const TORPEDO_LANDING_TIME := 0.6 # 36 source frames at 2.5x.
var torpedo_phase := "idle"
var torpedo_time := 0.0
var torpedo_facing := 1.0
var tackle_active := 0.0
var tackle_spent := false
var tackle_targets: Array = []
var drop_committed := false
var _ggb_impact_pending := false
var _ggb_dust: Node3D
var float_remaining := 1.2
var swing_windup := 0.0
var swing_followthrough := 0.0
var landing_lag := 0.0
var swing_direction := Vector3.RIGHT
const SOUND_ORB_DURATION := 0.55
const SOUND_ORB_RADIUS := 1.15
const SOUND_ORB_KNOCKBACK := 7.0
const WIND_DECAY := 4.0
var wind_push_x := 0.0
var sound_orb_time := 0.0
var _sound_orb_held := false
var _sound_orb_targets: Array = []
var _sound_orb_projectiles: Array = []
const MAX_CHARGE_TIME := 1.5
var controls_enabled := true:
    set(value):
        controls_enabled = value
        if not value and accepted_taunt: accepted_taunt.clear("disabled")
        _clear_short_input()
        if character_id in ["doge_man", "ggb", "mephisto"]: _latch_witcheer_inputs()
        if character_id == "ggb" and not value:
            if ggb_combat: ggb_combat.cancel()
            if ggb_basics: ggb_basics.cancel()
            if ggb_air: ggb_air.cancel()
            drop_committed = false
            _ggb_impact_pending = false
            _clear_ggb_dust()
            _update_move_visuals(0, true)
        if character_id == "witcheer":
            if not value: _cancel_witcheer()
            else: _latch_witcheer_inputs()
        if not value:
            if revival: revival.clear()
            clear_counter_hitstop()
            if teknium_specials: teknium_specials.clear()
            if tumble: tumble.clear()
            if character_id == "doge_man":
                charging = false
                charge_time = 0.0
                _cancel_doge_attack()
            if character_id == "turbofit" and _visual_root:
                var view = _visual_root.get_node_or_null("TurboFitVisual")
                if view:
                    view.cancel_power_chord()
                    view.sync_pose(true, Vector3.ZERO, false, false, "", Vector3.RIGHT, facing, 0)
            if character_id == "doge_man" and _visual_root:
                var view = _visual_root.get_node_or_null("DogeVisual")
                if view: view.cancel_up_special()
            if burn: burn.clear()
            if don_fireball: don_fireball.cancel()
            if doge_ground_rush: doge_ground_rush.cancel()
            cancel_magic()
            _head_slip_direction = 0
            _head_slip_grace = 0
            _floor_contacts_valid = false
var ready_settling := false
var _jump_was_down := false
var _attack_was_down := false
var _special_was_down := false
var _down_was_down := false
var _charge_store_held: Dictionary = {}
var _bot = BotScript.new()
var _ignored_platforms: Array = []
var _drop_platform: StaticBody3D
var _drop_time := 0.0
const HEAD_SLIP_SPEED := 1.8
var _head_slip_direction := 0.0


const HEAD_SLIP_GRACE_FRAMES := 6
var _head_slip_grace := 0
var _floor_contacts_valid := true


func is_grounded() -> bool:
    if revival and revival.phase == "waiting": return true
    if not _floor_contacts_valid or not is_on_floor():
        return false
    for i in get_slide_collision_count():
        var collision := get_slide_collision(i)
        for j in collision.get_collision_count():
            var body = collision.get_collider(j)
            if is_instance_valid(body) and not body.is_in_group("fighters") and collision.get_normal(j).dot(up_direction) >= cos(floor_max_angle):
                return true
    return false

# A teleport can end inside somebody. In the air each body then counts as the other's lift and both
# shoot about 20 m up. Only after a teleport, let the two pass through each other until they are
# clear or both standing. Ordinary jumps and falls never get here, so bodies stay solid.
const TELEPORT_STEP := 0.35   # nobody travels this far in one tick by moving
var _slid_to := Vector3.INF
var _overlapped: Array[Node3D] = []
func _teleported() -> bool:
    return _slid_to.is_finite() and global_position.distance_to(_slid_to) > TELEPORT_STEP

func _release_overlap() -> void:
    for i in range(_overlapped.size() - 1, -1, -1):
        var other := _overlapped[i]
        if is_instance_valid(other) and _sunk_into(other) and not (is_grounded() and other.is_grounded()): continue
        if is_instance_valid(other): remove_collision_exception_with(other)
        _overlapped.remove_at(i)
    for other in get_tree().get_nodes_in_group("fighters"):
        if other == self or other in _overlapped or not other is CharacterBody3D or not other.has_method("_teleported"): continue
        if not (_teleported() or other._teleported()) or (is_grounded() and other.is_grounded()): continue
        if _sunk_into(other) and not other in get_collision_exceptions():
            add_collision_exception_with(other)
            _overlapped.append(other)

func _sunk_into(other: Node3D) -> bool:
    var mine := _body_capsule(self)
    var theirs := _body_capsule(other)
    if mine == null or theirs == null: return false
    var a: CapsuleShape3D = mine.shape
    var b: CapsuleShape3D = theirs.shape
    var gap := theirs.global_position - mine.global_position
    var rise := maxf(0.0, absf(gap.y) - (a.height + b.height) * 0.5 + a.radius + b.radius)
    return Vector2(gap.x, rise).length() < a.radius + b.radius

static func _body_capsule(body: Node) -> CollisionShape3D:
    for child in body.get_children():
        if child is CollisionShape3D and child.shape is CapsuleShape3D: return child
    return null

func _apply_head_slip() -> void:
    if not _floor_contacts_valid or is_grounded() or velocity.y > 0:
        _head_slip_direction = 0
        _head_slip_grace = 0
        _head_slip_grace = 0
        return
    var support: Node3D
    for i in get_slide_collision_count():
        var collision := get_slide_collision(i)
        for j in collision.get_collision_count():
            var body = collision.get_collider(j)
            if is_instance_valid(body) and body.is_in_group("fighters") and collision.get_normal(j).y > 0.1 and global_position.y > body.global_position.y + 0.7:
                support = body
                break
    if not is_instance_valid(support):
        if _head_slip_direction != 0 and _head_slip_grace > 0:
            _head_slip_grace -= 1
            if absf(velocity.x) < HEAD_SLIP_SPEED:
                velocity.x = _head_slip_direction * HEAD_SLIP_SPEED
            return
        _head_slip_direction = 0
        _head_slip_grace = 0
        _head_slip_grace = 0
        return
    _head_slip_grace = HEAD_SLIP_GRACE_FRAMES
    if _head_slip_direction == 0:
        var offset := global_position.x - support.global_position.x

        _head_slip_direction = signf(offset) if absf(offset) > 0.01 else 1.0


    for i in get_slide_collision_count():
        var collision := get_slide_collision(i)
        for j in collision.get_collision_count():
            if collision.get_normal(j).x * _head_slip_direction < -0.7:
                _head_slip_direction *= -1
                break


    if absf(velocity.x) < HEAD_SLIP_SPEED:
        velocity.x = _head_slip_direction * HEAD_SLIP_SPEED

var mephisto_moves
var _active_collision_layer := 1
var _active_collision_mask := 3
var _visual_root: Node3D
var _shield_visual: MeshInstance3D
var _attack_flash: MeshInstance3D
var _move_status: Label3D
var _sound_orb_visual: Node3D



const BODY_PILL_DEFAULT := Vector2(0.55, 1.8)
const BODY_PILL := {"ggb": Vector2(0.55, 1.55), "bobo": Vector2(0.85, 2.6)}
const MOVE_SPEED := 8.5
var run_dash = preload("res://scripts/run_dash.gd").new() # double-tap to run
const GROUND_ACCELERATION := 65.0
const AIR_ACCELERATION := 32.0
const JUMP_SPEED := 10.5
const GRAVITY := 25.0
const MAX_FALL_SPEED := 18.0

var ssb_movement: Node

func get_hurtbox_shapes() -> Array:
    var pilot = get_node_or_null("BodyHurtboxes")
    if pilot:
        pilot.sync()
        return pilot.shapes
    return get_children()

var accepted_taunt
var summon_warmup

func play_presentation_taunt() -> bool:
    return accepted_taunt.begin() if accepted_taunt else false

func cancel_presentation_taunt(reason := "external") -> void:
    if accepted_taunt: accepted_taunt.clear(reason)

func _ready() -> void:
    accepted_taunt = preload("res://scripts/accepted_taunt.gd").new()
    accepted_taunt.setup(self)
    Input.joy_connection_changed.connect(_short_device_changed)
    tumble = preload("res://scripts/launch_tumble.gd").new()
    tumble.name = "LaunchTumble"
    add_child(tumble)
    ssb_movement = preload("res://scripts/ssb_movement.gd").new()
    if AIR_CUSHION_STYLE.has(character_id): _prepare_air_cushion()
    ssb_movement.name = "SSBMovement"
    add_child(ssb_movement)
    if character_id in preload("res://scripts/ledge_grab.gd").CONFIG:
        ledge_grab = preload("res://scripts/ledge_grab.gd").new()
        ledge_grab.name = "LedgeGrab"
    elif character_id in preload("res://scripts/procedural_ledge.gd").BODIES:
        ledge_grab = preload("res://scripts/procedural_ledge.gd").new()
        ledge_grab.name = "LedgeGrab"
    if character_id == "witcheer":
        witcheer_moves = JSON.parse_string(FileAccess.get_file_as_string("res://assets/witcheer/move_manifest.json")).moves
        witcheer_moves["CaneBoomerang"] = {"duration": 1.5, "contact_time": float(witcheer_moves.CaneNeutralV003.contact_time), "damage": 6}
    if character_id == "turbofit":
        turbofit_attack_timings = JSON.parse_string(FileAccess.get_file_as_string("res://assets/turbofit/new_motion_manifest.json")).attacks
    if character_id == "doge_man":
        var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/doge_man/attack_timing.json"))
        doge_attack_timings = manifest.attacks
        doge_combo_reset_seconds = float(manifest.combo_reset_seconds)
        doge_ground_rush = preload("res://scripts/doge_ground_rush.gd").new()
        doge_ground_rush.name = "DogeGroundRush"
        add_child(doge_ground_rush)
    collision_mask |= 2
    _active_collision_layer = collision_layer
    _active_collision_mask = collision_mask
    spawn_position = global_position
    if not is_in_group("fighters"):
        add_to_group("fighters")
    _build_visuals()
    if character_id == "don_piedro":
        don_fireball = preload("res://scripts/don_fireball.gd").new()
        don_fireball.name = "DonFireball"
        add_child(don_fireball)
        don_hurricane = preload("res://scripts/don_hurricane.gd").new()
        add_child(don_hurricane)
        don_selected_kit = preload("res://scripts/don_ring.gd").new()
        add_child(don_selected_kit)
        don_reflect = preload("res://scripts/don_reflect.gd").new()
        add_child(don_reflect)
    if ledge_grab: add_child(ledge_grab)
    if character_id in ["teknium", "turbofit"]:
        var presenter=preload("res://scripts/air_reaction_presenter.gd").new()
        presenter.name="AirReaction"
        add_child(presenter)
    if character_id == "doge_man":
        doge_super_punch = preload("res://scripts/doge_super_punch.gd").new()
        doge_super_punch.name = "DogeSuperPunch"
        add_child(doge_super_punch)
        doge_counter = preload("res://scripts/doge_counter.gd").new()
        doge_counter.name = "DogeCounter"
        add_child(doge_counter)
        doge_ground_basic = preload("res://scripts/doge_ground_basic.gd").new()
        doge_ground_basic.name = "DogeGroundBasic"
        add_child(doge_ground_basic)

        doge_cape_attack = preload("res://scripts/doge_bark_attack.gd").new()
        doge_cape_attack.name = "DogeBarkAttack"
        add_child(doge_cape_attack)
        doge_air_drop = preload("res://scripts/doge_air_drop.gd").new()
        doge_air_drop.name = "DogeAirDrop"
        add_child(doge_air_drop)
    if character_id in preload("res://scripts/humanoid_air_side.gd").VIEWS:
        humanoid_air_side = preload("res://scripts/humanoid_air_side.gd").new()
        humanoid_air_basic = preload("res://scripts/teknium_air_basic.gd").new() if character_id == "teknium" else preload("res://scripts/humanoid_air_basic.gd").new()
        if character_id == "mephisto":
            humanoid_air_side.free()
            humanoid_air_basic.free()
            humanoid_air_side = preload("res://scripts/mephisto_air_side.gd").new()
            humanoid_air_basic = preload("res://scripts/mephisto_air_basic.gd").new()
        humanoid_air_basic.name = "HumanoidAirBasic"
        add_child(humanoid_air_basic)
        humanoid_air_side.name = "HumanoidAirSide"
        add_child(humanoid_air_side)
    if character_id in ["doge_man", "ice_mage", "mephisto", "bobo"]:
        fitted_reaction = preload("res://scripts/doge_air_reaction_presenter.gd").new() if character_id == "doge_man" else preload("res://scripts/fitted_reaction.gd").new()
        fitted_reaction.name = "ApprovedFittedReaction"
        add_child(fitted_reaction)
    if character_id == "teknium":
        reaction_recovery = preload("res://scripts/teknium_recovery.gd").new()
        reaction_recovery.name = "ApprovedRecovery"
        add_child(reaction_recovery)
    if character_id == "doge_man":
        var doge_hurtboxes = preload("res://scripts/doge_body_hurtboxes.gd").new()
        doge_hurtboxes.name = "BodyHurtboxes"
        add_child(doge_hurtboxes)
        air_doge = preload("res://scripts/air_doge.gd").new()
        air_doge.name = "AirDoge"
        add_child(air_doge)
        doge_flame = preload("res://scripts/doge_flame.gd").new()
        doge_flame.name = "DogeFlame"
        don_selected_kit = doge_flame # Reuse the existing authored-move lifecycle hooks.
        add_child(doge_flame)
        preload("res://scripts/doge_hero.gd").new().install(self,_visual_root.get_node("DogeVisual"))
    if character_id == "turbofit":

        turbofit_snapline = preload("res://scripts/turbofit_snapline.gd").new()
        turbofit_snapline.name = "TurboFitSnapline"
        add_child(turbofit_snapline)
    if character_id in ["teknium", "turbofit"]:
        var hurtboxes = preload("res://scripts/body_hurtboxes.gd").new()
        hurtboxes.name = "BodyHurtboxes"
        add_child(hurtboxes)
    if character_id == "mephisto":
        mephisto_moves = preload("res://scripts/mephisto_moves.gd").new()
        mephisto_moves.name = "MephistoMoves"
        add_child(mephisto_moves)
        var paired_hurtboxes = preload("res://scripts/mephisto_paired_hurtboxes.gd").new()
        paired_hurtboxes.name = "BodyHurtboxes"
        add_child(paired_hurtboxes)
    if character_id == "don_piedro":
        var don_receivers = preload("res://scripts/don_vat_hurtboxes.gd").new()
        don_receivers.name = "BodyHurtboxes"
        add_child(don_receivers)
    if character_id in ["witcheer", "bobo", "ggb", "ice_mage"]:

        var fitted_hurtboxes = preload("res://scripts/fitted_body_hurtboxes.gd").new()
        fitted_hurtboxes.name = "BodyHurtboxes"
        add_child(fitted_hurtboxes)
    if character_id == "teknium":
        teknium_magic = preload("res://scripts/teknium_magic.gd").new()
        teknium_magic.name = "TekniumMagic"
        add_child(teknium_magic)
        teknium_specials = preload("res://scripts/teknium_specials.gd").new()
        teknium_specials.name = "TekniumSpecials"
        add_child(teknium_specials)
    if character_id == "witcheer":
        crouch_pose = preload("res://scripts/witcheer_crouch.gd").new()
        crouch_pose.name = "ApprovedCrouch"
        add_child(crouch_pose)
    preload("res://scripts/fighter_sound.gd").of(self)
    if character_id in ["teknium", "doge_man", "turbofit", "mephisto"]:
        crouch_pose = preload("res://scripts/mephisto_crouch.gd").new() if character_id == "mephisto" else preload("res://scripts/crouch_pose.gd").new()
        crouch_pose.name = "ApprovedCrouch"
        add_child(crouch_pose)

var crouch_pose
var state_coordinator = preload("res://scripts/state_coordinator.gd").new()

func coordinate_state():
    state_coordinator.reconcile(self)
    return state_coordinator


# A single, latest-wins command, not an auto-combo. Expire on both
# simulation and real time so tab suspension cannot play stale inputs.
const INTENT_MS := 120
# Each physical press gets its own slot. Even two taps between simulations
# must produce two takeoffs, never two impulses on one tick.
var _jump_presses: Array[int] = []
var _up_taps := 0
var _up_until := 0
var _intent := ""
var _intent_aim := Vector2.ZERO
var _intent_until := 0
var _intent_tick := 0
var _pending_short: Dictionary = {}
var _sample_short: Dictionary = {}
var _short_down: Dictionary = {}
var _short_suppressed: Dictionary = {}

func _short_action(event: InputEvent) -> String:
    if control_type != "human": return ""
    return preload("res://scripts/arcade_input.gd").action(event, player_index, input_device)

func _input(event: InputEvent) -> void:
    if accepted_taunt: accepted_taunt.event(event)
    var action := _short_action(event)
    if action.is_empty(): return
    if not event.pressed:
        if action == "special" and charging and _short_down.has(action) and not _short_suppressed.has(action) and _short_eligible(action):
            _pending_short["special_release"] = true
        _short_down.erase(action)
        _short_suppressed.erase(action)
    elif not event.is_echo() and not _short_down.has(action):

        _short_suppressed[action] = true

func _short_eligible(action: String) -> bool:
    if doge_super_punch and doge_super_punch.committed(): return false
    if not is_inside_tree() or get_tree().paused or not controls_enabled or stocks <= 0: return false

    if freeze_remaining > 0 or sleep_remaining > 0 or hitstun > 0 or (counter_hitstop > 0 and not has_meta("ssb_hitlag")) or magic_locked(): return false
    if (revival and revival.phase != "idle") or (tumble and tumble.active): return false
    if reaction_recovery and not reaction_recovery.knockdown_phase.is_empty(): return false
    if (doge_counter and doge_counter.phase != "idle") or (teknium_specials and teknium_specials.phase != "idle"): return false
    if action == "special" and character_id == "ggb" and drop_committed: return true

    if (landing_lag > 0 and not (ssb_movement and ssb_movement.owns_landing_lag())) or _torpedo_committed(): return false
    if action == "special" and not doge_attack_clip.is_empty(): return true


    if action in ["jump", "up", "left", "right", "down"]: return true

    if action == "attack" and character_id == "turbofit" and turbo_stage.chainable(): return true
    if action == "attack" and character_id == "witcheer" and witcheer_style.name in ["CaneJab", "DoubleTap"]: return true
    if action == "attack" and don_selected_kit and don_selected_kit.active and don_selected_kit.move == "neutral": return true

    var combo: bool = action == "attack" and ((doge_ground_basic and not doge_ground_basic.clip.is_empty()) or not doge_attack_clip.is_empty() or (reaction_recovery and reaction_recovery.lab_move in ["side_basic", "jab"]))
    return attack_cooldown <= 0 or combo or charging

func _unhandled_input(event: InputEvent) -> void:
    var action := _short_action(event)
    if action.is_empty() or event.is_echo() or not event.pressed: return
    if _short_down.has(action): return
    _short_down[action] = true


    if revival and revival.phase != "idle" and controls_enabled:
        _short_suppressed.erase(action)
        return
    if action == "jump" and not charging:
        if controls_enabled and stocks > 0 and not get_tree().paused:
            _short_suppressed.erase(action)
            _queue_jump()
        return
    if action in ["attack", "special"]:
        _up_taps = 0
        _intent = ""
        if controls_enabled and stocks > 0 and not get_tree().paused and not charging and not (ssb_movement and ssb_movement.owns_landing_lag()):
            if not _short_eligible(action):
                var keys := _read_raw_controls(0)
                _intent = action
                _intent_aim = Vector2(int(keys.right)-int(keys.left), int(keys.down)-int(keys.up))
                _intent_until = Time.get_ticks_msec() + INTENT_MS
                _intent_tick = Engine.get_physics_frames() + 7
                return
    if action == "up" and not _aim_only() and controls_enabled and stocks > 0 and not get_tree().paused and not charging:
        # Capture tap-up separately so a short press during landing recovery
        # survives. Directional attacks consume it before the jump queue.
        _short_suppressed.erase(action)
        _up_taps = mini(2, _up_taps + 1)
        _up_until = Time.get_ticks_msec() + 150
        return
    if not _short_eligible(action): return
    _short_suppressed.erase(action)
    if not _pending_short.has(action):
        var held := _read_raw_controls(0)
        _pending_short[action] = Vector2(int(held.right)-int(held.left), int(held.down)-int(held.up))

func _replay_intent() -> void:
    if _intent.is_empty(): return
    if Time.get_ticks_msec() > _intent_until or Engine.get_physics_frames() > _intent_tick or not controls_enabled or stocks <= 0 or charging:
        _intent = ""
        return
    if landing_lag > 0 or not _short_eligible(_intent) or coordinate_state().control_lane() != "input": return
    _sample_short[_intent] = _intent_aim
    _short_suppressed.erase(_intent)
    _intent = ""

func _aim_only() -> bool:
    return player_index == 1 and input_device < 0 and control_type == "human" and preload("res://scripts/arcade_input.gd").preset != 0

func _queue_jump() -> void:
    var now := Time.get_ticks_msec()
    while not _jump_presses.is_empty() and _jump_presses[0] < now: _jump_presses.pop_front()
    if _jump_presses.size() < 2: _jump_presses.append(now + 150)

func _clear_short_input() -> void:
    _jump_presses.clear()
    _up_taps = 0
    _intent = ""
    _pending_short.clear()
    _sample_short.clear()
    _short_down.clear()
    _short_suppressed.clear()
    if not is_inside_tree() or control_type != "human": return
    var held := _read_raw_controls(0)
    for action in ["attack", "special", "jump", "up"]:
        if held[action]:
            _short_suppressed[action] = true
            _short_down[action] = true

func _short_device_changed(device: int, _connected: bool) -> void:
    if device == input_device: _clear_short_input()

func _notification(what: int) -> void:
    if what in [NOTIFICATION_PAUSED, NOTIFICATION_UNPAUSED, MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT, MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN, MainLoop.NOTIFICATION_APPLICATION_PAUSED, MainLoop.NOTIFICATION_APPLICATION_RESUMED]:
        _clear_short_input()

func _physics_process(delta: float) -> void:
    if accepted_taunt and accepted_taunt.active and accepted_taunt.blocked(): accepted_taunt.clear("interrupted")
    if don_reflect: don_reflect.guard()
    if don_hurricane: don_hurricane.guard()
    if don_selected_kit: don_selected_kit.guard()


    if witcheer_clip in ["CaneNeutralV003", "CaneUpV002", "CaneDownPokeV002"] and (hitstun > 0 or freeze_remaining > 0 or magic_locked() or not controls_enabled or stocks <= 0 or (tumble and tumble.active)):
        _cancel_witcheer()
    if doge_super_punch: doge_super_punch.before_tick()
    _guard_held_sound_orb()
    if air_doge: air_doge.watchdog()
    if air_doge: air_doge.before_input(delta)
    if turbofit_snapline: turbofit_snapline.watchdog()
    if doge_cape_attack: doge_cape_attack.before_tick()
    if crouch_pose: crouch_pose.guard()
    _sample_short = _pending_short
    _pending_short = {}
    for action in _sample_short.keys():
        if not _short_eligible(action): _sample_short.erase(action)
    if ggb_combat: ggb_combat.before_tick()
    if ggb_basics: ggb_basics.before_tick()
    if ggb_air: ggb_air.before_tick()
    var revival_input: Dictionary = {}
    if revival and controls_enabled:


        if revival.phase != "idle": revival_input = read_controls(delta)
        if revival.tick(delta, revival_input): return
    if counter_hitstop > 0:

        if has_meta("ssb_hitlag"):
            for action in _sample_short.keys():
                if not _pending_short.has(action): _pending_short[action] = _sample_short[action]
        counter_hitstop = maxf(0,counter_hitstop-delta)
        if counter_hitstop <= 0: clear_counter_hitstop()
        return
    if ledge_grab and ledge_grab.tick(delta): return
    if tumble and tumble.tick(delta): return
    if doge_ground_basic: doge_ground_basic.before_tick()
    if humanoid_air_basic: humanoid_air_basic.before_tick()
    if humanoid_air_side: humanoid_air_side.before_tick()
    if doge_air_drop: doge_air_drop.before_tick()
    if reaction_recovery:
        reaction_recovery.before_tick(delta)

        if reaction_recovery.lab_move == "side_basic": _sample_short.clear()

        elif reaction_recovery.lab_move == "jab": _sample_short.erase("attack")
    if burn: burn.tick(delta)
    grab_immunity = maxf(0, grab_immunity - delta)
    _tick_freeze(delta)
    _tick_sleep(delta)
    landing_lag = maxf(0, landing_lag - delta)
    attack_cooldown = maxf(0.0, attack_cooldown - delta)
    attack_flash_time = maxf(0.0, attack_flash_time - delta)
    if _attack_flash:
        _attack_flash.visible = attack_flash_time > 0.0

    if coordinate_state().control_lane() == "disabled":
        if ready_settling:
            velocity.x = 0
            velocity.y = maxf(velocity.y - GRAVITY * delta, -MAX_FALL_SPEED)
            _update_platform_collisions(delta)
            move_and_slide()
            _floor_contacts_valid = true
            global_position.z = 0
        _clear_ggb_dust()
        drop_committed = false
        _clear_freeze()
        _clear_sleep()
        _cancel_witcheer()
        _cancel_ice_attack()
        _cancel_turbofit_attack()
        _cancel_doge_attack()
        _update_move_visuals()
        return

    if accepted_taunt and accepted_taunt.tick(delta): return
    _replay_intent()
    var input: Dictionary = revival_input if not revival_input.is_empty() else read_controls(delta)
    if don_selected_kit and don_selected_kit.has_method("filter_input"): input = don_selected_kit.filter_input(input)
    var left_down: bool = input.left
    var right_down: bool = input.right
    if not left_down and not right_down:
        left_down = _sample_short.has("left")
        right_down = _sample_short.has("right")
    run_dash.watch(left_down, right_down)
    var up_down: bool = input.up
    var down_down: bool = input.down
    var jump_down: bool = input.jump or (up_down and not _aim_only() and not _short_suppressed.has("up"))
    if control_type == "human" and not charging:
        while not _jump_presses.is_empty() and _jump_presses[0] < Time.get_ticks_msec(): _jump_presses.pop_front()
        # Touch and stick inputs can arrive as held states without a key event.
        if input.jump and not _jump_was_down and _jump_presses.is_empty(): _queue_jump()
    var attack_down: bool = input.attack
    var special_down: bool = input.special
    if _up_taps > 0:
        if _up_until >= Time.get_ticks_msec() and _intent.is_empty() and not (attack_down or special_down or _sample_short.has("attack") or _sample_short.has("special") or charging or input.jump or doge_attack_clip == "TysonTwoPiece"):
            if _jump_presses.is_empty():
                for i in _up_taps: _jump_presses.append(_up_until)
                _sample_short["up"] = Vector2.UP
        _up_taps = 0
    if don_selected_kit and don_selected_kit.active and don_selected_kit.move == "neutral":
        if _sample_short.has("attack") or (attack_down and not _attack_was_down): don_selected_kit.press_combo()
    if character_id == "turbofit" and _visual_root:
        _visual_root.get_node("TurboFitVisual").guitar_moves.tick_input(self, input)

    shielding = false
    if _shield_visual:
        _shield_visual.visible = shielding and hitstun <= 0.0

    if ssb_movement: ssb_movement.step(delta, input)
    else: velocity.y = maxf(velocity.y - GRAVITY * delta, -MAX_FALL_SPEED)
    if is_grounded() and velocity.y <= 0.0:
        reset_air_resources()

    if freeze_remaining <= 0 and character_id == "ggb" and jump_down and not is_grounded() and velocity.y < 0 and float_remaining > 0 and not drop_committed and not recovery_spent and hitstun <= 0:
        float_remaining = maxf(0, float_remaining - delta)
        velocity.y = maxf(velocity.y, -1.5)



    var decision = coordinate_state()
    var control_lane: String = decision.control_lane()
    if control_lane == "frozen":
        velocity.x = 0
    elif control_lane == "sleeping":
        var sleep_anchor = _sleep_anchor()
        if sleep_anchor != null:

            velocity = ((sleep_anchor - global_position) / maxf(delta, 0.001)).limit_length(9.0)
        else:
            velocity.x = move_toward(velocity.x, 0, GROUND_ACCELERATION * delta)
    elif control_lane == "caught":
        if caught_by.has_method("follow_caught"):
            caught_by.follow_caught(delta)
        elif not is_instance_valid(caught_by.actor) or not caught_by.actor.controls_enabled or caught_by.actor.freeze_remaining > 0:
            cancel_magic()
        else:
            var hold_anchor: Vector3 = caught_by.anchor()
            if global_position.distance_to(hold_anchor) > 0.8 or not caught_by.clear_path(global_position + Vector3.UP, hold_anchor + Vector3.UP, self):
                cancel_magic()
            else:
                velocity = ((hold_anchor - global_position) / maxf(delta, 0.001)).limit_length(3.0)
                _visual_root.position = Vector3(0, sin(caught_by.elapsed * 35.0) * 0.018, 0)
    elif control_lane == "casting":
        velocity.x = move_toward(velocity.x, 0, GROUND_ACCELERATION * delta)
    elif control_lane == "hitstun":
        run_dash.stop()
        SsbClankScript.rebound_step(self, delta) # SSB clank rebound slide friction (no-op otherwise)
        hitstun -= delta
        if hit_feel: hit_feel.flinch_step(delta)
    elif control_lane == "counter":
        velocity.x = 0
    elif control_lane == "special":
        shielding = false
        if ggb_combat and drop_committed and (_sample_short.has("special") or (special_down and not _special_was_down)):
            var return_aim: Vector2 = _sample_short.get("special",Vector2(0,1 if down_down else 0))
            if return_aim.y > .1: start_special(return_aim)
    else:
        var move_axis: float = decision.intent_axis(float(int(right_down) - int(left_down)))


        var tek_planted_kick := character_id == "teknium" and last_move == "LOW SWEEP" and attack_cooldown > 0.0 and is_grounded()
        if tek_planted_kick: move_axis = 0.0
        var aim := Vector2(move_axis, float(int(down_down) - int(up_down)))

        var attack_aim: Vector2 = _sample_short.get("attack", aim)
        var witcheer_turn_edge := character_id == "witcheer" and (_sample_short.has("attack") or (attack_down and not _attack_was_down)) and attack_aim.x * facing < -0.1 and absf(attack_aim.y) <= 0.1
        var acceleration := GROUND_ACCELERATION if is_grounded() else AIR_ACCELERATION
        if control_type == "human" and decision.movement_allowed() and not charging:
            if is_grounded():
                acceleration = 185.0 if velocity.x * move_axis < 0.0 else 130.0
            elif move_axis != 0.0:
                acceleration = 46.0
        velocity.x = move_toward(velocity.x, (move_axis * run_dash.speed(self, move_axis, MOVE_SPEED * ground_speed_multiplier()) if decision.movement_allowed() else 0.0), acceleration * delta)
        if absf(move_axis) > 0.1 and not charging and not _torpedo_committed() and not drop_committed and not witcheer_turn_edge and witcheer_clip != "TurnaroundKick":
            facing = signf(move_axis)
            if _visual_root:
                _visual_root.scale.x = facing

        if charging:
            var store_edge := false
            var store_jump := false
            for direction in ["left", "right", "up", "down", "jump"]:
                if (input[direction] and not _charge_store_held.get(direction, false)) or _sample_short.has(direction):
                    store_edge = true
                    if direction in ["up", "jump"]: store_jump = true
            if teknium_specials and store_edge:
                teknium_specials.store()
                if store_jump: try_jump()
            else:
                advance_charge(delta)
                if not special_down or _sample_short.has("special_release"):
                    release_special()
        elif not shielding and not (doge_ground_rush and doge_ground_rush.phase != "idle"):

            if down_down and not _down_was_down and not (attack_down or special_down or _sample_short.has("attack") or _sample_short.has("special")):
                try_drop_through()

            # Resolve same-tick chords even when the button arrived first.
            for cmd in _sample_short:
                if (cmd == "special" or cmd == "attack") and _sample_short[cmd] == Vector2.ZERO and aim != Vector2.ZERO:
                    _sample_short[cmd] = aim
            if _sample_short.has("attack") or (attack_down and not _attack_was_down):
                basic_attack(_sample_short.get("attack", aim), not is_grounded())
            elif _sample_short.has("special") or (special_down and not _special_was_down):
                start_special(_sample_short.get("special", aim))
            elif control_type == "human":
                # Up stays an aim modifier for attacks. A dedicated jump is
                # independent of held attack buttons and the attack queue.
                if _jump_presses.is_empty() and _intent.is_empty() and not attack_down and not special_down and doge_attack_clip != "TysonTwoPiece":
                    if not _aim_only() and (_sample_short.has("up") or (jump_down and not _jump_was_down)): _queue_jump()
                if not _jump_presses.is_empty() and landing_lag <= 0 and _short_eligible("jump"):
                    if try_jump() and not _jump_presses.is_empty(): _jump_presses.pop_front()
            elif jump_down and not _jump_was_down and not attack_down and not special_down:
                if input.jump or doge_attack_clip != "TysonTwoPiece": try_jump()

    for direction in ["left", "right", "up", "down", "jump"]:
        _charge_store_held[direction] = input[direction]
    _jump_was_down = jump_down
    _attack_was_down = attack_down
    _special_was_down = special_down
    _down_was_down = down_down

    _tick_character_move(delta)
    if doge_ground_rush: doge_ground_rush.tick(delta)
    if reaction_recovery: reaction_recovery.before_move(delta)
    if humanoid_air_basic: humanoid_air_basic.before_move()
    if humanoid_air_side: humanoid_air_side.before_move()
    if doge_air_drop: doge_air_drop.before_move()
    if doge_ground_basic: doge_ground_basic.before_move()
    if doge_cape_attack: doge_cape_attack.before_move()
    if doge_super_punch: doge_super_punch.before_move()
    if don_hurricane: don_hurricane.before_move(delta, input)
    if don_selected_kit: don_selected_kit.before_move()
    if don_reflect: don_reflect.before_move()
    if air_doge: air_doge.before_move(delta, input)
    if turbofit_snapline: turbofit_snapline.before_move(delta, float(int(right_down) - int(left_down)))
    if teknium_specials: teknium_specials.before_move(delta, input)
    _update_platform_collisions(delta)
    if ggb_combat: ggb_combat.before_move(delta)
    if not (ggb_combat and drop_committed): _apply_head_slip()
    _release_overlap()

    var wind_applied := wind_push_x
    velocity.x += wind_applied
    move_and_slide()
    _slid_to = global_position
    velocity.x -= wind_applied
    wind_push_x *= exp(-WIND_DECAY * delta)
    if absf(wind_push_x) < 0.02: wind_push_x = 0.0
    _floor_contacts_valid = true
    if is_grounded() and velocity.y <= 0.0:
        if doge_attack_clip in ["SupermanMoves2", "AirDownKarate"]:
            _cancel_doge_attack()
        if turbofit_attack_clip in ["AirSideKick", "AirDownKick"]:
            _cancel_turbofit_attack()
            attack_cooldown = 0.0
        if torpedo_phase in ["tackle", "fall"]:
            torpedo_phase = "landing"
            torpedo_time = TORPEDO_LANDING_TIME
            tackle_active = 0
            tackle_targets.clear()
            landing_lag = TORPEDO_LANDING_TIME
            attack_cooldown = maxf(attack_cooldown, TORPEDO_LANDING_TIME)
        reset_air_resources()
    if is_grounded() and velocity.y <= 0 and witcheer_clip in ["JumpPunch","AirSwim","SpinRise"]:
        _cancel_witcheer()
        attack_cooldown = 0
        landing_lag = maxf(landing_lag,0.12)
    _tick_witcheer(delta)
    _tick_recovery(delta)
    _update_move_visuals(delta)
    if air_doge: air_doge.after_move(delta)
    if turbofit_snapline: turbofit_snapline.after_move(delta)
    if ggb_basics: ggb_basics.tick(delta)
    if ggb_air: ggb_air.tick(delta)
    if ggb_combat: ggb_combat.tick(delta)


    _query_air_side_kick()
    _query_air_down_kick()
    _query_doge_superman()
    _query_doge_two_piece()
    _query_doge_air_karate()
    _query_doge_goalkeeper()
    if doge_ground_rush: doge_ground_rush.after_move()
    if teknium_magic: teknium_magic.tick(delta)
    if mephisto_moves: mephisto_moves.tick(delta)
    if reaction_recovery: reaction_recovery.after_tick(delta)
    if humanoid_air_basic: humanoid_air_basic.after_tick(delta)
    if don_hurricane: don_hurricane.after_tick(delta)
    if don_selected_kit: don_selected_kit.after_tick(delta)
    if don_reflect: don_reflect.tick()
    if humanoid_air_side: humanoid_air_side.after_tick(delta)
    if doge_air_drop: doge_air_drop.after_tick(delta)
    if doge_ground_basic: doge_ground_basic.after_tick(delta)
    if doge_cape_attack: doge_cape_attack.after_tick(delta)
    if teknium_specials: teknium_specials.after_move(delta)
    if doge_counter:
        doge_counter.tick(delta)
        doge_counter.present()
    if doge_super_punch: doge_super_punch.after_tick(delta)
    if witcheer_style.stumble > 0: witcheer_style.stagger(self,delta)
    if crouch_pose: crouch_pose.sync_receivers()
    global_position.z = 0.0
    if ledge_grab: ledge_grab.after_move()
    if preload("res://scripts/stage_bounds.gd").out(global_position):   # per-stage blast zone (defaults are the old -8 / 16 / 15)
        if not preload("res://scripts/ssb_presentation.gd").begin_ko(self): _handle_blast_zone()

func can_hit(target: Node) -> bool:
    if is_instance_valid(target) and target.has_method("is_revival_protected") and target.is_revival_protected(): return false
    if is_instance_valid(target) and target.has_method("is_ledge_intangible") and target.is_ledge_intangible(): return false
    if reaction_recovery and not reaction_recovery.knockdown_phase.is_empty(): return false
    if is_instance_valid(target) and target.has_method("is_knockdown_protected") and target.is_knockdown_protected(): return false
    return is_instance_valid(target) and target != self and target.is_in_group("fighters") and target.controls_enabled and (team_id < 0 or target.team_id < 0 or team_id != target.team_id)

var _don_cast_previous: Dictionary = {}
func read_controls(delta: float) -> Dictionary:
    var result = _read_raw_controls(delta)
    if don_fireball:


        var fresh := false
        var jump_cancel := false
        for k in ["left", "right", "up", "down", "jump"]:
            if result.get(k,false) and not _don_cast_previous.get(k,false):
                fresh = true
                if k in ["up","jump"]: jump_cancel = true
        _don_cast_previous = result.duplicate()
        if fresh:
            var cancelled := false
            if don_fireball.active and not don_fireball.released:
                don_fireball.cancel();cancelled = true
            if don_selected_kit.active and don_selected_kit.move == "beam" and don_selected_kit.elapsed < don_selected_kit.BEAM_START:
                don_selected_kit.cancel();cancelled = true


            if cancelled and jump_cancel: try_jump()
    if don_fireball: result = don_fireball.filter_controls(result)
    if humanoid_air_basic: result = humanoid_air_basic.filter_controls(result)
    if humanoid_air_side: result = humanoid_air_side.filter_controls(result)
    if doge_air_drop: result = doge_air_drop.filter_controls(result)
    return reaction_recovery.filter_controls(result) if reaction_recovery else result

func _read_raw_controls(delta: float) -> Dictionary:
    if control_type == "bot":
        return _bot.read(self, delta)
    var result := {"left": false, "right": false, "up": false, "down": false, "jump": false, "attack": false, "special": false, "shield": false}
    preload("res://scripts/arcade_input.gd").sample(result, player_index, input_device)
    for action in _short_suppressed:
        if action in ["attack", "special", "jump"]: result[action] = false

    var touch = get_node_or_null("/root/MobileTouch")
    if player_index == 1 and touch and touch.gameplay_enabled:
        var mobile: Dictionary = touch.controls()
        for key in mobile:
            result[key] = result[key] or mobile[key]
    return result

func cancel_touch_charge() -> void:
    if teknium_specials and charging:
        teknium_specials.store()
        return


    if not charging: return
    if doge_ground_rush and doge_ground_rush.phase == "charge": doge_ground_rush.cancel()
    if mephisto_moves and mephisto_moves.move in ["SmokeCharge", "EmberHold"]: mephisto_moves.cancel()
    if character_id == "turbofit" and _visual_root:
        var view = _visual_root.get_node_or_null("TurboFitVisual")
        if view: view.cancel_power_chord()
    charging = false
    charge_time = 0.0
    last_move = ""

func _update_platform_collisions(delta: float) -> void:
    _drop_time = maxf(0, _drop_time - delta)
    for platform in get_tree().get_nodes_in_group("pass_through_platforms"):
        if not platform is StaticBody3D:
            continue
        var top: float = platform.get_meta("top_y", platform.global_position.y)
        var ignore: bool = velocity.y > 0.05 or global_position.y < top - 0.06 or (platform == _drop_platform and _drop_time > 0)
        if ignore and platform not in _ignored_platforms:
            add_collision_exception_with(platform)
            _ignored_platforms.append(platform)
        elif not ignore and platform in _ignored_platforms:
            remove_collision_exception_with(platform)
            _ignored_platforms.erase(platform)

func try_drop_through() -> bool:
    if tumble and tumble.active: return false
    if reaction_recovery and not reaction_recovery.knockdown_phase.is_empty(): return false
    if doge_ground_rush and doge_ground_rush.phase != "idle": return false
    if magic_locked(): return false
    if freeze_remaining > 0 or sleep_remaining > 0:
        return false
    if not is_grounded() or drop_committed or attack_cooldown > 0 or charging or shielding:
        return false
    for i in get_slide_collision_count():
        var collision := get_slide_collision(i)
        var platform := collision.get_collider() as StaticBody3D
        if platform and platform.is_in_group("pass_through_platforms") and collision.get_normal().y > 0.6:
            var top: float = platform.get_meta("top_y", platform.global_position.y)
            var half_width: float = platform.get_meta("half_width", 0.0)
            if absf(global_position.y - top) < 0.15 and absf(global_position.x - platform.global_position.x) <= half_width + 0.5:
                _drop_platform = platform
                _drop_time = 0.3
                _floor_contacts_valid = false
                if crouch_pose: crouch_pose.cancel()
                velocity.y = -3.0
                _update_platform_collisions(0)
                return true
    return false

func receive_hit(hit_damage: float, direction: Vector3, base_knockback: float) -> void:
    cancel_presentation_taunt("hurt")
    var source = hit_source
    var collateral = collateral_hit
    hit_source = null
    collateral_hit = false
    counter_blocked_hit = false
    if SsbClankScript.blocks(self, source): return # SSB clank: this swing was cancelled against us
    if is_revival_protected(): return
    if is_ledge_intangible(): return
    counter_blocked_hit = doge_counter != null and doge_counter.intercept(hit_damage,source)
    if counter_blocked_hit: return
    if is_knockdown_protected(): return
    if mephisto_moves and mephisto_moves.girl_magic and mephisto_moves.girl_magic.protected_window(): return
    last_damage_source = source
    if don_reflect: don_reflect.cancel()
    if ggb_combat: hit_damage *= ggb_combat.resistance()
    var episode = reaction_recovery != null and not reaction_recovery.knockdown_phase.is_empty()
    var old_reaction_facing = reaction_recovery.reaction_facing if reaction_recovery else facing
    cancel_magic()
    if hit_damage > 0 and freeze_remaining > 0:
        _thaw()
    if hit_damage > 0 and sleep_remaining > 0:
        _wake(true)
    if ggb_combat: ggb_combat.cancel()
    if ggb_basics: ggb_basics.cancel()
    if ggb_air: ggb_air.cancel()
    _cancel_witcheer()
    _cancel_ice_attack()
    _cancel_turbofit_attack()
    _cancel_doge_attack()
    _clear_sound_orb()
    torpedo_phase = "idle"
    torpedo_time = 0
    tackle_active = 0.0
    tackle_targets.clear()
    swing_windup = 0.0
    charging = false
    charge_time = 0.0
    recovery_active = 0.0
    drop_committed = false
    var damage_scale := 0.35 if shielding else 1.0
    var knockback_scale := 0.28 if shielding else 1.0
    damage_percent = CombatMathScript.apply_damage(damage_percent, hit_damage * damage_scale)
    if hit_feel == null: hit_feel = SsbHitFeelScript.new(self)
    var strength: float = hit_feel.launch_speed(damage_percent, hit_damage, base_knockback) * knockback_scale
    if mephisto_moves and mephisto_moves.demon_form: strength *= 0.80
    if collateral: strength = minf(strength, 4.0)
    hitstun = hit_feel.hitstun_for(strength, hit_damage)
    velocity = hit_feel.ground_direction(direction, strength, hit_damage).normalized() * strength
    hit_feel.begin_launch(velocity, hit_damage)
    hit_feel.prepare_hitlag(hit_damage)
    if tumble: tumble.begin(source, collateral)
    if character_id == "doge_man" and _visual_root:
        _visual_root.get_node("DogeVisual").begin_hit()
    _update_move_visuals()
    if reaction_recovery: reaction_recovery.after_hit(episode, old_reaction_facing)
    hit_feel.apply_hitlag(source, collateral)
    SsbClankScript.on_real_hit(self) # a real hit replaces a clank rebound
    state_changed.emit()
    preload("res://scripts/ssb_presentation.gd").on_hit(self, source, hit_damage, base_knockback)

func lose_stock() -> void:
    _clear_move_state()
    stocks -= 1
    damage_percent = 0.0
    velocity = Vector3.ZERO
    state_changed.emit()

func reset_fighter(new_spawn: Vector3, reset_stocks := false) -> void:
    _clear_move_state()
    collision_layer = _active_collision_layer
    collision_mask = _active_collision_mask
    if reset_stocks:
        stocks = 3
    damage_percent = 0.0
    velocity = Vector3.ZERO
    hitstun = 0.0
    attack_cooldown = 0.0
    global_position = new_spawn
    spawn_position = new_spawn
    visible = true
    controls_enabled = true
    if character_id == "don_piedro" and is_instance_valid(_visual_root):
        var don_view = _visual_root.get_node_or_null("DonPiedroVisual")
        if don_view: don_view.reset_presentation(self)
    state_changed.emit()

func reset_air_resources() -> void:
    if doge_flame and doge_flame.active: return
    if don_hurricane and don_hurricane.active: return

    if turbofit_snapline and turbofit_snapline.active(): return
    if ggb_combat and ggb_combat.reserve_air(): return
    if teknium_specials and teknium_specials.phase in ["rise_charge", "rise_burst"]: return


    if mephisto_moves and (mephisto_moves.move in ["PairTeleport","PairVanish"] or (mephisto_moves.move=="CinderToss" and not mephisto_moves.impulse_done)):return
    _land_character_move()
    tackle_spent = false
    float_remaining = 1.2
    jumps_used = 0
    recovery_spent = false
    recovery_active = 0.0
    recovery_targets.clear()

func _clear_move_state() -> void:
    if summon_warmup: summon_warmup.clear("reset")
    cancel_presentation_taunt("reset")
    _clear_short_input()
    if ssb_movement: ssb_movement.reset()
    state_coordinator.reset()
    if ggb_combat: ggb_combat.cancel()
    if ggb_basics: ggb_basics.cancel()
    if ggb_air: ggb_air.cancel()
    if revival: revival.clear()
    preload("res://scripts/ssb_presentation.gd").cancel_ko(self)
    clear_counter_hitstop()
    counter_blocked_hit = false
    if teknium_specials: teknium_specials.clear()
    if tumble: tumble.clear()
    if hit_feel: hit_feel.clear()
    SsbClankScript.on_real_hit(self)
    if ledge_grab: ledge_grab.cancel()
    hit_source = null
    last_damage_source = null
    collateral_hit = false
    if burn: burn.clear()
    if don_fireball: don_fireball.cancel()
    if don_hurricane: don_hurricane.cancel()
    if don_selected_kit: don_selected_kit.cancel()
    if don_reflect: don_reflect.cancel()
    _head_slip_direction = 0
    _head_slip_grace = 0
    _floor_contacts_valid = false
    cancel_magic()
    grab_immunity = 0
    if teknium_magic: teknium_magic.cooldown = 0
    _clear_ggb_dust()
    _clear_freeze()
    _clear_sleep()
    ice_cast_cooldown = 0
    _cancel_witcheer()
    _cancel_ice_attack()
    _cancel_turbofit_attack()
    _cancel_doge_attack()
    _clear_sound_orb()
    for platform in _ignored_platforms:
        if is_instance_valid(platform):
            remove_collision_exception_with(platform)
    _ignored_platforms.clear()
    _drop_platform = null
    _drop_time = 0.0
    _bot.reset()
    _down_was_down = false
    _jump_was_down = false
    _attack_was_down = false
    _special_was_down = false
    _latch_witcheer_inputs()
    _charge_store_held.clear()
    if character_id == "teknium" and is_inside_tree():
        var held = _read_raw_controls(0)
        _special_was_down = held.special
        for direction in ["left", "right", "up", "down", "jump"]:
            _charge_store_held[direction] = held[direction]
    drop_committed = false
    torpedo_phase = "idle"
    torpedo_time = 0
    tackle_active = 0.0
    tackle_targets.clear()
    swing_windup = 0.0
    if is_inside_tree():
        swing_followthrough = 0.0
        landing_lag = 0.0
        for projectile in get_tree().get_nodes_in_group("projectiles") + get_tree().get_nodes_in_group("goo_puddles"):
            if projectile.source == self:
                projectile.queue_free()
    reset_air_resources()
    charging = false
    charge_time = 0.0
    shielding = false
    attack_cooldown = 0.0
    attack_flash_time = 0.0
    last_move = ""
    _update_move_visuals(0, true)

func ground_speed_multiplier() -> float:
    var multiplier := 1.0
    if mephisto_moves and mephisto_moves.demon_form:
        multiplier = 0.58
    elif mephisto_moves:
        multiplier = 6.0 / MOVE_SPEED    # Mike 12-17: Mephisto base run 6.0
    if character_id == "turbofit":
        multiplier *= 5.0 / MOVE_SPEED   # Mike 12-17: Sovthpaw run 5.0 (down from 7.5)

    if character_id == "witcheer" and is_grounded() and witcheer_cane_out(): multiplier *= 1.16
    if character_id == "don_piedro" and is_grounded(): multiplier *= 0.8
    if not is_inside_tree(): return multiplier
    for puddle in get_tree().get_nodes_in_group("goo_puddles"):
        if puddle.affects(self):
            multiplier = minf(multiplier, puddle.SPEED_MULTIPLIER)
    return multiplier

func try_jump() -> bool:
    cancel_presentation_taunt("jump")
    if don_reflect and don_reflect.active: return false
    if don_hurricane and don_hurricane.active: return false
    if don_selected_kit and don_selected_kit.active: return false
    if don_fireball and don_fireball.active: return false
    if doge_super_punch and doge_super_punch.committed(): return false
    if ggb_combat and ggb_combat.committed(): return false
    if revival and revival.phase != "idle": return false
    if doge_counter and doge_counter.phase != "idle": return false
    if tumble and tumble.active: return false
    if reaction_recovery and not reaction_recovery.knockdown_phase.is_empty(): return false
    if mephisto_moves and not mephisto_moves.move.is_empty(): return false
    if doge_ground_rush and doge_ground_rush.phase != "idle": return false
    if not witcheer_clip.is_empty(): return false
    if magic_locked(): return false
    if freeze_remaining > 0 or sleep_remaining > 0:
        return false
    if _torpedo_committed() or landing_lag > 0 or drop_committed or tackle_active > 0 or recovery_spent or jumps_used >= (5 if character_id == "ggb" else 2) or charging or hitstun > 0.0 or not controls_enabled:
        return false
    if ssb_movement and ssb_movement.intercept_jump(): return true
    _cancel_witcheer()
    _cancel_ice_attack()
    torpedo_phase = "idle"
    var previous_y := velocity.y
    velocity.y = JUMP_SPEED * pow(0.84, jumps_used) if character_id == "ggb" else JUMP_SPEED
    if ssb_movement: ssb_movement.on_takeoff(previous_y)
    _cancel_turbofit_attack()
    _cancel_doge_attack()
    jumps_used += 1

    if jumps_used == 2 and AIR_CUSHION_STYLE.has(character_id): _fire_air_cushion()
    if character_id == "doge_man" and _visual_root:
        _visual_root.get_node("DogeVisual").begin_jump()
    if character_id == "turbofit" and _visual_root:
        _visual_root.get_node("TurboFitVisual").begin_jump()
    if character_id == "teknium" and _visual_root:
        var jump_visual = _visual_root.get_node_or_null("TekniumVisual")
        if jump_visual: jump_visual.begin_jump()
    _update_move_visuals()
    return true

const AIR_CUSHION_STYLE := {"teknium": "ring", "doge_man": "puff", "turbofit": "whoosh", "don_piedro": "puff", "witcheer": "puff", "mephisto": "whoosh", "bobo": "whoosh", "fleety": "puff", "quark": "ring", "nous_girl": "ring", "adolan": "puff", "arts_bro": "whoosh", "glitchwave": "ring", "gottz": "puff", "tinuviel": "ring", "realtimeuk": "whoosh", "sahil": "puff", "sidbin": "whoosh", "tunacookie": "puff", "user123321": "ring", "gille": "puff", "coffeeblender": "puff", "cthulhu": "whoosh", "sudonightwing": "whoosh", "emo": "puff", "doge_v2": "puff", "don_v2": "puff"}
var air_cushion_fx: Node3D
func _prepare_air_cushion() -> void:
    if not air_cushion_fx:
        air_cushion_fx = preload("res://scripts/air_cushion_fx.gd").new()
        air_cushion_fx.name = "AirCushionFX"
        add_child(air_cushion_fx)

func _fire_air_cushion() -> void:
    _prepare_air_cushion()
    air_cushion_fx.fire(global_position, AIR_CUSHION_STYLE[character_id])

func start_special(aim: Vector2) -> void:
    cancel_presentation_taunt("special")
    if don_reflect and don_reflect.active: return
    if doge_super_punch and doge_super_punch.committed(): return
    if air_doge and air_doge.active(): return
    if turbofit_snapline and turbofit_snapline.active(): return
    if revival and not revival.permit_attack(): return
    if doge_counter and doge_counter.phase != "idle": return
    if tumble and tumble.active: return 
    if reaction_recovery and not reaction_recovery.knockdown_phase.is_empty(): return
    if doge_ground_rush and doge_ground_rush.phase != "idle": return
    if magic_locked(): return
    if freeze_remaining > 0 or sleep_remaining > 0:
        return


    if character_id == "ggb" and ggb_combat and ggb_combat.committed():
        if drop_committed and aim.y > .1 and controls_enabled and hitstun <= 0:
            ggb_combat.start_special(aim)
        return
    if character_id == "ggb" and drop_committed:
        if aim.y > 0.1 and controls_enabled and hitstun <= 0:
            drop_committed = false
            _ggb_impact_pending = false
            last_move = "NORMAL FORM"
            _update_move_visuals()
        return
    if not doge_attack_clip.is_empty() and aim.y < -0.1 and not recovery_spent and controls_enabled and hitstun <= 0:
        _cancel_doge_attack()
    if not doge_attack_clip.is_empty():
        return
    if _torpedo_committed() or landing_lag > 0 or drop_committed or attack_cooldown > 0.0 or hitstun > 0.0 or not controls_enabled or charging:
        return
    _cancel_doge_attack()
    if doge_flame:
        if doge_flame.active: return
        if aim.y < -0.1:
            doge_flame.begin_uppercut(aim)
            return
    if character_id == "mephisto":
        if not mephisto_moves.move.is_empty(): return
        mephisto_moves.start_kit(mephisto_moves.route(aim,not is_grounded(),true),signf(aim.x) if absf(aim.x)>.1 else facing)
        return
    if teknium_specials:
        teknium_specials.start(aim)
        return
    if character_id == "witcheer":
        if absf(aim.x) > 0.1: facing = signf(aim.x)
        if aim.y < -0.1:
            if recovery_spent: return
            recovery_spent = true
            jumps_used = 2
            _start_witcheer("AirSwim")
            _drive_witcheer()
        elif aim.y > 0.1:
            _start_witcheer("Celebration")
            witcheer_absorbing = true
            last_move = "ABSORB DANCE"
        elif absf(aim.x) > 0.1:
            _start_witcheer("Toss")
        else:
            if witcheer_cane_out(): return
            _start_witcheer("CaneBoomerang")
            last_move = "CANE BOOMERANG"
        return
    if character_id == "ggb" and absf(aim.y) > .1:
        if not ggb_combat:
            ggb_combat = preload("res://scripts/ggb_combat.gd").new()
            add_child(ggb_combat)
        ggb_combat.start_special(aim)
        return
    if character_id == "ggb" and absf(aim.y) <= 0.1:
        if absf(aim.x) > 0.1:
            if not ggb_combat:
                ggb_combat = preload("res://scripts/ggb_combat.gd").new()
                add_child(ggb_combat)
            ggb_combat.start_gust(aim)
            return
        var goo = GooProjectileScript.new()
        goo.source = self
        goo.direction = facing
        goo.color = body_color
        goo.sound_wave = false
        get_parent().add_child(goo)
        goo.global_position = global_position + Vector3(facing * 0.8, 1, 0)
        if _visual_root:
            goo.global_position.y = _visual_root.get_node("GGBVisual").body_center_world().y
        attack_cooldown = 0.55
        last_move = "STICKY GOO"
        return
    if character_id == "don_piedro":
        if aim.y < -0.1:
            don_hurricane.start()
            return
        if absf(aim.x) <= 0.1 and absf(aim.y) <= 0.1:
            don_selected_kit.start_beam()
            return
        if absf(aim.x) > 0.1 and absf(aim.y) <= 0.1:
            don_fireball.start(aim)
        if aim.y > 0.1: don_selected_kit.start_spirit()
        return # Neutral beam retained; grounded Down Spirit Bomb.
    if character_id == "ice_mage" and aim.y >= -0.1:
        _cast_ice_bolt(aim)
        return
    if aim.y < -0.1:
        if recovery_spent:
            return
        if air_doge:
            air_doge.start()
            return
        if turbofit_snapline:
            turbofit_snapline.start(aim.x)
            return
        torpedo_phase = "idle"
        recovery_spent = true
        jumps_used = 2
        velocity.y = 13.5
        recovery_active = 0.38
        recovery_targets.clear()
        last_move = "RISING CHORD" if character_id == "turbofit" else "RISING STRIKE"
        attack_cooldown = 0.65
        attack_flash_time = 0.38
        if character_id == "doge_man" and _visual_root:
            var view = _visual_root.get_node_or_null("DogeVisual")
            if view: view.begin_up_special(facing)
        if character_id == "ice_mage":
            _start_ice_attack("IceCast", Vector3.UP)
            last_move = "FROST RISE"
            attack_cooldown = 0.65
        if _attack_flash:
            _attack_flash.position = Vector3(0, 2.3, 0)
            _attack_flash.scale = Vector3(0.8, 1.7, 0.8)
    elif aim.y > 0.1:
        if character_id == "turbofit":
            _sound_orb_held = is_grounded()
            sound_orb_time = SOUND_ORB_DURATION
            _visual_root.get_node("TurboFitVisual").guitar_moves.begin_performance()
            _sound_orb_targets.clear()
            _sound_orb_projectiles.clear()
            last_move = "SOUND ORB"
            attack_cooldown = 0.75
            attack_flash_time = 0.0
            if _attack_flash:
                _attack_flash.visible = false
            _tick_sound_orb(0.0)
            _update_move_visuals()
        elif character_id == "doge_man":
            doge_counter.start()
        elif character_id == "ggb":
            drop_committed = true
            _ggb_impact_pending = true
            velocity = Vector3(0, -24, 0)
            last_move = "STEEL FORM"
            _update_move_visuals()
            if is_grounded():
                _land_character_move()
        return
    elif absf(aim.x) > 0.1:
        if character_id == "teknium":
            teknium_magic.start_force(signf(aim.x))
            return
        if character_id == "doge_man":
            if tackle_spent or recovery_spent or torpedo_phase != "idle":
                return
            facing = signf(aim.x)
            torpedo_facing = facing
            tackle_spent = true
            torpedo_phase = "launch"
            torpedo_time = TORPEDO_LAUNCH_TIME
            tackle_active = 0
            tackle_targets.clear()
            velocity = Vector3(facing * 2.0, 6.0, 0)
            attack_cooldown = TORPEDO_LAUNCH_TIME + TORPEDO_TACKLE_TIME
            last_move = "FLYING PUNCH"
            _update_move_visuals()
            return
        facing = signf(aim.x)
        var projectile = GooProjectileScript.new() if character_id == "ggb" else (preload("res://scripts/turbofit_sound_wave.gd").new() if character_id == "turbofit" else ProjectileScript.new())
        projectile.source = self
        projectile.direction = facing
        projectile.color = body_color
        projectile.sound_wave = character_id == "turbofit"
        get_parent().add_child(projectile)
        projectile.global_position = global_position + Vector3(facing * 0.8, 1, 0)
        if character_id == "ggb" and _visual_root:
            var view = _visual_root.get_node_or_null("GGBVisual")
            if view: projectile.global_position.y = view.body_center_world().y
        attack_cooldown = 0.55
        last_move = "STICKY GOO" if character_id == "ggb" else ("SOUND WAVE" if character_id == "turbofit" else "PROJECTILE")
    elif aim == Vector2.ZERO:
        if character_id == "doge_man":
            if is_grounded(): doge_super_punch.start()
            return
        doge_goalkeeper_hold = 0.0
        if character_id == "teknium":
            teknium_magic.start_grab()
            return
        torpedo_phase = "idle"
        charging = true
        charge_time = 0.0
        last_move = "CHARGING"
        if character_id == "turbofit" and _visual_root:
            var view = _visual_root.get_node_or_null("TurboFitVisual")
            if view: view.begin_power_chord()

func advance_charge(delta: float) -> void:
    if charging:
        doge_goalkeeper_hold += delta
        charge_time = minf(doge_ground_rush.MAX_CHARGE if doge_ground_rush and doge_ground_rush.phase == "charge" else MAX_CHARGE_TIME, charge_time + delta)

func release_special() -> void:
    if revival and not revival.permit_attack(): return
    if teknium_specials:
        teknium_specials.release()
        return
    if mephisto_moves and mephisto_moves.move in ["SmokeCharge","EmberHold"]:
        mephisto_moves.release()
        return
    if doge_ground_rush and doge_ground_rush.phase == "charge":
        doge_ground_rush.release()
        return
    if not charging:
        return
    charging = false
    var power := charge_time / MAX_CHARGE_TIME
    charge_time = 0.0
    if character_id == "doge_man":
        if not is_grounded(): return
        doge_goalkeeper_power = power
        _start_doge_attack("GoalkeeperKick", Vector2.ZERO)
        doge_attack_elapsed = doge_goalkeeper_source / 2.0
        _doge_goalkeeper_targets.clear()
        last_move = "GOALKEEPER KICK"
        return
    last_move = "POWER CHORD" if character_id == "turbofit" else "CHARGE RELEASE"
    if character_id == "turbofit" and _visual_root:
        var view = _visual_root.get_node_or_null("TurboFitVisual")
        if view: view.power_chord_contact(facing)
    _directional_hit(lerpf(10.0, 26.0, power), lerpf(4.0, 9.0, power), 3.0, Vector3(facing, 0, 0), 0.7)

func _tick_recovery(delta: float) -> void:
    if recovery_active <= 0.0:
        return
    recovery_active = maxf(0.0, recovery_active - delta)
    SsbClankScript.strike(self, "recovery", global_position + Vector3(0, 0.6, 0), global_position + Vector3(0, 2.0, 0), 0.8, 12.0)
    for target in get_tree().get_nodes_in_group("fighters"):
        if not can_hit(target) or target in recovery_targets:
            continue
        var offset: Vector3 = target.global_position - global_position
        if absf(offset.x) < 1.3 and absf(offset.z) < 1.0 and offset.y > -0.4 and offset.y < 2.6:
            recovery_targets.append(target)
            target.receive_hit_from(12.0, Vector3(facing * 0.2, 1, 0), 5.5, self)

func _update_move_visuals(delta := 0.0, interrupted := false) -> void:
    if summon_warmup and summon_warmup.active:
        if ready_settling and not controls_enabled and stocks > 0 and hitstun <= 0:
            if summon_warmup.present(): return
        else: summon_warmup.clear("summon finished")
    if accepted_taunt:
        if interrupted: accepted_taunt.clear("visual interruption")
        elif accepted_taunt.present(): return

    if interrupted or freeze_remaining > 0 or is_instance_valid(caught_by):
        witcheer_finished_pose = ""
    if character_id == "turbofit" and _visual_root:
        var review_view = _visual_root.get_node_or_null("TurboFitVisual")
        if review_view and review_view.guitar_moves: review_view.guitar_moves.guard(self, interrupted)
    if doge_super_punch and doge_super_punch.active:
        doge_super_punch.present()
        return
    var guitar_performing := false
    if character_id == "turbofit" and _visual_root:
        guitar_performing = not _visual_root.get_node("TurboFitVisual").guitar_moves.phase.is_empty()
        if guitar_performing and crouch_pose: crouch_pose.cancel()
    if not guitar_performing and not (turbofit_snapline and turbofit_snapline.active()) and crouch_pose and crouch_pose.present(delta, interrupted): return
    if character_id == "turbofit" and _visual_root and (interrupted or hitstun > 0 or freeze_remaining > 0 or magic_locked() or not controls_enabled or stocks <= 0):
        var view = _visual_root.get_node_or_null("TurboFitVisual")
        if view: view.cancel_power_chord()
    if character_id == "doge_man" and _visual_root and (interrupted or hitstun > 0 or not controls_enabled or is_instance_valid(caught_by)):
        var view = _visual_root.get_node_or_null("DogeVisual")
        if view:
            view.cancel_up_special()
            view.air_uppercut = false
    if is_instance_valid(caught_by):
        if electrocution_presentation.present(self): return
        if _visual_root:
            for player in _visual_root.find_children("*", "AnimationPlayer", true, false): player.pause()
        return
    if _visual_root and character_id == "ggb":
        var ggb_visual = _visual_root.get_node_or_null("GGBVisual")
        if ggb_visual:
            _visual_root.scale = Vector3.ONE
            ggb_visual.sync_pose(is_grounded(), velocity, drop_committed, facing, delta, interrupted or hitstun > 0 or freeze_remaining > 0 or not controls_enabled)
    if freeze_remaining > 0:
        _update_freeze_visual()
        return
    if _visual_root:
        var witcheer_visual = _visual_root.get_node_or_null("WitcheerVisual")
        var mephisto_visual = _visual_root.get_node_or_null("MephistoVisual")
        if mephisto_visual:
            _visual_root.scale = Vector3.ONE
            _visual_root.rotation = Vector3.ZERO
            mephisto_visual.sync_pose(is_grounded() or sleep_remaining > 0, velocity, hitstun > 0, shielding or charging or attack_cooldown > 0 or recovery_active > 0, not controls_enabled or interrupted, facing)
        if witcheer_visual:
            _visual_root.scale = Vector3.ONE
            _visual_root.rotation = Vector3.ZERO
            if not controls_enabled or interrupted: _cancel_witcheer()



            if attack_cooldown <= 0 or hitstun > 0 or magic_locked() or stocks <= 0 or charging or shielding or recovery_active > 0 or (not is_grounded() and witcheer_finished_pose not in ["Celebration", "Toss"]):
                witcheer_finished_pose = ""
            if not witcheer_clip.is_empty():
                witcheer_visual.show_move("CaneNeutralV003" if witcheer_clip == "CaneBoomerang" else witcheer_clip, witcheer_source_time(), facing)
                if witcheer_clip in ["Toss", "Celebration"]:
                    witcheer_flourish.present(witcheer_visual, self)
            elif not witcheer_finished_pose.is_empty():
                witcheer_visual.show_move(witcheer_finished_pose, float(witcheer_moves[witcheer_finished_pose].duration), witcheer_facing)
            else:
                witcheer_visual.sync_pose(is_grounded() or sleep_remaining > 0, velocity, interrupted or hitstun > 0 or not controls_enabled or stocks <= 0 or charging or attack_cooldown > 0 or recovery_active > 0, shielding, facing)
        var doge_visual = _visual_root.get_node_or_null("DogeVisual")
        if doge_visual:



            if fitted_reaction and fitted_reaction.active and hitstun <= 0 and not is_grounded():
                fitted_reaction.clear()
            _visual_root.scale = Vector3.ONE
            _visual_root.rotation = Vector3.ZERO
            var attack_duration := float(doge_attack_timings[doge_attack_clip].duration) if not doge_attack_clip.is_empty() else 1.0
            if air_doge and air_doge.active():
                air_doge.present()
            elif doge_counter and doge_counter.phase != "idle":
                doge_counter.present()
            elif doge_ground_basic and not doge_ground_basic.clip.is_empty():
                doge_ground_basic.present(doge_ground_basic.elapsed)
            elif doge_cape_attack and doge_cape_attack.active:
                doge_cape_attack.present(doge_cape_attack.elapsed)
            elif doge_ground_rush and doge_ground_rush.phase != "idle":
                doge_ground_rush.present(doge_visual,delta)
            elif charging and (not doge_ground_rush or doge_ground_rush.phase == "idle"):


                doge_goalkeeper_source = 0.6 * smoothstep(0.0, 1.2, doge_goalkeeper_hold)
                if doge_goalkeeper_hold > 1.2:

                    doge_goalkeeper_source -= 0.0015 * (1.0 - cos((doge_goalkeeper_hold - 1.2) * TAU / 1.6))
                doge_visual.sync_pose("idle", facing, TORPEDO_LAUNCH_TIME, TORPEDO_TACKLE_TIME, TORPEDO_BRAKE_TIME, TORPEDO_LANDING_TIME, true, velocity, false, 0, "GoalkeeperKick", doge_goalkeeper_source / 2.0, float(doge_attack_timings.GoalkeeperKick.duration))
            elif doge_visual.present_up_special(velocity, facing, delta):
                if _attack_flash: _attack_flash.visible = false
            elif doge_visual.present_air_uppercut(is_grounded(), velocity, facing, attack_cooldown, doge_attack_timings.Uppercut):
                if _attack_flash: _attack_flash.visible = false
            else:
                doge_visual.tyson_followup = doge_tyson_followup
                doge_visual.sync_pose(torpedo_phase, facing, TORPEDO_LAUNCH_TIME, TORPEDO_TACKLE_TIME, TORPEDO_BRAKE_TIME, TORPEDO_LANDING_TIME, is_grounded() or sleep_remaining > 0, velocity, interrupted or sleep_remaining > 0 or hitstun > 0 or not controls_enabled or magic_locked() or charging or (attack_cooldown > 0 and doge_attack_clip.is_empty()), delta, doge_attack_clip, doge_attack_elapsed, attack_duration, hitstun > 0 and controls_enabled and not interrupted and not magic_locked())

        var turbofit_visual = _visual_root.get_node_or_null("TurboFitVisual")
        if turbofit_visual:
            _visual_root.scale = Vector3.ONE
            _visual_root.rotation = Vector3.ZERO
            var active_move := last_move if charging or attack_cooldown > 0.0 else ""
            var turbo_duration := float(turbofit_attack_timings[turbofit_attack_clip].duration) if not turbofit_attack_clip.is_empty() else 1.0
            turbofit_visual.power_charging = charging
            turbofit_visual.power_cooldown = attack_cooldown
            if turbofit_snapline and turbofit_snapline.active():
                turbofit_snapline.present()
            else:
                turbofit_visual.sync_pose(is_grounded() or sleep_remaining > 0, velocity, interrupted or hitstun > 0.0 or not controls_enabled, shielding, active_move, swing_direction, facing, delta, turbofit_attack_clip, turbofit_attack_elapsed, turbo_duration)
                turbo_stage.present(self, turbofit_visual, delta, interrupted or hitstun > 0 or freeze_remaining > 0)


        var teknium_visual = _visual_root.get_node_or_null("TekniumVisual")
        if teknium_visual:
            _visual_root.scale = Vector3.ONE
            _visual_root.rotation = Vector3.ZERO
            var teknium_move := last_move if charging or attack_cooldown > 0.0 else ""
            if teknium_move == "LOW SWEEP" and is_grounded() and hitstun <= 0 and not interrupted and controls_enabled and not magic_locked():
                teknium_visual.present_crouch_kick(0.32 - attack_cooldown, facing)
            else:
                teknium_visual.sync_pose((is_grounded() and velocity.y <= 0) or sleep_remaining > 0 or not controls_enabled or interrupted, velocity, hitstun > 0.0, shielding, teknium_move, facing, delta)
            if teknium_magic: teknium_magic.present()
            if teknium_specials: teknium_specials.present()

        if character_id == "don_piedro": _visual_root.scale = Vector3.ONE
        var ice_mage_visual = _visual_root.get_node_or_null("IceMageVisual")
        if ice_mage_visual:
            _visual_root.scale = Vector3.ONE
            _visual_root.rotation = Vector3.ZERO
            var ice_move := last_move if charging or attack_cooldown > 0.0 else ""
            ice_mage_visual.sync_pose(is_grounded() or sleep_remaining > 0 or not controls_enabled, velocity, hitstun > 0.0 or freeze_remaining > 0, shielding, ice_move, facing, delta, ice_attack_clip, ice_attack_elapsed)


    if _move_status:
        var dev = get_node_or_null("/root/DevMode")
        _move_status.visible = dev != null and dev.enabled
    _update_freeze_visual()
    if freeze_remaining > 0:
        return
    if not _move_status:
        return
    # A hidden Label3D still builds glyph meshes and shader variants. Compose
    # once only when the debug overlay is actually in use.
    if _move_status.visible:
        var status := "LAND TO RESET" if recovery_spent else ""
        if charging:
            status += "\nCHARGE %d%%" % roundi(charge_time / (doge_ground_rush.MAX_CHARGE if doge_ground_rush and doge_ground_rush.phase == "charge" else MAX_CHARGE_TIME) * 100)
        if teknium_specials:
            if teknium_specials.stored_charge > 0 and not charging:
                status += "\nSTORED %d%%" % roundi(teknium_specials.stored_charge / MAX_CHARGE_TIME * 100)
            if is_instance_valid(teknium_specials.grenade): status += "\nREMOTE READY"
        if _move_status.text != status: _move_status.text = status
        _move_status.modulate = Color(1.0, 0.8, 0.35) if recovery_spent else Color.WHITE
    if charging:
        _attack_flash.visible = not (doge_ground_rush and doge_ground_rush.phase == "charge")
        _attack_flash.position = Vector3(facing * 0.9, 1.2, 0)
        _attack_flash.scale = Vector3.ONE * lerpf(0.3, 1.2, charge_time / MAX_CHARGE_TIME)
    if mephisto_moves:
        if _attack_flash: _attack_flash.visible = false


    if character_id == "turbofit" and (charging or last_move == "POWER CHORD") and _attack_flash:
        _attack_flash.visible = false


func basic_attack(aim: Vector2, airborne: bool) -> void:
    cancel_presentation_taunt("attack")
    if don_reflect and don_reflect.active: return
    if character_id == "don_piedro":
        don_selected_kit.start(aim, airborne)
        return # Neutral and unassigned aerials deliberately remain open.
    if doge_super_punch and doge_super_punch.committed(): return
    if air_doge and air_doge.active(): return
    if turbofit_snapline and turbofit_snapline.active(): return
    if ggb_combat and ggb_combat.committed(): return
    if revival and not revival.permit_attack(): return
    if doge_counter and doge_counter.phase != "idle": return
    if teknium_specials and teknium_specials.phase != "idle": return
    if tumble and tumble.active: return 
    if reaction_recovery:
        if not reaction_recovery.knockdown_phase.is_empty(): return
        if not airborne and reaction_recovery.side_continue(aim): return
        if not airborne and aim.y < -0.1:
            reaction_recovery.lab_start("uppercut")
            return
        if not airborne and absf(aim.x) > .1 and absf(aim.y) <= .1:
            reaction_recovery.lab_start("side_basic")
            return
    if doge_ground_rush and doge_ground_rush.phase != "idle": return
    if magic_locked(): return
    if freeze_remaining > 0 or sleep_remaining > 0:
        return
    if not doge_attack_clip.is_empty():


        if controls_enabled and hitstun <= 0 and not airborne and doge_attack_clip == "TysonTwoPiece" and doge_attack_elapsed >= 0.15 and doge_attack_elapsed <= 0.35 and not doge_tyson_followup:
            doge_tyson_followup = true
        elif controls_enabled and hitstun <= 0 and not airborne and aim.y >= -0.1:
            if doge_attack_clip == "TysonTwoPiece":
                if doge_attack_elapsed >= 0.45 and doge_buffer_branch.is_empty():
                    doge_buffer_branch = "tyson" if aim.y > 0.1 else "normal"
                    doge_punch_buffered = true
            elif doge_attack_clip in ["Punch1", "Punch2", "Punch3", "Punch4"] and doge_buffer_branch.is_empty():
                var impact := float(doge_attack_timings[doge_attack_clip].impact_time)
                if doge_attack_elapsed >= maxf(0.06, impact - 0.1):
                    doge_buffer_branch = "tyson" if aim.y > 0.1 else "normal"
                    doge_punch_buffered = true
        return
    if doge_ground_basic and not doge_ground_basic.clip.is_empty():
        doge_ground_basic.press()
        return
    if character_id == "turbofit" and not turbo_stage.move.is_empty():
        if not airborne: turbo_stage.press(self, aim)
        return
    if character_id == "witcheer" and not witcheer_style.name.is_empty():
        witcheer_style.buffer(self,aim)
        return
    if _torpedo_committed() or landing_lag > 0 or drop_committed or attack_cooldown > 0.0 or hitstun > 0.0 or not controls_enabled or charging:
        return
    if character_id == "turbofit" and not airborne and turbo_stage.handles(self, aim):
        turbo_stage.press(self, aim)
        return
    if character_id == "witcheer" and not airborne:
        witcheer_style.press(self,aim)
        return
    if character_id == "witcheer" and absf(aim.y) <= 0.1 and aim.x * facing < -0.1:
        _start_witcheer("TurnaroundKick")
        return


    if mephisto_moves:
        if mephisto_moves.move.is_empty(): mephisto_moves.start_kit(mephisto_moves.route(aim,airborne,false),signf(aim.x) if absf(aim.x)>.1 else facing)
        return


    if character_id == "doge_man" and humanoid_air_side and airborne and absf(aim.x) <= .1 and absf(aim.y) <= .1:
        humanoid_air_side.start(Vector2(facing, 0))
        return
    if humanoid_air_basic and airborne and (absf(aim.y) > .1 or absf(aim.x) <= .1):
        humanoid_air_basic.start(aim)
        return
    if doge_air_drop and airborne and absf(aim.x) > .1 and absf(aim.y) <= .1:
        doge_air_drop.start(aim)
        return

    if humanoid_air_side and airborne and absf(aim.x) > .1 and absf(aim.y) <= .1:
        humanoid_air_side.start(aim)
        return
    if character_id == "witcheer":
        if absf(aim.x) > 0.1: facing = signf(aim.x)
        _start_witcheer("SpinRise" if aim.y < -0.1 else "JumpPunch")
        return
    if reaction_recovery and airborne and aim.y < -.1:
        reaction_recovery.lab_start("air_up")
        return
    if reaction_recovery and not airborne and absf(aim.x) <= .1 and absf(aim.y) <= .1:
        reaction_recovery.lab_start("jab")
        return

    if character_id == "mephisto":
        if not mephisto_moves.move.is_empty(): return
        mephisto_moves.start_kit(mephisto_moves.route(aim,airborne,false),signf(aim.x) if absf(aim.x)>.1 else facing)
        return

    if character_id == "doge_man" and _visual_root:
        var view = _visual_root.get_node_or_null("DogeVisual")
        if view: view.air_uppercut = false
    if character_id == "doge_man" and airborne and aim.y > 0.1:
        _start_doge_attack("AirDownKarate", aim)
        return
    if character_id == "doge_man" and airborne and absf(aim.y) <= 0.1:
        _start_doge_attack("SupermanMoves2", aim)
        return
    if character_id == "doge_man" and not airborne:
        if absf(aim.y) <= 0.1:
            if aim.x * facing > .1 and velocity.x * facing >= 6.8 and doge_ground_rush:
                doge_ground_rush.shoulder_check()
                return
            doge_ground_basic.start(aim)
            return
        if aim.y > 0.1:
            doge_cape_attack.start()
            return
        doge_ground_basic.start_flash() # Up + Basic: grounded flash kick (replaces the old uppercut)
        return
    if character_id == "turbofit" and ((not airborne and aim.y > 0.1) or (airborne and aim.y >= -0.1)):
        turbofit_attack_clip = ("AirDownKick" if aim.y > 0.1 else "AirSideKick") if airborne else "GoalkeeperKick"
        turbofit_attack_elapsed = 0.0
        _turbofit_struck = false
        _air_kick_targets.clear()
        _air_down_targets.clear()
        if absf(aim.x) > 0.1:
            facing = signf(aim.x)
        turbofit_attack_facing = facing
        attack_cooldown = float(turbofit_attack_timings[turbofit_attack_clip].duration)
        last_move = ("AIR DOWN KICK" if turbofit_attack_clip == "AirDownKick" else "AIR SIDE KICK") if airborne else "GOALKEEPER KICK"
        _update_move_visuals()
        return
    if character_id == "ggb" and airborne and preload("res://scripts/ggb_air.gd").handles(aim) and "--ggb-current" not in OS.get_cmdline_user_args():
        if ggb_air == null:
            ggb_air = preload("res://scripts/ggb_air.gd").new()
            add_child(ggb_air)
        ggb_air.start(aim)
        return
    if character_id == "ggb" and absf(aim.y) <= .1:
        if not ggb_combat:
            ggb_combat = preload("res://scripts/ggb_combat.gd").new()
            add_child(ggb_combat)
        ggb_combat.start_basic(aim)
        return
    if character_id == "ggb" and (absf(aim.x) > .1 or absf(aim.y) > .1) and "--ggb-current" not in OS.get_cmdline_user_args():
        if ggb_basics == null:
            ggb_basics = preload("res://scripts/ggb_basics.gd").new()
            add_child(ggb_basics)
        ggb_basics.start(aim, airborne)
        return
    torpedo_phase = "idle"
    var direction := Vector3(facing, 0.0, 0.0)
    if aim.y < -0.1:
        direction = Vector3.UP
        last_move = "UP AIR" if airborne else "UPPERCUT"
    elif aim.y > 0.1:
        direction = Vector3.DOWN if airborne else Vector3(facing, -0.25, 0.0).normalized()
        last_move = "DOWN STRIKE" if airborne else "LOW SWEEP"
        if character_id == "teknium" and not airborne:
            velocity.x = 0.0 # Plant at acceptance; do not carry run momentum into the kick.
    else:
        if absf(aim.x) > 0.1:
            facing = signf(aim.x)
        direction = Vector3(facing, 0.0, 0.0)
        last_move = "AIR STRIKE" if airborne else "SIDE STRIKE"
    if character_id == "ice_mage":
        _start_ice_attack("IceStrike", direction)
        return
    if character_id == "turbofit":
        swing_direction = direction
        var review_view = _visual_root.get_node_or_null("TurboFitVisual")
        if review_view and review_view.guitar_moves:
            review_view.guitar_moves.side_requested = not airborne and absf(aim.x) > 0.1 and absf(aim.y) <= 0.1
        swing_windup = 0.32   # Mike 12-17: 0.28 -> 0.32 (slow the big guitar swing a touch)
        attack_cooldown = 0.8
        last_move = "GUITAR SWING"
    else:
        _directional_hit(8.0, 3.8, 2.5, direction, 0.32)
        if character_id == "doge_man" and airborne and aim.y < -0.1 and _visual_root:
            var view = _visual_root.get_node_or_null("DogeVisual")
            if view:
                view.begin_air_uppercut()
                _update_move_visuals()

func _tick_character_move(delta: float) -> void:
    _drive_witcheer()
    _tick_ice_attack(delta)
    _tick_turbofit_attack(delta)
    _tick_doge_attack(delta)
    _tick_sound_orb(delta)
    swing_followthrough = maxf(0, swing_followthrough - delta)
    if swing_windup > 0.0:
        swing_windup = maxf(0.0, swing_windup - delta)
        if swing_windup == 0.0:
            swing_followthrough = 0.22
            _directional_hit(14.0, 5.5, 2.8, swing_direction, 0.5)
    _tick_torpedo(delta)
    if drop_committed:
        velocity = Vector3(0, -24, 0)
    if _visual_root:
        _visual_root.rotation.z = 0.0


func _cancel_turbofit_attack() -> void:
    turbo_stage.clear()
    if turbofit_snapline: turbofit_snapline.cancel()
    if character_id == "turbofit" and _visual_root:
        var view = _visual_root.get_node_or_null("TurboFitVisual")
        if view: view.cancel_power_chord()
    turbofit_attack_clip = ""
    turbofit_attack_elapsed = 0.0
    _turbofit_struck = false
    _air_kick_targets.clear()
    _air_down_targets.clear()

func _tick_turbofit_attack(delta: float) -> void:
    if hitstun > 0 or not controls_enabled:
        _cancel_turbofit_attack()
        return
    if character_id == "turbofit": turbo_stage.tick(self, delta)
    if turbofit_attack_clip.is_empty():
        return
    var timing: Dictionary = turbofit_attack_timings[turbofit_attack_clip]
    turbofit_attack_elapsed += delta
    facing = turbofit_attack_facing
    if turbofit_attack_clip not in ["AirSideKick", "AirDownKick"] and not _turbofit_struck and turbofit_attack_elapsed + 0.000001 >= float(timing.impact_time):
        _turbofit_struck = true

        var direction := Vector3(facing, 0.0, 0.0) if turbofit_attack_clip == "AirSideKick" else Vector3(facing, -0.25, 0.0).normalized()
        _directional_hit(float(timing.damage), float(timing.knockback), 2.5, direction, maxf(0, float(timing.duration) - turbofit_attack_elapsed))
        attack_flash_time = 0.0
        if _attack_flash:
            _attack_flash.visible = false
    if turbofit_attack_elapsed >= float(timing.duration):
        _cancel_turbofit_attack()

func _query_air_side_kick() -> void:
    if turbofit_attack_clip != "AirSideKick" or hitstun > 0 or not controls_enabled or is_grounded():
        return
    if turbofit_attack_elapsed + 0.000001 < AIR_KICK_ACTIVE_START or turbofit_attack_elapsed > AIR_KICK_ACTIVE_END + 0.000001:
        return
    var visual = _visual_root.get_node_or_null("TurboFitVisual")
    if not visual:
        return
    var volume: Dictionary = visual.air_side_kick_volume(turbofit_attack_elapsed, float(turbofit_attack_timings.AirSideKick.duration), turbofit_attack_facing)
    if volume.is_empty():
        return
    var center: Vector3 = volume.center
    var radius: float = AIR_KICK_RADIUS * float(volume.scale_factor)
    for target in get_tree().get_nodes_in_group("fighters"):
        if not can_hit(target) or target in _air_kick_targets:
            continue
        if (target.global_position.x - global_position.x) * turbofit_attack_facing <= 0:
            continue
        for child in target.get_hurtbox_shapes():
            if not child is CollisionShape3D or child.disabled or not child.shape is CapsuleShape3D:
                continue


            var capsule: CapsuleShape3D = child.shape
            var transform: Transform3D = child.global_transform
            var half_axis := maxf(0, capsule.height * 0.5 - capsule.radius)
            var a := transform * Vector3(0, -half_axis, 0)
            var b := transform * Vector3(0, half_axis, 0)
            var body_radius := capsule.radius * maxf(transform.basis.x.length(), transform.basis.z.length())
            var nearest := Geometry3D.get_closest_point_to_segment(center, a, b)
            if center.distance_squared_to(nearest) <= pow(radius + body_radius, 2):
                _air_kick_targets.append(target)
                var timing: Dictionary = turbofit_attack_timings.AirSideKick
                preload("res://scripts/body_hurtboxes.gd").deliver_capsule(target,float(timing.damage), Vector3(turbofit_attack_facing, 0.35, 0), float(timing.knockback),child,nearest,center, self)
                break

func _query_air_down_kick() -> void:
    if turbofit_attack_clip != "AirDownKick" or hitstun > 0 or not controls_enabled or is_grounded():
        return
    var timing: Dictionary = turbofit_attack_timings.AirDownKick
    if turbofit_attack_elapsed + 0.000001 < float(timing.active_start) or turbofit_attack_elapsed > float(timing.active_end) + 0.000001:
        return
    var visual = _visual_root.get_node_or_null("TurboFitVisual")
    if not visual:
        return
    var volume: Dictionary = visual.air_down_kick_volume(turbofit_attack_elapsed, float(timing.duration), turbofit_attack_facing)
    if volume.is_empty():
        return
    var center: Vector3 = volume.center
    var radius: float = float(timing.radius) * float(volume.scale_factor)
    for target in get_tree().get_nodes_in_group("fighters"):
        if not can_hit(target) or target in _air_down_targets:
            continue

        if target.global_position.y >= global_position.y:
            continue
        for child in target.get_hurtbox_shapes():
            if not child is CollisionShape3D or child.disabled or not child.shape is CapsuleShape3D:
                continue
            var capsule: CapsuleShape3D = child.shape
            var transform: Transform3D = child.global_transform
            var half_axis := maxf(0, capsule.height * 0.5 - capsule.radius)
            var a := transform * Vector3(0, -half_axis, 0)
            var b := transform * Vector3(0, half_axis, 0)
            var body_radius := capsule.radius * maxf(transform.basis.x.length(), transform.basis.z.length())
            var nearest := Geometry3D.get_closest_point_to_segment(center, a, b)
            if center.distance_squared_to(nearest) <= pow(radius + body_radius, 2):
                _air_down_targets.append(target)
                preload("res://scripts/body_hurtboxes.gd").deliver_capsule(target,float(timing.damage), Vector3.DOWN, float(timing.knockback),child,nearest,center, self)
                break

func _guard_held_sound_orb() -> void:
    if not _sound_orb_held: return
    if hitstun > 0 or freeze_remaining > 0 or magic_locked() or not controls_enabled or stocks <= 0 or is_instance_valid(caught_by) or (tumble and tumble.active) or not is_grounded():
        _clear_sound_orb()
        return


    if control_type == "human":
        var held := _read_raw_controls(0.0)
        if not held.down or not held.special or held.left or held.right or held.up or held.jump or held.attack:
            _clear_sound_orb()

func _tick_sound_orb(delta: float) -> void:
    if sound_orb_time <= 0.0:
        return
    var center := global_position + Vector3.UP
    for target in get_tree().get_nodes_in_group("fighters"):
        if not can_hit(target) or target in _sound_orb_targets:
            continue
        var offset: Vector3 = target.global_position + Vector3.UP - center
        if offset.length() <= SOUND_ORB_RADIUS:
            _sound_orb_targets.append(target)
            var push_direction := offset.normalized() if offset.length() > 0.001 else Vector3(facing, 0.25, 0).normalized()
            target.receive_hit_from(0.0, push_direction, SOUND_ORB_KNOCKBACK, self)
    for projectile in get_tree().get_nodes_in_group("projectiles"):
        if not is_instance_valid(projectile) or projectile.source == self or projectile in _sound_orb_projectiles:
            continue
        if center.distance_to(projectile.global_position) <= SOUND_ORB_RADIUS and projectile.has_method("reflect"):
            _sound_orb_projectiles.append(projectile)
            projectile.reflect(self, body_color)
    if not _sound_orb_held:
        sound_orb_time = maxf(0.0, sound_orb_time - delta)
    if _sound_orb_visual:
        _sound_orb_visual.visible = sound_orb_time > 0.0
        if _sound_orb_visual.visible:
            var progress := 1.0 - sound_orb_time / SOUND_ORB_DURATION
            _sound_orb_visual.scale = Vector3.ONE * (1.0 + sin(progress * TAU * 3.0) * 0.035)
    if sound_orb_time == 0.0:
        _sound_orb_targets.clear()
        _sound_orb_projectiles.clear()

func _clear_sound_orb() -> void:
    _sound_orb_held = false
    sound_orb_time = 0.0
    _sound_orb_targets.clear()
    _sound_orb_projectiles.clear()
    if _sound_orb_visual:
        _sound_orb_visual.visible = false
        _sound_orb_visual.scale = Vector3.ONE

func _start_doge_attack(clip: String, aim: Vector2) -> void:
    if not doge_attack_timings.has(clip):
        return
    doge_attack_clip = clip
    _doge_karate_targets.clear()
    torpedo_phase = "idle"
    attack_flash_time = 0
    if _attack_flash:
        _attack_flash.visible = false
    doge_combo_remaining = 0
    doge_punch_buffered = false
    doge_buffer_branch = ""
    doge_attack_elapsed = 0
    doge_tyson_followup = false
    _doge_struck = false
    _doge_two_piece_event = 0
    if absf(aim.x) > 0.1:
        facing = signf(aim.x)
    doge_attack_facing = facing
    attack_cooldown = float(doge_attack_timings[clip].duration)
    last_move = "SUPERMAN PUNCH" if clip == "SupermanMoves2" else ("UPPERCUT" if clip == "Uppercut" else ("TWO-PIECE" if clip == "TysonTwoPiece" else "PUNCH " + clip.right(1)))
    if clip == "AirDownKarate": last_move = "AIR KARATE KICK"

func _tick_doge_attack(delta: float) -> void:
    if not controls_enabled or hitstun > 0:
        _cancel_doge_attack()
        return
    if doge_attack_clip.is_empty():
        doge_combo_remaining = maxf(0, doge_combo_remaining - delta)
        if doge_combo_remaining == 0:
            doge_combo_next = 1
        return
    var timing: Dictionary = doge_attack_timings[doge_attack_clip]
    doge_attack_elapsed += delta
    facing = doge_attack_facing
    if doge_attack_clip not in ["SupermanMoves2", "TysonTwoPiece", "AirDownKarate", "GoalkeeperKick"] and not _doge_struck and doge_attack_elapsed + 0.000001 >= float(timing.impact_time):
        _doge_struck = true
        if doge_attack_clip == "Uppercut":
            SsbClankScript.strike(self, "doge:Uppercut", global_position + Vector3(facing * 0.3, 1.2, 0), global_position + Vector3(facing * 1.2, 1.6, 0), SsbClankScript.CONE_STRIKE_RADIUS, 8.0)

            for target in get_tree().get_nodes_in_group("fighters"):
                if not can_hit(target):
                    continue
                var offset: Vector3 = target.global_position - global_position
                if offset.length() <= 2.5 and absf(offset.z) < 1.5 and offset.x * facing >= -0.2 and offset.x * facing <= 1.8 and offset.y >= -0.25:
                    target.receive_hit_from(8.0, Vector3.UP, 3.8, self)
        else:
            _directional_hit(8.0, 3.8, 2.5, Vector3(facing, 0, 0), maxf(0, float(timing.duration) - doge_attack_elapsed))

        attack_flash_time = 0
        if _attack_flash:
            _attack_flash.visible = false
    attack_cooldown = maxf(0, float(timing.duration) - doge_attack_elapsed)
    if doge_attack_elapsed + 0.000001 >= float(timing.duration):
        var remainder := maxf(0, doge_attack_elapsed - float(timing.duration))
        var continue_combo := doge_punch_buffered
        var branch := doge_buffer_branch
        doge_combo_next = int(doge_attack_clip.right(1)) + 1 if doge_attack_clip in ["Punch1", "Punch2", "Punch3"] else 1
        doge_attack_clip = ""
        doge_punch_buffered = false
        doge_buffer_branch = ""
        doge_combo_remaining = maxf(0, doge_combo_reset_seconds - remainder)
        if continue_combo:
            _start_doge_attack("TysonTwoPiece" if branch == "tyson" else "Punch%d" % doge_combo_next, Vector2.ZERO)
            _tick_doge_attack(remainder)
        elif doge_combo_remaining == 0:
            doge_combo_next = 1

func _query_doge_two_piece() -> void:


    if doge_attack_clip != "TysonTwoPiece" or hitstun > 0 or freeze_remaining > 0 or magic_locked() or not controls_enabled:
        return
    var timing: Dictionary = doge_attack_timings.TysonTwoPiece
    var events: Array = timing.hits
    var view = _visual_root.get_node("DogeVisual")
    var skeleton: Skeleton3D = view.model.find_children("*", "Skeleton3D", true, false)[0]
    while _doge_two_piece_event < events.size() and doge_attack_elapsed + 0.000001 >= float(events[_doge_two_piece_event].time):
        var event: Dictionary = events[_doge_two_piece_event]
        _doge_two_piece_event += 1
        if _doge_two_piece_event == 2 and not doge_tyson_followup:
            continue

        view.sync_pose("idle", doge_attack_facing, TORPEDO_LAUNCH_TIME, TORPEDO_TACKLE_TIME, TORPEDO_BRAKE_TIME, TORPEDO_LANDING_TIME, true, velocity, false, 0, "TysonTwoPiece", float(event.time), float(timing.duration))
        skeleton.force_update_all_bone_transforms()
        var bone := skeleton.find_bone(str(event.bone))
        if bone < 0:
            push_error("Two-piece contact bone missing: " + str(event.bone))
            continue
        var center: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin
        var radius: float = float(event.radius) * view.global_basis.x.length() / 1.25
        SsbClankScript.strike(self, "doge:TwoPiece:%d" % _doge_two_piece_event, center, center, radius, float(event.damage))
        for target in get_tree().get_nodes_in_group("fighters"):
            if not can_hit(target) or (target.global_position.x - global_position.x) * doge_attack_facing <= 0:
                continue
            for child in target.get_hurtbox_shapes():
                if not child is CollisionShape3D or child.disabled or not child.shape is CapsuleShape3D:
                    continue
                var capsule: CapsuleShape3D = child.shape
                var transform: Transform3D = child.global_transform
                var half_axis := maxf(0, capsule.height * 0.5 - capsule.radius)
                var a := transform * Vector3(0, -half_axis, 0)
                var b := transform * Vector3(0, half_axis, 0)
                var body_radius := capsule.radius * maxf(transform.basis.x.length(), transform.basis.z.length())
                var nearest := Geometry3D.get_closest_point_to_segment(center, a, b)
                if center.distance_squared_to(nearest) <= pow(radius + body_radius, 2):
                    var lift := 0.25 if _doge_two_piece_event == 2 else 0.0
                    preload("res://scripts/body_hurtboxes.gd").deliver_capsule(target,float(event.damage), Vector3(doge_attack_facing, lift, 0), float(event.knockback),child,nearest,center, self)
                    if _doge_two_piece_event == 1:


                        target.velocity = target.velocity.limit_length(0.2)
                    break
    _update_move_visuals()

var _doge_karate_targets: Array = []

func _query_doge_air_karate() -> void:
    if doge_attack_clip != "AirDownKarate" or is_grounded() or hitstun > 0 or freeze_remaining > 0 or magic_locked() or not controls_enabled:
        return
    var timing: Dictionary = doge_attack_timings.AirDownKarate
    if doge_attack_elapsed + 0.000001 < float(timing.active_start) or doge_attack_elapsed > float(timing.active_end) + 0.000001:
        return
    _update_move_visuals()
    var view = _visual_root.get_node("DogeVisual")
    var skeleton: Skeleton3D = view.model.find_children("*", "Skeleton3D", true, false)[0]
    skeleton.force_update_all_bone_transforms()
    var center: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("RightFoot")).origin
    var radius: float = float(timing.radius) * view.global_basis.x.length() / 1.25
    for target in get_tree().get_nodes_in_group("fighters"):
        if not can_hit(target) or target in _doge_karate_targets or (target.global_position.x - global_position.x) * doge_attack_facing <= 0:
            continue
        for child in target.get_hurtbox_shapes():
            if not child is CollisionShape3D or child.disabled or not child.shape is CapsuleShape3D: continue
            var capsule: CapsuleShape3D = child.shape
            var transform: Transform3D = child.global_transform
            var half_axis := maxf(0, capsule.height * 0.5 - capsule.radius)
            var a := transform * Vector3(0, -half_axis, 0)
            var b := transform * Vector3(0, half_axis, 0)
            var body_radius := capsule.radius * maxf(transform.basis.x.length(), transform.basis.z.length())
            var nearest := Geometry3D.get_closest_point_to_segment(center, a, b)
            if center.distance_squared_to(nearest) <= pow(radius + body_radius, 2):
                _doge_karate_targets.append(target)
                preload("res://scripts/body_hurtboxes.gd").deliver_capsule(target,float(timing.damage), Vector3(doge_attack_facing * cos(deg_to_rad(30)), -0.5, 0), float(timing.knockback),child,nearest,center, self)
                break

func _query_doge_goalkeeper() -> void:
    if doge_attack_clip != "GoalkeeperKick" or not is_grounded() or hitstun > 0 or freeze_remaining > 0 or magic_locked() or not controls_enabled: return
    if doge_attack_elapsed < 0.4 or doge_attack_elapsed > 0.5: return
    _update_move_visuals()
    var view = _visual_root.get_node("DogeVisual")
    var skeleton: Skeleton3D = view.model.find_children("*", "Skeleton3D", true, false)[0]
    skeleton.force_update_all_bone_transforms()
    var center: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("RightFoot")).origin
    var radius: float = 0.22 * view.global_basis.x.length() / 1.25
    SsbClankScript.strike(self, "doge:Goalkeeper", center, center, radius, lerpf(10, 26, doge_goalkeeper_power))
    for target in get_tree().get_nodes_in_group("fighters"):
        if not can_hit(target) or target in _doge_goalkeeper_targets: continue
        for child in target.get_hurtbox_shapes():
            if not child is CollisionShape3D or child.disabled or not child.shape is CapsuleShape3D: continue
            var capsule: CapsuleShape3D = child.shape
            var transform: Transform3D = child.global_transform
            var half_axis := maxf(0, capsule.height * 0.5 - capsule.radius)
            var a := transform * Vector3(0, -half_axis, 0)
            var b := transform * Vector3(0, half_axis, 0)
            var body_radius := capsule.radius * maxf(transform.basis.x.length(), transform.basis.z.length())
            var nearest := Geometry3D.get_closest_point_to_segment(center, a, b)
            if center.distance_squared_to(nearest) <= pow(radius + body_radius, 2):
                _doge_goalkeeper_targets.append(target)
                preload("res://scripts/body_hurtboxes.gd").deliver_capsule(target,lerpf(10, 26, doge_goalkeeper_power), Vector3(doge_attack_facing, 0.25, 0), lerpf(4, 9, doge_goalkeeper_power),child,nearest,center, self)
                break

func _query_doge_superman() -> void:


    if doge_attack_clip != "SupermanMoves2" or _doge_struck or hitstun > 0 or freeze_remaining > 0 or magic_locked() or not controls_enabled or is_grounded():
        return
    var timing: Dictionary = doge_attack_timings[doge_attack_clip]
    if doge_attack_elapsed + 0.000001 < float(timing.impact_time): return
    _doge_struck = true
    _directional_hit(8.0, 3.8, 2.5, Vector3(facing, 0, 0), maxf(0, float(timing.duration) - doge_attack_elapsed))
    attack_flash_time = 0
    if _attack_flash: _attack_flash.visible = false

func _cancel_doge_attack(preserve_up_pose := false) -> void:
    if doge_super_punch: doge_super_punch.cancel()
    if air_doge: air_doge.cancel()
    if doge_cape_attack: doge_cape_attack.cancel()
    if doge_air_drop: doge_air_drop.cancel()
    if doge_ground_basic: doge_ground_basic.cancel()
    _doge_goalkeeper_targets.clear()
    doge_goalkeeper_hold = 0.0
    doge_goalkeeper_source = 0.0
    _doge_karate_targets.clear()
    if doge_ground_rush: doge_ground_rush.cancel()


    if character_id == "doge_man" and _visual_root:
        var view = _visual_root.get_node_or_null("DogeVisual")
        if view:
            view.jump_elapsed = -1.0
            view.cancel_up_special(preserve_up_pose)
            view.air_uppercut = false
    if not doge_attack_clip.is_empty():
        attack_cooldown = 0
        attack_flash_time = 0
    doge_attack_clip = ""
    doge_attack_elapsed = 0
    _doge_struck = false
    _doge_two_piece_event = 0
    doge_combo_next = 1
    doge_combo_remaining = 0
    doge_punch_buffered = false
    doge_tyson_followup = false
    doge_buffer_branch = ""

func _torpedo_committed() -> bool:
    return torpedo_phase in ["launch", "tackle", "landing"] or (torpedo_phase == "fall" and torpedo_time > 0)

func _tick_torpedo(delta: float) -> void:
    if torpedo_phase == "idle":
        return
    if _torpedo_committed():
        facing = torpedo_facing
    torpedo_time = maxf(0, torpedo_time - delta)
    match torpedo_phase:
        "launch":
            velocity.x = facing * 2.0
            if torpedo_time <= 0:
                torpedo_phase = "tackle"
                tackle_active = TORPEDO_TACKLE_TIME
                velocity = Vector3(facing * 17.0, 0, 0)
        "tackle":
            velocity = Vector3(facing * 17.0, 0, 0)
            # Damage follows the flying body: head/shoulders sweet spot, torso/legs sour spot.
            var tz=preload("res://scripts/impact_tuning.gd")
            # Queried before this tick's 17 m/s move: sweep the head through the tick so contact matches the drawn frame.
            var travel:Vector3=Vector3(velocity.x*delta,0,0)
            var lead:Vector3=global_position+Vector3(facing*1.04,1.22,0)
            var zones:Array=tz.samples(self,"torpedo",facing,[{"region":"tip","a":lead,"b":lead+travel,"radius":0.42},{"region":"body","a":global_position+travel+Vector3(facing*0.15,1.13,0),"b":global_position+travel+Vector3(-facing*0.95,1.42,0),"radius":0.30}])
            SsbClankScript.strike(self, "doge:torpedo", global_position + Vector3(0, 1.0, 0), global_position + Vector3(facing * 0.8, 1.0, 0), 0.9, 14.0)
            for target in get_tree().get_nodes_in_group("fighters"):
                if not can_hit(target) or target in tackle_targets:continue
                for z in zones:
                    if tz.touches(target,z.a,z.b,z.radius).is_empty():continue
                    tackle_targets.append(target)
                    target.receive_hit_from(14.0*z.power, Vector3(facing, 0.3, 0), 5.5*z.power, self)
                    break
            tackle_active = maxf(0, tackle_active - delta)
            if tackle_active <= 0:
                torpedo_phase = "fall"
                torpedo_time = TORPEDO_BRAKE_TIME
        "fall":
            if torpedo_time > 0:
                velocity.x = move_toward(velocity.x, 0, 22 * delta)
        "landing":
            velocity.x = 0
            if torpedo_time <= 0:
                torpedo_phase = "idle"

func _clear_ggb_dust() -> void:
    if is_instance_valid(_ggb_dust):
        _ggb_dust.get_parent().remove_child(_ggb_dust)
        _ggb_dust.queue_free()
    _ggb_dust = null

func _land_character_move() -> void:
    if ggb_combat and ggb_combat.committed(): return
    if not drop_committed:
        return
    if character_id == "ggb":


        if not _ggb_impact_pending: return
        _ggb_impact_pending = false
    else:
        drop_committed = false
    attack_cooldown = 0.65
    landing_lag = 0.65
    attack_flash_time = 0.0
    if _attack_flash:
        _attack_flash.visible = false
    _clear_ggb_dust()
    if character_id == "ggb":
        _ggb_dust = preload("res://scripts/ggb_dust.gd").new()
        _ggb_dust.name = "GGBDustImpact"
        get_parent().add_child(_ggb_dust)
        _ggb_dust.global_position = global_position
    _update_move_visuals()
    for target in get_tree().get_nodes_in_group("fighters"):
        if can_hit(target) and global_position.distance_to(target.global_position) < 2.8:
            target.receive_hit_from(18.0, Vector3(signf(target.global_position.x - global_position.x), 0.8, 0), 6.0, self)

func _directional_hit(hit_damage: float, base_knockback: float, attack_range: float, direction: Vector3, cooldown: float) -> void:



    var contact_direction := direction
    if character_id == "turbofit" and last_move == "GUITAR SWING" and direction == Vector3.UP:
        contact_direction = Vector3(facing, 1.0, 0.0).normalized()
    attack_cooldown = cooldown
    attack_flash_time = 0.18

    var chest := global_position + Vector3.UP
    SsbClankScript.strike(self, "dir:" + last_move, chest + contact_direction * 0.3, chest + contact_direction * attack_range * 0.75, SsbClankScript.CONE_STRIKE_RADIUS, hit_damage)
    if _attack_flash:
        _attack_flash.position = Vector3.UP + direction * attack_range * 0.62
        _attack_flash.scale = Vector3.ONE * (0.65 if hit_damage < 10.0 else 1.0)
    for target in get_tree().get_nodes_in_group("fighters"):
        if not can_hit(target):
            continue
        var offset: Vector3 = target.global_position - global_position
        if absf(offset.z) < 1.5 and offset.length() <= attack_range and offset.normalized().dot(contact_direction) > 0.4:
            var launch := direction
            if absf(direction.y) < 0.5:
                launch.y = 0.35
            target.receive_hit_from(hit_damage, launch, base_knockback, self)

func _handle_blast_zone() -> void:
    lose_stock()
    if stocks > 0:
        _begin_revival()
    else:
        controls_enabled = false
        collision_layer = 0
        collision_mask = 0
        visible = false
        eliminated.emit(self)

func _build_visuals() -> void:
    _frozen_shell = MeshInstance3D.new()
    _frozen_shell.name = "FrozenShell"
    var ice_mesh := CylinderMesh.new()
    ice_mesh.top_radius = 0.48
    ice_mesh.bottom_radius = 0.72
    ice_mesh.height = 2.2
    ice_mesh.radial_segments = 6
    _frozen_shell.mesh = ice_mesh
    _frozen_shell.position.y = 1.05
    var ice_material := StandardMaterial3D.new()
    ice_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    ice_material.albedo_color = Color(0.25, 0.8, 1.0, 0.4)
    ice_material.roughness = 0.2
    _frozen_shell.material_override = ice_material
    _frozen_shell.visible = false
    add_child(_frozen_shell)
    _visual_root = Node3D.new()
    _visual_root.name = "VisualRoot"
    add_child(_visual_root)

    var material := StandardMaterial3D.new()
    material.albedo_color = body_color
    material.metallic = 0.28
    material.roughness = 0.34

    var body := MeshInstance3D.new()
    var body_mesh := CapsuleMesh.new()
    body_mesh.radius = 0.55
    body_mesh.height = 1.65
    body.mesh = body_mesh
    body.material_override = material
    body.position.y = 0.9
    _visual_root.add_child(body)

    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.45
    head_mesh.height = 0.9
    head.mesh = head_mesh
    head.material_override = material
    head.position = Vector3(0.0, 1.95, 0.0)
    _visual_root.add_child(head)

    var accent_material := StandardMaterial3D.new()
    accent_material.albedo_color = Color(0.8, 0.55, 0.25)
    accent_material.metallic = 0.05
    accent_material.roughness = 0.8
    accent_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    if character_id == "teknium":
        var staff := MeshInstance3D.new()
        var staff_mesh := CylinderMesh.new()
        staff_mesh.top_radius = 0.07
        staff_mesh.bottom_radius = 0.07
        staff_mesh.height = 2.35
        staff.mesh = staff_mesh
        staff.material_override = accent_material
        staff.position = Vector3(0.72, 0.9, 0.0)
        staff.rotation.z = -0.18
        _visual_root.add_child(staff)
    elif character_id == "doge_man":
        var ears := MeshInstance3D.new()
        var ears_mesh := BoxMesh.new()
        ears_mesh.size = Vector3(0.9, 0.48, 0.55)
        ears.mesh = ears_mesh
        ears.material_override = accent_material
        ears.position = Vector3(0.0, 2.32, 0.0)
        _visual_root.add_child(ears)

    if character_id == "ggb":
        for placeholder in _visual_root.get_children():
            _visual_root.remove_child(placeholder)
            placeholder.queue_free()
        var ggb_visual = preload("res://scripts/ggb_visual.gd").new()
        ggb_visual.name = "GGBVisual"
        ggb_visual.costume_id = costume_id
        _visual_root.add_child(ggb_visual)
    if character_id == "turbofit":

        for placeholder in _visual_root.get_children():
            if placeholder is MeshInstance3D:
                _visual_root.remove_child(placeholder)
                placeholder.queue_free()
        var turbofit_visual = preload("res://scripts/turbofit_visual.gd").new()
        turbofit_visual.name = "TurboFitVisual"
        turbofit_visual.palette = body_color
        turbofit_visual.costume_id = costume_id
        _visual_root.add_child(turbofit_visual)

    if character_id == "doge_man":

        for placeholder in _visual_root.get_children():
            _visual_root.remove_child(placeholder)
            placeholder.queue_free()
        var doge_visual = preload("res://scripts/doge_visual.gd").new()
        doge_visual.name = "DogeVisual"
        doge_visual.costume_id = costume_id
        _visual_root.add_child(doge_visual)

    if character_id == "teknium":

        for placeholder in _visual_root.get_children():
            _visual_root.remove_child(placeholder)
            placeholder.queue_free()
        var teknium_visual = preload("res://scripts/teknium_visual.gd").new()
        teknium_visual.name = "TekniumVisual"
        teknium_visual.costume_id = costume_id
        _visual_root.add_child(teknium_visual)

    if character_id == "don_piedro":

        for placeholder in _visual_root.get_children():
            _visual_root.remove_child(placeholder)
            placeholder.queue_free()
        var don_visual = preload("res://scripts/don_piedro_visual.gd").new()
        don_visual.name = "DonPiedroVisual"
        _visual_root.add_child(don_visual)
    if character_id == "ice_mage":
        for placeholder in _visual_root.get_children():
            _visual_root.remove_child(placeholder)
            placeholder.queue_free()
        var ice_mage_visual = preload("res://scripts/ice_mage_visual.gd").new()
        ice_mage_visual.name = "IceMageVisual"
        _visual_root.add_child(ice_mage_visual)

    if character_id == "witcheer":
        for placeholder in _visual_root.get_children():
            _visual_root.remove_child(placeholder)
            placeholder.queue_free()
        var witcheer_visual = preload("res://scripts/witcheer_visual.gd").new()
        witcheer_visual.name = "WitcheerVisual"
        witcheer_visual.costume_id = costume_id
        _visual_root.add_child(witcheer_visual)

    if character_id == "mephisto":
        for placeholder in _visual_root.get_children():
            _visual_root.remove_child(placeholder)
            placeholder.queue_free()
        var mephisto_visual = preload("res://scripts/mephisto_visual.gd").new()
        mephisto_visual.name = "MephistoVisual"
        _visual_root.add_child(mephisto_visual)

    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    var pill: Vector2 = BODY_PILL.get(character_id, BODY_PILL_DEFAULT)

    if character_id == "don_piedro": pill *= 0.85
    elif character_id == "bobo" and get_script().resource_path.ends_with("bobo_player.gd"): pill *= 0.90
    shape.radius = pill.x
    shape.height = pill.y
    collision.shape = shape
    collision.position.y = pill.y * 0.5
    add_child(collision)

    var label := Label3D.new()
    label.name = "PlayerLabel"
    label.no_depth_test = true
    label.text = "P%d" % player_index
    if team_id >= 0:
        label.text += " · " + ("A" if team_id == 0 else "B")
    label.pixel_size = 0.012
    label.font_size = 36
    label.outline_size = 8
    label.position = Vector3(0.0, 2.9, 0.0)
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    add_child(label)

    _move_status = Label3D.new()
    _move_status.name = "MoveStatus"
    _move_status.font_size = 28
    _move_status.pixel_size = 0.02
    _move_status.no_depth_test = true
    _move_status.outline_size = 7
    _move_status.position = Vector3(0, 3.5, 0)
    _move_status.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    add_child(_move_status)

    _shield_visual = MeshInstance3D.new()
    var shield_mesh := SphereMesh.new()
    shield_mesh.radius = 1.25
    shield_mesh.height = 2.5
    _shield_visual.mesh = shield_mesh
    var shield_material := StandardMaterial3D.new()
    shield_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    shield_material.albedo_color = Color(0.2, 0.75, 1.0, 0.24)
    shield_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    _shield_visual.material_override = shield_material
    _shield_visual.position.y = 1.0
    _shield_visual.visible = false
    add_child(_shield_visual)

    _sound_orb_visual = Node3D.new()
    _sound_orb_visual.name = "SoundOrb"
    _sound_orb_visual.position = Vector3.UP
    _sound_orb_visual.visible = false
    add_child(_sound_orb_visual)
    var orb_shell := MeshInstance3D.new()
    orb_shell.name = "SphereShell"
    var orb_mesh := SphereMesh.new()
    orb_mesh.radius = SOUND_ORB_RADIUS
    orb_mesh.height = SOUND_ORB_RADIUS * 2.0
    orb_shell.mesh = orb_mesh
    var orb_material := StandardMaterial3D.new()
    orb_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    orb_material.albedo_color = Color(body_color.r, body_color.g, body_color.b, 0.16)
    orb_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    orb_material.emission_enabled = true
    orb_material.emission = body_color
    orb_material.emission_energy_multiplier = 1.6
    orb_shell.material_override = orb_material
    _sound_orb_visual.add_child(orb_shell)
    for ring_name in ["WaveRingX", "WaveRingY", "WaveRingZ"]:
        var ring := MeshInstance3D.new()
        ring.name = ring_name
        var ring_mesh := TorusMesh.new()
        ring_mesh.inner_radius = SOUND_ORB_RADIUS * 0.84
        ring_mesh.outer_radius = SOUND_ORB_RADIUS * 0.9
        ring.mesh = ring_mesh
        var ring_material := orb_material.duplicate()
        ring_material.albedo_color.a = 0.48
        ring.material_override = ring_material
        if ring_name == "WaveRingX":
            ring.rotation.z = PI / 2.0
        elif ring_name == "WaveRingZ":
            ring.rotation.x = PI / 2.0
        _sound_orb_visual.add_child(ring)

    _attack_flash = MeshInstance3D.new()
    _attack_flash.name = "AttackTimingMarker"


    _attack_flash.position.y = 1.0
    _attack_flash.visible = false
    add_child(_attack_flash)
