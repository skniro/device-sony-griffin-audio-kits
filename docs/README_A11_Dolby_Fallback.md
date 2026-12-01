# 原厂 Android 11 杜比分析 + DE72 移植失败时的回退方案

> 生成：2026-11-20。**本目录只做分析与组件准备，未修改任何 port 镜像、未刷机。**
> 规则：所有组件来自**原厂 J9110 Android 11 固件**；`E:\j9110\新建文件夹` 的第三方 Magisk 模块只读参考，禁止使用。

---

## 1. 结论先行

**DE72 杜比不是“必须”移植。** 当前 J9110 A14 port 的 vendor 分区已经完整保留了原厂 Android 11 的杜比 1.0 栈，而且与 A11 OEM **逐字节一致**：

- `vendor.dolby.hardware.dms@1.0-service`（运行中）
- `libswdap.so`（DAP FULL，效果已加载）
- `libdlbdsservice.so`、`libdapparamstorage.so`、`libstagefrightdolby.so`
- `vendor/etc/dolby/dax-default.xml`
- `vendor/etc/media_codecs_dolby_audio.xml`
- `vendor/etc/audio_effects.xml`（与 A11 OEM 完全相同）

出问题的只是 **system 侧的 A14 杜比应用**：

- `/system_ext/priv-app/daxService/daxService.apk`（A14 v34）dex 只引用 `vendor.dolby.hardware.dms@2.0::IDms`，**没有 V1_0 引用**；
- `/system_ext/priv-app/DolbySound/DolbySound.apk`（A14 `com.dolby.daxappui2`）配套的是 A14 UI；
- 当前 vendor 只有 DMS **1.0**，所以 A14 daxService 的 DMS 2.0 绑定路径不可用。

**回退方案**：把 system 侧换回原厂 A11 的 `DaxUI` + `daxService` 这一对，保留 A14 `SoundEnhancement`。vendor 完全不动。

---

## 2. 原厂 A11 杜比栈

来源：`E:\j9110\J9110_Customized_TW_55.2.A.4.332-R5C\j9110system\system_X-FLASH-ALL-A2CD.img`（J9110 A11 OEM system）
vendor 对照：`E:\j9110\work\a11\vendor_X-FLASH-ALL-A2CD.img`（J9110 A11 OEM vendor）

### 2.1 应用层（system）

| 文件 | 包名 | 版本 | 签名 |
|---|---|---|---|
| `/system/app/DaxUI/DaxUI.apk` | `com.dolby.daxappui` | DAX3_1.1.1.24_r1，v30，targetSdk 30 | Sony_Ericsson_E_Platform_Signing_Live_864f |
| `/system/app/daxService/daxService.apk` | `com.dolby.daxservice` | v30，targetSdk 30 | 同上 |
| `/system/framework/dolby_dax.jar` | — | 20,145 B | — |
| `/system/app/SoundEnhancement/SoundEnhancement.apk` | `com.sonyericsson.soundenhancement` | A11 | 同上 |

A11 `daxService` 的关键 manifest 属性：

- `android:persistent="true"`
- `android:usesNonSdkApi="true"`
- `DaxService`：`exported=true`，`singleUser=true`，action `com.dolby.daxuser.DaxService`
- uses-permission：`MODIFY_AUDIO_SETTINGS`、`INTERACT_ACROSS_USERS_FULL`、`MANAGE_USERS`
- dex 里绑定的是 `vendor.dolby.hardware.dms@1.0::IDms`（`V1_0` 4 次，`V2_0` 0 次）

A11 `DaxUI`：`usesNonSdkApi=true`，uses-permission：`BLUETOOTH`、`MODIFY_AUDIO_SETTINGS`、`com.dolby.permission.DOLBY_UPDATE_BROADCAST`。

两个 APK 的 dex **自带 `com.dolby.dax.DolbyAudioEffect/DsParams/DsTuning` 类**，所以 `dolby_dax.jar` 不是它们运行所必需；jar 仍按 OEM 保留为可选。

