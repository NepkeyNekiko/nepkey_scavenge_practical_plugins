# scavenge_tank_available

允许清道夫模式像对抗模式一样，有完整的Tank机制。

## 外部依赖

- DHooks（SourceMod 1.11 及以上版本已自带）
- left4dhooks
- builtinvotes

## 安装

- 共4个文件
```
left4dead2/addons/sourcemod/gamedata/scavenge_tank_available.txt
left4dead2/addons/sourcemod/plugins/scavenge_tank_available.smx
left4dead2/addons/sourcemod/translations/scavenge_tank.phrases.txt
left4dead2/addons/sourcemod/data/scavenge_tanks.txt
```

## ConVars

| 名称 | 默认值 | 说明 |
| --- | --- | --- |
| `scavenge_tank_debug` | `0` | 输出调试信息 |
| `scavenge_tank_ai_unlock` | `1` | Tank 玩家被 bot 接管时是否解锁得分 |

## 命令

| 命令 | 说明 | 类型 |
| --- | --- | --- |
| `sm_tank` | 查看当前回合的目标桶数 | Player Command |
| `sm_voteboss <数值>` | 上半场投票设置出克桶数 | Player Command |
| `sm_votetank <数值>` | 同 `sm_voteboss` | Player Command |

## 数据

`data/scavenge_tanks.txt` 读取该文件，按配置预设Tank生成数据

`l4d2lib` / `confogl` 若加载有confogl，mapinfo.txt中 **存在的键值** 将拥有更高的覆盖优先级

- 键值说明
- `tankpos`：Tank生成坐标，缺失或为`{0.0,0.0,0.0}`时该地图将不会产生Tank
- `maxscore` / `minscore`：目标桶数的上限与下限，缺失时使用默认值（70% / 3）


