# FCM Fix 自定义版

`FCMFix-1.26-ar_202612300959.apk`，包名 `com.github.kr328.simplefcmfix`，版本 1.26-ar（versionCode 10026）。

## 上游来源

- 上游项目：[Kr328/SimpleFCMFix](https://github.com/Kr328/SimpleFCMFix)
- 基于上游提交 `2b0fed8`（Feature: add game allowlist，上游版本 1.15）
- 许可证：MIT，见上游仓库 LICENSE
- 作用：通过 Shizuku 守卫澎湃OS（HyperOS）免墓碑名单 `MILLET_NO_RESTRICT_APP`，防止勾选应用被冻结；不设置任何应用的自启动。

## 改动情况

在上游基础上，自定义守卫名单由用户在「全部应用」列表勾选（应用名+包名，带搜索与筛选，已勾选排前面），勾选状态持久化；默认全不勾，用户勾了才守护，未勾选不守护。

具体改动（`Applier.java` 的 `applyCustomPackages` 读取勾选名单）：

1. 免墓碑名单：勾选的包写入 `MILLET_NO_RESTRICT_APP`，名单被 PowerKeeper 重建冲掉后，事件监听约 1 秒内自动补回；另有 10 分钟看门狗兜底。
2. 自启动：不设置。勾选包与 Play 商店 FCM 应用都不写 AppOps 自启动；仅清除 stopped 状态（unstop），使被强停的应用能接收推送。
3. 电池优化白名单：勾选的包自动加入 deviceidle 白名单（已在名单中时跳过）。
4. 自启动状态变化时重新断言勾选包的免墓碑名单与电池白名单（只读监听，不改自启动）。
5. 未安装的包自动跳过。
6. 全部应用列表每行带勾选框，勾选即加入守卫名单，取消即移出。
7. 版本号 1.26-ar，versionCode 10026。
8. 新增「微信探活」开关：开启后前台服务同时维持 12 条到微信服务器的 TCP 连接（long/short/extshort/szlong/szshort/shlong/shshort/minorlong/minorshort.weixin.qq.com 与 longcloud/shortcloud.weixin.com），SO_KEEPALIVE 探活空闲 1 秒、间隔 1 秒、次数 10，断线自动重连（退避上限 30 秒），开机/更新后按开关状态自动恢复；不建 TUN、不代理。
9. 探活状态显示：主界面完整逐条列出 12 个目标（不截断，页面可滚动）的已连接/重连中、已连接时长、重连次数，通知显示汇总已连接 x/12；历史记录每条显示守护应用包名。
10. minSdk 33 不变。
11. 主界面下方新增可收缩/展开的「守护包名」栏目：动态列出当前守护涉及包名（勾选名单与 FCM 应用，与历史记录同源），每行包名+勾选框，勾选即加入同一份守护名单，默认不勾。
12. 守护严格按勾选收窄：只守护勾选应用，GMS 也不默认守护、勾选才守护；未勾选 GMS 时不进免墓碑名单/电池白名单/aurogon 豁免/game allowlist，不 unfreeze/reconnect，历史记录不列，已写入条目会被移除；未勾选 FCM 应用不进 aurogon 广播豁免、免墓碑名单与电池白名单（已在名单中的会被移除），历史记录只列实际守护包名。
13. 主界面「启用服务」说明文案：守护勾选应用，加入免墓碑名单与电池优化白名单。
14. 主界面新增「封禁 FCM」开关（默认关）：开启后通过 Shizuku 执行 pm disable-user 停用 GMS 并 force-stop，FCM 推送全停，Play 商店、Google 登录、定位等依赖 GMS 的功能受影响；关开关 pm enable 恢复。开关状态回读 GMS 实际 enabled 状态显示，操作失败回滚并提示原因。

签名为自签密钥，与上游原版签名不同：**安装前必须先卸载原版 FCM Fix**，不能直接覆盖安装。装好后授权 Shizuku，打开「启用服务」开关，并在「全部应用」勾选要守护的应用（默认全不勾）。

## 测试方法

1. 安装本 APK，授权 Shizuku，打开启用服务并勾选要守护的应用，确认 Shizuku 状态显示 UserService 已就绪。
2. 在 Shizuku 终端（uid 2000）故意把勾选的包从免墓碑名单删掉：

```sh
cur=$(settings get system MILLET_NO_RESTRICT_APP)
new=$(echo "$cur" | tr ',' '\n' | sed 's/^ *//' | grep -v -E '^(com.google.android.gms|com.tencent.mm|li.songe.gkd)$' | paste -sd, -)
settings put system MILLET_NO_RESTRICT_APP "$new"
sleep 3
settings get system MILLET_NO_RESTRICT_APP
```

3. 预期：约 1 秒后四个包被自动补回名单末尾；应用内「历史记录」新增一条「应用（事件触发）」。
4. 完整生效情况检查：

```sh
cmd deviceidle whitelist | grep -E 'com.google.android.gms|com.tencent.mm|li.songe.gkd'
settings get system MILLET_NO_RESTRICT_APP
for p in com.tencent.mm li.songe.gkd; do
  echo "$p $(cmd appops get "$p" 10008 | head -1)"
done
```

预期：勾选包都在 deviceidle `user` 白名单与免墓碑名单中；自启动不被本应用修改。
