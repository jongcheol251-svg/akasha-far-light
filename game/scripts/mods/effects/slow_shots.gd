extends ModEffect
## 적의 탄을 느리게 한다(tick). ratio만큼 되돌린다


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var back: float = num(spec, "ratio", entry, 0.5) * ctx["delta"]
	for shot: Projectile in ctx["game"].projectiles:
		var speed: float = shot.spec.get("speed", 10.0) if shot is FoeShot else Balance.DRONE["shot_speed"]
		shot.position -= shot.direction * speed * back
		shot.travelled -= speed * back