### 2.2 vendor 层（当前 port 已具备，未改动）

| 文件 | 大小 | 说明 |
|---|---|---|
| `vendor/bin/hw/vendor.dolby.hardware.dms@1.0-service` | 11,656 B | DMS 1.0 HAL |
| `vendor/lib64/vendor.dolby.hardware.dms@1.0-impl.so` | 39,024 B | 实现 |
| `vendor/lib(64)/vendor.dolby.hardware.dms@1.0.so` | 121,120 / 167,344 B | 接口 |
| `vendor/lib/soundfx/libswdap.so` | 875,148 B | DAP 效果（32 位） |
| `vendor/lib64/soundfx/libswdap.so` | 895,720 B | DAP 效果（64 位） |
| `vendor/lib64/libdlbdsservice.so` | 385,520 B | DMS 依赖 |
| `vendor/lib(64)/libdapparamstorage.so` | 17,120 / 24,616 B | DAP 参数存储 |
| `vendor/lib(64)/libstagefrightdolby.so` | 7,360 / 15,776 B | 杜比解码胶水 |
| `vendor/etc/dolby/dax-default.xml` | 61,280 B | DAX 预设 |
| `vendor/etc/media_codecs_dolby_audio.xml` | 2,495 B | AC3/EAC3/AC4 注册 |
| `vendor/etc/audio_effects.xml` | 6,435 B | `dap` library/effect + `sonyeffect` + `ZNR` |

已核对：当前 `port/A14_v2/vendor_v2.img` 里上述文件的 sha256 与 A11 OEM **全部相同**；`audio_effects.xml` 也完全相同。

### 2.3 A11 VINTF / SELinux

- `vendor/etc/vintf/manifest.xml` 已声明 `vendor.dolby.hardware.dms` **1.0** `IDms/default`。
- `vendor_file_contexts`：`vendor.dolby.hardware.dms@1.0-service` → `hal_dms_default_exec`。
- `vendor_hwservice_contexts`：`vendor.dolby.hardware.dms::IDms` → `hal_dms_hwservice`。
- 当前 vendor 两者都在。

---

## 3. 当前设备实测（只读查询）

设备 `QV72077F2Z` 当前跑的是 A14 system + A11 vendor：

```
ro.build.version.release=14
ro.vendor.build.version.release=11
ro.vendor.dolby.dax.version=DAX3_3.7.0.8_r1
ro.vendor.sony.effect.dolby_atmos=true

ps: media 1377  vendor.dolby.hardware.dms@1.0-service
    u0_a269 4960 com.dolby.daxservice
```

`dumpsys media.audio_flinger`：

```
Library dap
  path: /vendor/lib/soundfx/libswdap.so
  DAP FULL / Dolby Laboratories, Inc.
  UUID: 9d4921da-8225-4f29-aefa-39537a04bcaa
```

说明：

- DMS 1.0 服务和 DAP effect **都能正常加载**；
- A14 daxService v34 进程在跑，但它只认 DMS 2.0，管理路径与 vendor 不匹配；
- `ro.vendor.dolby.dax.version=DAX3_3.7.0.8_r1` 是当前系统/构建设置，A11 OEM 没有这个属性；A11 OEM 的 system build.prop 是 `persist.sony.effect.dolby_atmos=true`（A11 SoundEnhancement 用）。A11 daxService/DaxUI 不读这两个属性。

---

## 4. 为什么不能只把 A14 daxService 降级到 DMS 1.0

A14 `daxService` dex：

- `V1_0`：2 次（非 DMS 调用）
- `dms/V1_0` / `dms@1.0`：0
- `V2_0`：8 次，`dms@2.0`：5 次

也就是 **A14 daxService 没有 DMS 1.0 的代码路径**。同时：

- A14 `daxService` 声明 `com.dolby.permission.DAXSERVICE`（protectionLevel normal）；
- A14 `DolbySound`（daxappui2）和 A14 `SoundEnhancement` 都 uses 该权限；
- A11 `daxService` **不声明** `DAXSERVICE`，它和 A11 `DaxUI` 用的是另一套 `DOLBY_UPDATE_BROADCAST` 约定。

