# scavenge_tank_available

当一方得分达到随机目标桶数时，在预设位置生成 Tank，并锁定场上得分直到 Tank 死亡。

## 外部依赖

- DHooks（SourceMod 1.11 及以上版本已自带）
- left4dhooks
- colors
- builtinvotes
- l4d2util
- l4d2lib（可选）
- readyup（可选，用于在准备面板显示目标分数）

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
| `sm_tank` | 查看当前回合的目标桶数 | Server Command |
| `sm_voteboss <数值>` | 上半场投票设置出克桶数 | Server Command |
| `sm_votetank <数值>` | 同 `sm_voteboss` | Server Command |

## 数据文件

`data/scavenge_tanks.txt` 按地图配置 Tank 生成数据：

```
"TankDatas"
{
    "c1m4_atrium"
    {
        "tankpos"   "-3520 -3300 854.03"
        "minscore"  "5"
        "maxscore"  "15"
    }
}
```

- `tankpos`：Tank 生成坐标，缺失或为零向量时该地图不启用本插件
- `minscore` / `maxscore`：目标桶数的上下限，省略时分别取 `3` 和 `向上取整(目标桶数 * 0.7)`
