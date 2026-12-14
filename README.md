# hjhopenclash

OpenClash/Subconverter 自定义模板与本地规则。

## 第三方规则快照

`rules/blackmatrix7/` 保存了模板所引用的 `blackmatrix7/ios_rule_script` Clash 规则快照，来源提交：

`f9e403a75bbc4bee939c6d8dd766cf78f1b512f3`

这些文件遵循上游 GPL-2.0 许可证，许可证副本见 `rules/blackmatrix7/LICENSE`。

## IPv6 节点组

两个模板均提供 `🌐 IPv6-自动检测` 与 `🌐 IPv6-手动`。要让面板只列出实测通过的节点，请在运行 OpenClash 的路由器上启用[本地筛选脚本](openclash/ipv6_groups.rb)。只更新订阅不会安装脚本。

### 启用实测筛选

适用于内联 `proxies`、支持 inline 和 file 代理集的 Mihomo，以及带 Ruby 3.2+、YAML、curl 和本机 HTTP 控制接口的 OpenClash。先备份原覆写脚本。将 `ipv6_groups.rb` 放到 `/etc/openclash/custom/`，在 `openclash_custom_overwrite.sh` 的节点修复完成后、最终 `exit 0` 前插入以下代码。把示例文件名换为需要启用的配置名，随后重启 OpenClash。

```sh
if [ "$1" = "/tmp/示例.yaml" ]; then
  ruby -E UTF-8 /etc/openclash/custom/ipv6_groups.rb "$1" || logger -t openclash "IPv6 preparation failed"
fi
```

- 每次生成运行配置时重建检测名单，保留原订阅文件和其他策略组。Mihomo 启动后逐节点向 `https://[2606:4700:4700::1111]/cdn-cgi/trace` 发起 HTTPS HEAD 请求，每 300 秒复测。使用 IPv6 字面地址可以排除目标域名回退 IPv4。通过 TLS 校验并收到 200–499 响应即表明可达，包括重定向和拒绝 HEAD 的情况。
- 脚本每 15 秒读取该目标的最近一次检测，仅保留延迟为正且不超过 360 秒的有效结果。两组共用 `IPv6-verified`，自动组选低延迟节点，手动组供自行选择。初次等待、控制接口异常或全部失败时只保留 `REJECT`，走这两组的流量将被拒绝。若脚本进程退出，名单会停止刷新。
- 该测试只验证到指定 IPv6 目标的 HTTPS 连通性。域名解析、其他网站的 IPv6 出口和 UDP 需分别验证。检测用代理集 `v6-scan-*` 会列出全部候选，请勿作为已通过的名单使用。
- `/etc/openclash/proxy_provider/ipv6-verified.yaml` 含本地节点凭据，请勿上传或分享。撤销时恢复备份的覆写脚本，移除 `/tmp/oc-v6-generation` 使本地进程退出，重启 OpenClash 后清理本脚本及生成的代理集文件。

### 仅使用静态模板

未安装本地脚本时，自动组仍列出候选并使用 `https://ipv6.google.com/generate_204` 测速，手动组按名称中的 IPv6、V6 或 IP6 标记筛选。Subconverter 的名称正则无法按实测结果增删成员。

AI 服务统一使用 `✨ AI`，默认选择 `美国-自动`，且不提供 `DIRECT`，避免 AI 服务在新配置中意外直连。OpenClash DNS 和自定义规则均应直接引用 `✨ AI`。
