$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$templates = @('Clash-hjhFull.ini', 'Clash-cncqhjh.ini')
$candidatePattern = '^(?!.*(剩余|到期|重置|流量|套餐|官网|时间)).*$'
$taggedPattern = '^(?!.*(剩余|到期|重置|流量|套餐|官网|时间)).*(IPv6|IPV6|ipv6|IP6|ip6|V6|v6).*$'
$testUrl = 'https://ipv6.google.com/generate_204'

foreach ($template in $templates) {
    $body = Get-Content -LiteralPath (Join-Path $root $template) -Raw
    $expectedAuto = "custom_proxy_group=🌐 IPv6-自动检测``url-test``$candidatePattern``$testUrl``300"
    $expectedManual = "custom_proxy_group=🌐 IPv6-手动``select``$taggedPattern``[]REJECT"

    if (-not $body.Contains($expectedAuto)) {
        throw "$template IPv6 auto group must test all ordinary nodes through the IPv6-only URL"
    }
    if (-not $body.Contains($expectedManual)) {
        throw "$template IPv6 manual group must include only IPv6-tagged node names"
    }
}

Write-Output 'IPV6_GROUP_VALIDATION_OK'
