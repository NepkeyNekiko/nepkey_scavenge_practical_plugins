# nepkey_scavenge_practical_plugins

适合 Scavenge 模式的一些实用性插件。

## 目录结构

每个插件一个独立文件夹，文件夹内自带完整的 `left4dead2/` 目录和说明文档。使用时把该文件夹下的 `left4dead2` 覆盖到服务器根目录即可，互不影响。

```
<插件名>/
├── README.md          本插件的说明（用法、ConVars、命令）
└── left4dead2/
    └── addons/sourcemod/
        ├── scripting/  源码
        ├── gamedata/   gamedata
        └── plugins/    编译好的 smx
```

## 插件列表

| 插件 | 说明 | 版本 |
| --- | --- | --- |
| [scavenge_si_first_slot_random](scavenge_si_first_slot_random) | 随机化特感起始索引 | 1.0 |

## 注意事项

- 库中smx使用1.11编译。
