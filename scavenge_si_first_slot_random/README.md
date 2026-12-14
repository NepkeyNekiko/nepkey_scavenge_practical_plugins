# scavenge_si_first_slot_random

解决 Scavenge 模式下，不换图就不会随机化 SI 起始索引的问题（即允许每回合的第一波 SI 配置随机化）。

## 安装

将本文件夹下的 `left4dead2` 覆盖到服务器根目录即可。

```
left4dead2/addons/sourcemod/scripting/  scavenge_si_first_slot_random.sp
left4dead2/addons/sourcemod/gamedata/   scavenge_si_first_slot_random.txt
left4dead2/addons/sourcemod/plugins/    scavenge_si_first_slot_random.smx
```

`smx` 使用 SourceMod 1.11 编译。

依赖 gamedata，通过 `LoadFromAddress` / `StoreToAddress` 直接读写 `CDirector` 的 `m_iInfectedFirstSlot`。

## ConVars

| 名称 | 默认值 | 说明 |
| --- | --- | --- |
| `scavenge_si_first_slot_random_mode` | `1` | `0` = 禁用；`1` = 在每回合的上半场更改；`2` = 只在比赛结束，要重赛前更改 |
| `scavenge_si_first_slot_random_debug` | `0` | 输出调试信息 |

## 命令

| 命令 | 说明 |
| --- | --- |
| `sm_set_si_first_slot [值]` | 立即设置 SI 起始索引，不填参数则随机取 1~6 |
