# nepkey_scavenge_practical_plugins

适合 scavenge 模式的一些实用性插件。

## 插件列表

| 插件 | 说明 | 版本 |
| --- | --- | --- |
| [scavenge_si_first_slot_random](addons/sourcemod/scripting/scavenge_si_first_slot_random.sp) | 随机化特感首个刷新槽位 | 1.0 |

## 安装

将 `addons/` 目录按相同结构覆盖到服务器的 `left4dead2/addons/` 下即可。

- 编译好的插件放在 `addons/sourcemod/plugins/`
- gamedata 放在 `addons/sourcemod/gamedata/`

---

## scavenge_si_first_slot_random

随机化 scavenge 模式下特感（SI）的第一个刷新槽位。

依赖 [gamedata](addons/sourcemod/gamedata/scavenge_si_first_slot_random.txt)，通过 `LoadFromAddress` / `StoreToAddress` 直接读写 `CDirector` 的 `m_iInfectedFirstSlot`。

### ConVars

| 名称 | 默认值 | 说明 |
| --- | --- | --- |
| `scavenge_si_first_slot_random_mode` | `1` | `0` = 禁用；`1` = 每回合上半场结束时更改；`2` = 只在比赛结束时更改 |
| `scavenge_si_first_slot_random_debug` | `0` | 输出调试信息 |

### 命令

| 命令 | 说明 |
| --- | --- |
| `sm_set_si_first_slot [值]` | 立即设置首个槽位，不填参数则随机取 1~6 |
