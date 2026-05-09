extends Resource
class_name ReincarnationInheritance

## 轮回继承数据

# 继承的经验加成
var exp_bonus: float = 0.0

# 继承的属性加成
var stat_bonuses: Dictionary = {}

# 继承的武功记忆（部分）
var remembered_martial_arts: Array[String] = []

# 继承的金钱比例
var gold_inheritance_rate: float = 0.1

# 轮回次数
var reincarnation_count: int = 0

# 前世成就
var past_achievements: Array[String] = []
