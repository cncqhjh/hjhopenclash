# hjhopenclash

OpenClash/Subconverter 自定义模板与本地规则。

## 第三方规则快照

`rules/blackmatrix7/` 保存了模板所引用的 `blackmatrix7/ios_rule_script` Clash 规则快照，来源提交：

`f9e403a75bbc4bee939c6d8dd766cf78f1b512f3`

这些文件遵循上游 GPL-2.0 许可证，许可证副本见 `rules/blackmatrix7/LICENSE`。

## IPv6 节点组

两个模板均提供以下两个 IPv6 节点组：

- `🌐 IPv6-自动检测`：把普通节点作为检测候选，使用 IPv6-only 地址 `https://ipv6.google.com/generate_204` 每 300 秒检测。只要组内存在检测成功的节点，就从中自动选择低延迟节点；Mihomo 仍会在面板中保留检测失败的候选节点。若全部检测失败，不应继续使用该组。
- `🌐 IPv6-手动`：仅按节点名称中的 `IPv6`、`V6` 或 `IP6` 标记筛选，未匹配时只保留 `REJECT`，避免把普通节点误列入手动组。名称标记由机场提供，仍需自行验证真实性。

Subconverter 的静态正则不能依据运行时健康检查结果动态删除组成员，因此只有自动检测组能以实际 IPv6 连通性决定所用节点；手动组只能依据节点名称筛选。IPv6-only 检测成功表示节点能够访问 IPv6 目标，但不保证所有双栈网站都会采用 IPv6。使用前仍应分别实测 IPv4、IPv6 与 DNS 出口。

AI 服务统一使用 `✨ AI`，默认选择 `美国-自动`，且不提供 `DIRECT`，避免 AI 服务在新配置中意外直连。OpenClash DNS 和自定义规则均应直接引用 `✨ AI`。
