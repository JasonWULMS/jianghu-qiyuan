extends Resource
class_name ChildData

## 子女数据

var child_id: String = ""
var child_name: String = ""
var gender: int = 0  # 0=男 1=女
var age: int = 0
var birth_year: int = 0

# 继承的属性倾向
var inherited_stats: Dictionary = {}

# 成长阶段
var growth_stage: int = 0  # 0=婴儿 1=儿童 2=少年 3=成年

# 与父母的关系
var relation_father: int = 50
var relation_mother: int = 50

# 是否可继承
var can_inherit: bool = true
