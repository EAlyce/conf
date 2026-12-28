# FCM Fix 自定义版

`FCMFix-1.18-ar_202612290311.apk`，包名 `com.github.kr328.simplefcmfix`，版本 1.18-ar（versionCode 10018）。

## 上游来源

- 上游项目：[Kr328/SimpleFCMFix](https://github.com/Kr328/SimpleFCMFix)
- 基于上游提交 `2b0fed8`（Feature: add game allowlist，上游版本 1.15）
- 许可证：MIT，见上游仓库 LICENSE
- 作用：通过 Shizuku 守卫澎湃OS（HyperOS）免墓碑名单 `MILLET_NO_RESTRICT_APP`，防止 PowerKeeper 重建名单时把 GMS 冲掉导致 FCM 推送被冻结；同时为 Play 商店安装的应用自动允许自启动。

## 改动情况

在上游基础上，把以下三个包加入自定义守卫名单，与 GMS 一起处理：

- `com.tencent.mm`（微信）
- `io.nekohasekai.sfa`（sing-box SFA）
- `li.songe.gkd`（GKD）

具体改动（`Applier.java` 新增 `CUSTOM_PACKAGES` 与 `applyCustomPackages`）：

1. 免墓碑名单：三个包与 GMS 一起写入 `MILLET_NO_RESTRICT_APP`，名单被 PowerKeeper 重建冲掉后，事件监听约 1 秒内自动补回；另有 10 分钟看门狗兜底。
2. 自启动：三个包自动设置 AppOps 10008 为 allow，不看安装来源。
3. 电池优化白名单：三个包自动加入 deviceidle 白名单（已在名单中时跳过）。
4. 自启动状态变化时也会重新断言三个包的自启动与电池白名单。
5. 未安装的包自动跳过。
6. 界面文案（中文）改为「自动将 GMS、微信、SFA、GKD 加入免墓碑名单与电池优化白名单，并允许自启动」。
7. 版本号 1.15 → 1.17-ar，versionCode 10015 → 10017。
8. 新增「微信探活」开关：开启后前台服务维持到 long.weixin.qq.com:80 的 TCP 连接，SO_KEEPALIVE 探活空闲 1 秒、间隔 1 秒、次数 10，断线自动重连（退避上限 30 秒），开机/更新后按开关状态自动恢复；不建 TUN、不代理。
9. 探活状态显示：主界面与通知显示已连接/重连中/已停止、目标地址端口、已连接时长、重连次数、最近断开原因；历史记录每条显示守护应用包名。
9. minSdk 33 不变。

签名为自签密钥，与上游原版签名不同：**安装前必须先卸载原版 FCM Fix**，不能直接覆盖安装。装好后授权 Shizuku，打开「启用服务」与「自动配置允许自启动」两个开关。

## 测试方法

1. 安装本 APK，授权 Shizuku，两个开关打开，确认 Shizuku 状态显示 UserService 已就绪。
2. 在 Shizuku 终端（uid 2000）故意把四个包从免墓碑名单删掉：

```sh
cur=$(settings get system MILLET_NO_RESTRICT_APP)
new=$(echo "$cur" | tr ',' '\n' | sed 's/^ *//' | grep -v -E '^(com.google.android.gms|com.tencent.mm|io.nekohasekai.sfa|li.songe.gkd)$' | paste -sd, -)
settings put system MILLET_NO_RESTRICT_APP "$new"
sleep 3
settings get system MILLET_NO_RESTRICT_APP
```

3. 预期：约 1 秒后四个包被自动补回名单末尾；应用内「历史记录」新增一条「应用（事件触发）」。
4. 完整生效情况检查：

```sh
cmd deviceidle whitelist | grep -E 'com.google.android.gms|com.tencent.mm|io.nekohasekai.sfa|li.songe.gkd'
settings get system MILLET_NO_RESTRICT_APP
for p in com.tencent.mm io.nekohasekai.sfa li.songe.gkd; do
  echo "$p $(cmd appops get "$p" 10008 | head -1)"
done
```

预期：四个包都在 deviceidle `user` 白名单与免墓碑名单中，三个自定义包自启动均为 `MIUIOP(10008): allow`。
