# 便捷工具

基于 Harmony 的《欧陆风云4》1.37.5 单人模组。从屏幕右下角的面板按钮栏打开「便捷工具」，使用全国批量操作：

- **取消直辖州**：遵守原版检查，保留首都所在州及其他不符合条件的州。完整核心按原版规则变为领地核心。
- **设立直辖州**：州内任一自有省份加入贸易公司，就跳过整个州。按州内自有省份的总发展度从高到低尝试；发展度相同时优先新增行政容量少的州，再按州标识稳定排序。放不下就跳过，继续尝试后面的州。不补完整核心，不预留容量。
- **焚掠**：遵守原版的资格、代价、收益和冷却规则。
- **开启转移贸易 / 取消转移贸易**：按稳定标签顺序遍历属国，结合实时独立倾向与互动增量预测，仅在不会导致属国达到不忠阈值的前提下批量开启转移贸易；取消转移贸易则会忽略忠诚度一键关闭全部已开启转移贸易的属国。

点击后自动暂停并立即执行，不提供预览或二次确认。执行结束保持暂停。条件不满足的对象会跳过；结束后只显示一行带操作名的数量摘要，悬浮查看原因。州管理、征服处置与属国管理分组排列；关闭按钮和 Esc 可关闭窗口。切换玩家国家或游戏会结束本次批量操作。读档和扩展重载后不恢复未完成的操作。

提供简体中文、繁体中文、日文、韩文、英文，其他玩家语言使用英文。不支持多人游戏。

## 依赖与本地使用

需要 [和鸣（Harmony）](https://steamcommunity.com/sharedfiles/filedetails/?id=3850559443) **1.2.0 或更新版本**（[GitHub](https://github.com/KisinTheFlame/eu4-harmony)），并按和鸣的说明安装其 `version.dll`。同属和鸣生态的另一款推荐作品：[区域战斗（Regional Combat）](https://steamcommunity.com/sharedfiles/filedetails/?id=3850559487)（[GitHub](https://github.com/KisinTheFlame/eu4-regional-combat)）。

在 Paradox 启动器播放集中启用「便捷工具」（和鸣本体不需要放进播放集）。本地使用时，把 `mod/` 作为本地 Paradox 模组与 Harmony 一起启用。模组不申请敏感能力，不含原生代码，也不覆盖原版游戏规则。

使用配套 Harmony 命令行工具运行测试：

```powershell
eu4-harmony test mod
```

`mod/eu4-harmony/lua/batch.lua` 实现有限的批量操作规则，`main.lua` 负责窗口和游戏生命周期。测试以能力返回值驱动相同代码，并在 Harmony 的模拟游戏中运行扩展。

范围见[已确认设计](docs/design.md)，验证结果和局限见[测试记录](docs/testing.md)，工坊发布流程见[workshop/README.md](workshop/README.md)，版本记录见 [CHANGELOG.md](CHANGELOG.md)，英文说明见 [README.md](README.md)。

## 开源协议

基于 [MIT License](LICENSE) 开源。
