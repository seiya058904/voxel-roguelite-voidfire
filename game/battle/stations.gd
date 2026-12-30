extends RefCounted
## A station remains fixed through shopping, upgrades and replay.
enum Site { MARKET, FORGE, LOTUS, POLAR, RAIL, RIFT }
const NAMES := ["月面夜市","赤霄铸城","青莲泽","极光冰港","云樱环线","星渊之眼"]
const KEYS := [&"moon",&"forge",&"lotus",&"polar",&"rail",&"rift"]
const ARRIVAL := ["夜市开张","点燃炉心","暮雨初歇","破冰启航","列车进站","跨越星门"]
const MOTTO := ["月门下，铜鲤巡河","熔金流过龙口，锻锤不息","孢光起落，潮生花开","冰帆穿过极光，星环校时","末班悬轨驶入霓虹花海","群星坠入引力透镜"]
const COLORS := [Color("ffbc6b"),Color("ff904a"),Color("55edd2"),Color("9ce6ff"),Color("ffa0c7"),Color("bb9cff")]
const SHAFTS := [Vector3(0.043,0.29,0.42),Vector3(0.36,0.16,0.12),Vector3(0.061,0.27,0.217),
	Vector3(0.118,0.34,0.41),Vector3(0.32,0.16,0.27),Vector3(0.29,0.074,0.43)]
const DUST := [1.0,0.76,0.83,0.71,0.39,0.084]
const LIGHT := [Color("ffe2cb"),Color("ffddbe"),Color("fff2db"),Color("efe4fe"),Color("ffdde5"),Color("ffe0d6")]
const RIM := [Color("90c3ff"),Color("8ebaff"),Color("47f4c3"),Color("73cdff"),Color("66d8ff"),Color("b48aff")]
const FOG := [Color("1b5085"),Color("384d82"),Color("1b6671"),Color("517baf"),Color("663b78"),Color("372e69")]