所以最干净的降级是 **A11 应用成对替换**，而不是 A14 UI 配 A11 service。

---

## 5. 回退方案（推荐）

### 5.1 替换关系

| 当前 A14 | 回退为 A11 OEM |
|---|---|
| `/system_ext/priv-app/daxService/daxService.apk`（com.dolby.daxservice v34） | `/system_ext/app/daxService/daxService.apk`（v30） |
| `/system_ext/priv-app/DolbySound/DolbySound.apk`（com.dolby.daxappui2） | `/system_ext/app/DaxUI/DaxUI.apk`（com.dolby.daxappui） |
| A14 SoundEnhancement | **保留 A14**（其 `DolbyEffectActivity` 直接操作 DAP UUID） |
| vendor DMS 1.0 / libswdap / dax-default / audio_effects | **不动**（已经是 A11 OEM） |

可选：`/system/framework/dolby_dax.jar`（OEM A11）一起放入；不是这两个 APK 运行所必需，但保持 OEM 完整性。

### 5.2 为什么可行

- 四个 APK 与 A11/A14 `framework-res.apk` 的签名证书**完全相同**：
  `CN=Sony_Ericsson_E_Platform_Signing_Live_864f`，
  SHA-256 `6339375ac295cb0cd22811b97accd40104bd4a0185d4dd2289b81860c15d623c`。
  所以 `INTERACT_ACROSS_USERS_FULL`、`MANAGE_USERS` 等 signature/privileged 权限在 A14 上仍可拿到。
- A11 `daxService` 是 `persistent=true`，放在 system_ext 会作为常驻系统应用启动。
- A11 应用自带 `com.dolby.dax.*` 类，不依赖 bootclasspath 上的 `dolby_dax.jar`。
- A11 vendor 的 DMS 1.0、VINTF、SELinux、`audio_effects.xml` 全部已在当前 port 中。
- DAP UUID 在 A11/A14 相同（`9d4921da-8225-4f29-aefa-39537a04bcaa`），A14 SoundEnhancement 仍能直接控制效果。

### 5.3 具体落位

在 `system_v8.img` 的 system_ext 里：

```
移除:
  /system_ext/priv-app/daxService/        (A14 v34)
  /system_ext/priv-app/DolbySound/        (A14 daxappui2)

加入:
  /system_ext/app/daxService/daxService.apk
  /system_ext/app/DaxUI/DaxUI.apk

可选:
  /system/framework/dolby_dax.jar
```

> 也可以放回 OEM 的 `/system/app/...`；本文用 `system_ext/app` 是为了少动 system 分区。
> A11 `daxService` 是平台签名，不需要 privapp-permissions 白名单；如果后续把它放进 `priv-app`，再补 `INTERACT_ACROSS_USERS_FULL`/`MANAGE_USERS` 白名单。

### 5.4 首次启动清理

A14 v34 与 A11 v30 的 DAP 数据库不同，必须清一次旧数据：

```
/data/user/0/com.dolby.daxservice/          ← 删除（或 pm clear com.dolby.daxservice）
/data/vendor/dolby/dap_sqlite3.db           ← 删除
/data/vendor/dolby/dax_sqlite3.db           ← 删除
```

建议用一次性 init 脚本或首次启动脚本处理；A11 daxService 会重建 `dax_sqlite3.db`。

### 5.5 不需要改的

- `vendor` 任何文件（DMS 1.0、libswdap、dax-default、media_codecs、audio_effects.xml）
- SELinux vendor 策略（`hal_dms_*` 已存在）
- VINTF（已声明 1.0）
- A14 SoundEnhancement / 360RA / 风噪相关文件

---

## 6. 风险与对策

