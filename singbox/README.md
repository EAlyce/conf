# sing-box 规则集（SRS）

由仓库根目录 `Rule/*.list` 自动转换生成，与源规则同名：`<名称>.srs` 为编译后的二进制规则集，`<名称>.json` 为 sing-box source 格式源文件。

每小时由 `.github/workflows/singbox.yml` 重新生成并提交；`Rule/` 变更推送后也会触发。转换脚本为 `build_srs.py`，本地手动生成：

```bash
python3 singbox/build_srs.py Rule singbox
```

## 使用

远程规则集（以 Proxy 为例，其余同名替换）：

```json
{
  "route": {
    "rule_set": [
      {
        "type": "remote",
        "tag": "proxy",
        "format": "binary",
        "url": "https://github.com/EAlyce/conf/raw/refs/heads/main/singbox/Proxy.srs",
        "update_interval": "1d"
      }
    ],
    "rules": [
      { "rule_set": "proxy", "outbound": "proxy" }
    ]
  }
}
```

可用规则集：`ai`、`Apple`、`Bilibili`、`cnip`、`Crypto`、`CryptoDraft`、`Douyin`、`FQNovelAdvertising`、`OpenAI`、`Oracle`、`PayPal`、`Proxy`、`Telegram`。

## 转换说明

- `DOMAIN`/`HOST` → `domain`，`DOMAIN-SUFFIX` → `domain_suffix`，`DOMAIN-KEYWORD`/`HOST-KEYWORD` → `domain_keyword`，`DOMAIN-WILDCARD` → `domain_regex`，`IP-CIDR`/`IP-CIDR6` → `ip_cidr`，`AND` 组合 → logical and。
- sing-box 规则集不支持 `IP-ASN` 与 `USER-AGENT`，转换时跳过（OpenAI 3 条、Telegram 5 条 IP-ASN，PayPal 1 条 USER-AGENT）。
- `Rule/geoip.dat` 为二进制 GeoIP 数据，不在此转换范围内。
