# scavenge_early_end

在 Scavenge 模式下，当回合胜负已定时提前结束该回合。

## 外部依赖

- DHooks（SourceMod 1.11 及以上版本已自带）

## 安装

- 共3个文件
```
left4dead2/addons/sourcemod/gamedata/scavenge_early_end.txt
left4dead2/addons/sourcemod/plugins/scavenge_early_end.smx
left4dead2/addons/sourcemod/translations/scavenge_early_end.phrases.txt
```

## ConVars

| 名称 | 默认值 | 说明 |
| --- | --- | --- |
| `scavenge_early_end_enable` | `1` | 是否启用插件 |
| `scavenge_early_end_print` | `1` | 提前结束回合时是否在聊天栏提示原因 |

## 提前结束条件

在每回合下半场，满足以下任一条件时提前结束回合：

1. 上半场分数达到目标，且下半场经过时间已超过上半场用时
2. 上半场未达到目标，下半场达到相同分数且用时更短
3. 上半场未灌油，且下半场存活时间比上半场长
