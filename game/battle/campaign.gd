extends RefCounted
## Each shift introduces an enemy, then combines it with a counter-pressure.
## Within a pack the first entry is the leader. The rest flank on a shallow arc.
const NAMES := [
	"夜市开张","飞碟来袭","醒狮出巡","疾兔绕月","爆竹连街",
	"狐火千面","飞剪潮","墨雨将至","长钟夜鸣","铜墙铁壁",
	"横行码头","灯楼巡游","鼓阵回响","千面流转","蚀日金乌"
]
const SCOUT := [0,2,3,4,5,11,6,7,12,8,9,34,10,40,13]
const Kind := preload("species.gd").Id
const CHAMPION := [-1,-1,Kind.LION,-1,-1,Kind.FOX,-1,-1,Kind.BELL,-1,-1,Kind.BARGE,-1,Kind.MASK,Kind.CROW]
const GUARDIANS := [Kind.CROW,Kind.FOUNDRY,Kind.PEACOCK,Kind.ORCA,Kind.CONDUCTOR,Kind.HOUND]
const WARDENS := [Kind.BARGE,Kind.BULL,Kind.WEAVER,Kind.STAG,Kind.ENGINE,Kind.ORRERY]
const PARADE := ["灯楼巡游","铸鼎撼地","锦绣千结","极光踏雪","专列进站","星仪连珠"]
const DURATION := [25.0,28.0,40.0,26.0,28.0,34.0,29.0,28.0,35.0,29.0,30.0,34.0,31.0,32.0,38.0]
const INTERVAL := [0.63,0.46,0.35,0.34,0.30,0.32,0.28,0.265,0.28,0.245,0.23,0.25,0.22,0.21,0.27]
const LIFE_SCALE := [1.0,1.12,1.20,1.50,1.71,1.77,2.17,2.41,2.57,2.97,3.29,3.46,4.00,4.22,4.35]
const CHAMPION_HP := [0,0,1330,0,0,5200,0,0,9700,0,0,13900,0,17600,40500]
const PAYOUT := [33,37,40,43,46,48,50,52,55,58,60,62,65,68,70]
# Fifth position of a large formation. Give each wave a distinct pressure
# from the flank without changing the headcount or the pack's cadence.
const ESCORT := [0,0,0,1,4,1,4,6,5,8,9,8,9,1,6]
const PACKS := [
	[0,0,0,1], [0,1,0,2,0,1], [0,1,0,2,0],
	[4,0,1,4,0,2], [5,0,4,1,5,2], [0,5,4,0,1,2],
	[6,0,4,1,6,5,0], [7,0,1,4,7,6,0,5], [0,1,7,0,5,2,4],
	[8,4,1,0,2,5,6,7,0], [9,4,8,0,1,7,9,6,5,2],
	[8,1,4,0,9,5,6,2,0,7], [10,0,1,7,4,6,5,9,8,2],
	[9,7,2,4,1,10,5,6,8,0,4,1], [4,0,1,0,7,9,5,0,6,2,0,8]
]

const District := preload("district.gd")
const Site := preload("stations.gd").Site
# One of every two local leaders joins the guardian's current attack style.
# The other continues rotating through the local roster.
const ESCORTS := [
	[Kind.TOP,Kind.SPARROW,Kind.SKEWER],
	[Kind.SCARAB,Kind.KILN,Kind.APE],
	[Kind.FROG,Kind.MOTH,Kind.MANTIS],
	[Kind.SKATER,Kind.WALRUS,Kind.RAY],
	[Kind.STAMP,Kind.COURIER,Kind.CRANE],
	[Kind.SQUID,Kind.JELLY,Kind.SANDS],
]

# Local coordinates of a large pack. Positive depth trails its leader.
static func formation(site: int,index: int) -> Vector2:
	var row := (index+1)/2
	var wing := 1 if index%2 else -1
	match site:
		Site.FORGE: return Vector2(wing*row*0.96,row*0.89) # armored wedge
		Site.LOTUS: return Vector2(wing*row*1.43,-0.12*row*row) # crescent
		Site.POLAR: return Vector2(wing*(1.48+0.32*(row%2)),(row-1)*1.4) # paired skaters
		Site.RAIL: return Vector2([0,1.29,-1.29][index%3],1.32*(index/3)) # three tracks
		Site.RIFT: return Vector2.RIGHT.rotated(index*2.4)*sqrt(index)*1.26
	return Vector2(wing*row*1.12,0)

static func champion(site: int,wave: int) -> int:
	if wave==14: return GUARDIANS[site]
	return WARDENS[site] if wave==11 else CHAMPION[wave]

# Campaign opponents use their encounter's HP budget. The loose training
# spawn's fallback value is never shown as the health of a named opponent.
static func champion_health(kind: int) -> int:
	if kind in GUARDIANS: return CHAMPION_HP[14]
	var wave := 11 if kind in WARDENS else CHAMPION.find(kind)
	return CHAMPION_HP[wave] if wave>=0 else 0

static func scout(site: int,wave: int) -> int:
	return champion(site,wave) if CHAMPION[wave]>=0 else SCOUT[wave]

static func shift(site: int,wave: int) -> String:
	if wave==14: return preload("encounter.gd").NAMES[GUARDIANS[site]]
	return PARADE[site] if wave==11 else NAMES[wave]

static func flank(site: int,wave: int,group: int,original: int) -> int:
	# One extra local in selected packs. A regional leader never gets a
	# second specialist, and champion waves use a sparser cadence.
	if wave<3 or group%5==3: return original
	var stride := 5 if CHAMPION[wave]>=0 else (3 if wave<6 else 2)
	if group%stride!=1: return original
	var options: Array = District.LOCAL[site]
	var unlocked := mini(options.size(),1+(wave-2)/2)
	var pick: int = options[(group/stride+wave+1)%unlocked]
	# Keep the two support units occasional and avoid mass splitting.
	if pick in [Kind.SKEWER,Kind.FROG,Kind.CRANE] and (group/stride)%2==0:
		pick = options[(group/stride+wave+2)%unlocked]
	return pick

static func leader(site: int,wave: int,group: int,original: int,tier := -1) -> int:
	# One landmark encounter at a time during the first three waves. District
	# leaders replace ordinary spawns and leave pack size and loot budgets intact.
	if wave<2 or group%5!=3:
		return original
	var region := site if site<District.LOCAL.size() else (site+wave)%District.LOCAL.size()
	if wave==14 and tier>=0 and group%10==3:
		return ESCORTS[region][tier]
	var options: Array = District.LOCAL[region]
	var unlocked := mini(options.size(),1+(wave-2)/2)
	return options[(group/5+wave)%unlocked]

static func arrive(wave: int) -> float:
	return 1.15 if wave == 14 else (9.0 if wave == 2 else 5.0)

static func pack_size(wave: int, group: int) -> int:
	if wave == 0:
		return 3 if group % 6 == 2 else 1
	if wave <= 2:
		return 4 if group % 3 == 2 else 1
	if group % 7 == 4:
		return 4 + wave / 3
	return 1 + int(group % 2 == 0) + int(wave >= 7 and group % 3 == 0) + int(wave >= 11)