| 风险 | 说明 | 对策/判断 |
|---|---|---|
| `DAP_PARAMS_UPDATE` 广播契约不同 | A14 SoundEnhancement 注册了 `com.dolby.intent.action.DAP_PARAMS_UPDATE`；A11 daxService 未必发送 | 核心开关走 AudioEffect UUID，仍可用；仅“外部改动后 UI 自动刷新”可能不灵。实测确认 |
| `com.dolby.permission.DOLBY_UPDATE_BROADCAST` 在 A14 上未定义 | A11 DaxUI 使用它；A14 framework-res 没有对应声明 | 该权限只影响广播接收，通常非致命；若日志报权限问题，可后续用一个极小的 OEM/自建权限声明处理（不要改 framework-res 签名） |
| 隐藏 API 限制 | A11 应用 targetSdk 30、`usesNonSdkApi=true`，且平台签名 | 平台签名应用通常豁免；若 logcat 出现 hidden API denial，再加 `hidden-api-whitelisted-app` sysconfig（`com.dolby.daxappui`、`com.dolby.daxservice`） |
| 数据/数据库不兼容 | v34 → v30 | 首次启动清理 `/data/vendor/dolby/*.db` 与 app data |
| A11 DaxUI 的 QS Tile | Android 13/14 TileService 行为变化 | 不影响主功能；不显示就忽略 |
| 失去 A14 DolbySound 的新 UI/功能 | A14 是 DAX3_3.7 UI，A11 是 DAX3_1.1.1 | 回退目标是“能用”；A14 SoundEnhancement 里仍有 Dolby 页面 |
| A11 SoundEnhancement 不推荐 | targetSdk 29，且会丢 A14 的 360RA/Upmix/风噪 UI | 只作为最后备选，已放在 `optional/`，默认不用 |

---

## 7. 验证清单（实机）

1. `ps -A | grep vendor.dolby.hardware.dms` → 1.0-service 在跑。
2. `ps -A | grep com.dolby.daxservice` → v30 进程在跑（注意确认 codePath 是 `/system_ext/app/daxService`）。
3. `dumpsys media.audio_flinger | grep -A6 "Library dap"` → `DAP FULL` 已加载。
4. 打开 SoundEnhancement 的 Dolby 页面，开/关 Dolby，观察 `DolbyEffect On status cached` 从 off 变 on。
5. `logcat | grep -iE "dax|dolby|avc"` 无持续 denial / service not found。
6. 播放音乐/视频，确认 Dolby 开关有听感差异；重启后设置保留。

---

## 8. 回滚

把 A11 两个 APK 移除，恢复：

```
/system_ext/priv-app/daxService/daxService.apk   (A14 v34)
/system_ext/priv-app/DolbySound/DolbySound.apk   (A14 v34)
```

vendor 未改动，无需回滚 vendor。清一次 `/data/vendor/dolby/*.db` 与 app data。

---

## 9. 文件来源

- `DaxUI.apk`、`daxService.apk`、`dolby_dax.jar`、`SoundEnhancement_A11.apk`：
  来自 `J9110_Customized_TW_55.2.A.4.332-R5C\j9110system\system_X-FLASH-ALL-A2CD.img`（J9110 A11 OEM）。
- `vendor_ref/*`、`etc/audio_effects.xml`：
  来自 `work/a11/vendor_X-FLASH-ALL-A2CD.img`（J9110 A11 OEM），仅作对照；当前 port 的 vendor 已逐字节相同。
- 没有任何文件来自 `新建文件夹` 的两个第三方 Magisk 模块；参考分析见
  `E:\j9110\work\de72_audio_export\REFERENCE_ONLY_第三方Magisk模块分析.md`。

> 备注：A11 应用当前取自 TW 55.2.A.4.332；当前 port 的 A11 vendor 是 CN 55.2.A.4.154。两者 Dolby 应用同属 J9110 A11 平台、同签名。若要求严格同 CN 版本，可用 `unsin.exe` 解 `J9110_Customized_CN_55.2.A.4.154-R12C\system_X-FLASH-ALL-A2CD.sin` 后对比/替换；目前未做。
