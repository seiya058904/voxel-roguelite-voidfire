extends "../v2/soundcheck.gd"
## The existing six-gun cue/background capture plus the new on-hit voices.
## Exercise dense overlapping victims and the shared strike cooldown.
func _clock(tick: int) -> void:
	super(tick)
	var j := tick-276
	if j<0 or j>=322: return
	for i in 6:
		if j%PERIOD[i]!=0: continue
		for target in 3:
			var key := "critical" if j%60==0 and target==0 else "hit"
			mixer.combat(key,7+4*i,2,-1,Vector3(i*2.4-6,0,1),i)
