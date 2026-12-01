# XQ-DE72 67.2.F.2.209 音效组件清单（J9110 A14 移植准备）

> 生成日期：2026-11-20
> 本目录只做“内容准备”：组件已从固件镜像中按原路径提取并分类，**未修改任何 port 镜像、未刷机**。
> 原始镜像：`E:\j9110\work\de72\`（由 `XQ-DE72_Customized_CN_67.2.F.2.209\super_X-FLASH-ALL-25B1.sin` 解出）
> 当前 port 基准：`E:\j9110\port\A14_v2\system_v8.img / product_v30.img / vendor_v2.img`
>
> **组件来源规则（用户 2026-11-20 明确要求）**：01–07 的组件全部从上述**原厂 super** 提取。
> `E:\j9110\新建文件夹` 里的两个第三方 DE72 音频 Magisk 模块 **只作分析参考，绝对不得使用其任何文件**。
> 参考分析见 `REFERENCE_ONLY_第三方Magisk模块分析.md`；本目录没有任何组件来自这两个模块。

---

## 0. 先确认固件身份（重要）

你给的型号是 **XQ-DQ72**（Xperia 1 V），但本机磁盘上实际存在的 `.209` 固件是：

| 项目 | 值 |
|---|---|
| 固件目录 | `E:\j9110\XQ-DE72_Customized_CN_67.2.F.2.209`（**XQ-DE72 = Xperia 5 V**） |
| update.xml FINGERPRINT | `Sony/XQ-DE72_CN/XQ-DE72:15/67.2.F.2.209/067002F002020900391840547:user/release-keys` |
| system build.prop | `QSSI-15.1.0-REL-MLC-260820-1420`，`ro.build.version.release=15` |
| odm build.prop id | `ro.odm.build.id=67.2.F.2.209` |
| vendor/odm fingerprint | `Sony/pdx237/pdx237:13/TKQ1.221114.001/YODO-1.2.0-REL-260818-0825`，SDK 33 |
| super 分区 | `super_X-FLASH-ALL-25B1.sin`（3,782,902,272 B） |

说明：这是 **system 15 + vendor 13（SDK 33）的 vendor-freeze 构建**。也就是说下面 vendor 里的 `.so` 是按 Android 13 VNDK 编译的，而当前 J9110 port 的 vendor 是 Android 11（SDK 30），中间差两个 VNDK 级别，移植时这是主要风险来源。

`XQ-DQ72_Customized_CN_67.2.F.2.193` 目录里只有 XperiFirm 的下载元数据，没有真正固件；本机没有 DQ72 `.209`。DQ72 与 DE72 的音频栈基本同源，但 **overlay / 扬声器校准 / 摄像头共用资源不同**。如果你确实要 DQ72 版本，需要重新下载 DQ72 的 super 再提取一遍；本文的组件清单可以直接作为对照表。

---

## 1. 目录结构

```
de72_audio_export/
├─ 01_dolby/               杜比 Atmos / DAP / Dolby Game / VQE / DMS HAL / C2 解码
├─ 02_360ra/               360 Reality Audio + 360 Upmix + Spatializer + HRTF
├─ 03_dsee/                DSEE Ultimate 包装库
├─ 04_windnoise/           智能风噪 DNNR + 变焦降噪 ZNR
├─ 05_soundenhancement/    “音效”设置 UI 及权限（DSEE/Upmix/360/风噪开关）
├─ 06_config/              两份 audio_effects 配置 + audio_policy 片段
├─ 07_selinux/             property/file contexts + sepolicy 片段
├─ 08_current_port_ref/    当前 J9110 A14 port 里的同类文件（版本对照用）
├─ MANIFEST.csv            每个文件的来源/大小/sha256
└─ SHA256SUMS
```

所有文件都保留了原始相对路径（例如 `01_dolby/lib64/soundfx/libswdap.so` 对应固件里的 `/vendor/lib64/soundfx/libswdap.so`）。

---

## 2. 组件清单（按功能）

### 2.1 杜比（Dolby Atmos / DAX3 / DAP）

**应用层（system_ext）**

| 文件 | 包名 / 版本 | 作用 |
|---|---|---|
| `01_dolby/apk/DolbySound.apk` | `com.dolby.daxappui2`，DAX3_3.7，versionCode 35 | 杜比 UI |
| `01_dolby/apk/daxService.apk` | `com.dolby.daxservice`，versionCode 35 | 杜比后台服务，直接绑定 `vendor.dolby.hardware.dms@2.0::IDms` |
| `01_dolby/etc/com.dolby.daxservice.xml` | — | priv-app 权限白名单 |

**音效库（vendor）**

| 文件 | 作用 |
|---|---|
| `lib(64)/soundfx/libswdap.so` | Dolby DAP 主效果（UUID `9d4921da-8225-4f29-aefa-39537a04bcaa`） |
| `lib(64)/soundfx/libswgamedap.so` | Dolby Game DAP |
| `lib(64)/soundfx/libswvqe.so` | Dolby VQE（语音增强） |
| `lib(64)/soundfx/libdlbvol.so` | Dolby Volume listener（postprocess） |
| `lib(64)/libdlbpreg.so` | Dolby 参数注册 |
| `lib(64)/libdapparamstorage.so` | DAP 参数存储 |
| `lib64/libdlbdsservice.so`、`lib64/libdeccfg.so` | DMS 服务端依赖 |
| `lib(64)/vendor.dolby.hardware.dms@2.0.so`、`lib64/...@2.0-impl.so` | HIDL 2.0 接口/实现 |
| `lib64/libcodec2_soft_dolby.so`、`libcodec2_store_dolby.so` | AC3/EAC3/AC4 软件 C2 解码 |

**HAL / 配置**

| 文件 | 作用 |
|---|---|
| `01_dolby/bin/vendor.dolby.hardware.dms@2.0-service` | DMS HAL 服务（user media） |
| `01_dolby/bin/vendor.dolby.media.c2@1.0-service` | 杜比 C2 codec store |
| `01_dolby/etc/vendor.dolby.hardware.dms@2.0-service.rc` | 启动 `/data/vendor/dolby` |
| `01_dolby/etc/vendor.dolby.media.c2@1.0-service.rc` | C2 服务启动 |
| `01_dolby/etc/vendor.dolby.hardware.dms.xml`、`vendor.dolby.media.c2@1.0-service.xml` | VINTF 声明 |
| `01_dolby/etc/dax-default.xml` | DAX 预设/调音（90 KB） |
| `01_dolby/etc/media_codecs_dolby_audio.xml` | 杜比解码器注册 |

需要在 `audio_effects.xml` 增加的条目（DE72 `06_config/audio_effects.xml` 第 77–190 行）：

```xml
<library name="dap" path="libswdap.so"/>
<library name="dvl" path="libdlbvol.so"/>
<library name="gamedap" path="libswgamedap.so"/>
<library name="vqe" path="libswvqe.so"/>

<effect name="dap" library="dap" uuid="9d4921da-8225-4f29-aefa-39537a04bcaa"/>
<effect name="dlb_music_listener" library="dvl" uuid="40f66c8b-5aa5-4345-8919-53ec431aaa98"/>
<effect name="dlb_ring_listener" library="dvl" uuid="21d14087-558a-4f21-94a9-5002dce64bce"/>
<effect name="dlb_alarm_listener" library="dvl" uuid="6aff229c-30c6-4cc8-9957-dbfe5c1bd7f6"/>
<effect name="dlb_system_listener" library="dvl" uuid="874db4d8-051d-4b7b-bd95-a3bebc837e9e"/>
<effect name="dlb_notification_listener" library="dvl" uuid="1f0091e3-6ad8-40fe-9b09-5948f9a26e7e"/>
<effect name="dlb_voice_call_listener" library="dvl" uuid="58d13383-b41d-05df-d94e-bb23db293260"/>
<effect name="gamedap" library="gamedap" uuid="3783c334-d3a0-4d13-874f-0032e5fb80e2"/>
<effect name="vqe" library="vqe" uuid="64a0f614-7fa4-48b8-b081-d59dc954616f"/>
```

并把 `postprocess/music` 改为应用 `dlb_music_listener`（DE72 的做法），否则 Dolby Volume 不生效。

---

### 2.2 360 Reality Audio（360RA）

**应用 / framework（product 与 system_ext）**

| 文件 | 包名 / 版本 | 说明 |
|---|---|---|
| `02_360ra/app/ThreeSixtyRASystem.apk` | `jp.co.sony.threesixtyra.system`，2.1.6（v14） | 360RA 核心服务；写 `/data/vendor/360ra/*`，管理 HRTF |
| `02_360ra/app/ThreeSixtyRASettings.apk` | `jp.co.sony.threesixtyra.settings`，2.1.3（v11） | 360RA 个性化设置；内含 `ear_model.tflite`、`head_model.tflite`、OpenCV、TFLite |
| `02_360ra/app/ThreeSixtyRASystem-pdx237-Overlay.apk` | `jp.co.sony.threesixtyra.system.overlay` | **pdx237（Xperia 5 V）专用**，只提供一个 `raw/alc_speaker.bin`（26 B）扬声器校准；**不要直接搬到 J9110** |
| `02_360ra/framework/com.sony.threesixtyra.audiofx.jar` | — | 360RA AudioEffect control library |
| `02_360ra/etc/com.sony.360ra.xml` | — | 声明 feature `com.sony.360ra` version 2 |
| `02_360ra/etc/com.sony.threesixtyra.audiofx.xml` | — | 注册 framework jar（DE72 指向 `/product/framework/`） |
| `02_360ra/etc/jp.co.sony.threesixtyra.system.xml` | — | priv-app 权限（含 `MODIFY_DEFAULT_AUDIO_EFFECTS`） |
| `02_360ra/etc/default-permissions-360ra.apps.xml` | — | 蓝牙/通知默认权限 |

**音效库（vendor）**

| 文件 | 作用 |
|---|---|
| `lib(64)/soundfx/libtsrspatializer.so` | 360 Spatializer 效果（UUID `93f04452-e4fe-41cc-91fa-e475b6d1d6a0`） |
| `lib(64)/soundfx/libtsrupmix.so` + `lib(64)/libupmix-lib.so` | 360 Upmix（UUID `eced456e-a166-fcf1-5c7b-44a2701daa1c`），输出 13.1.8 / `AUDIO_CHANNEL_OUT_13POINT_360RA` |
| `lib(64)/libtsrspkenhance.so` | XTC 扬声器增强前端 |
| `lib(64)/libXtcApi.so`、`libiVptApi.so`、`libiVptLibC.so`、`libiVptHkiDec.so` | Sony XTC / iVpt HRTF 与系数解码 |
| `02_360ra/etc/XTC_speaker_coef.hki` | 扬声器 XTC 系数（16,608 B） |

`libtsr*` 运行时从 `/data/vendor/360ra/` 读取（这些文件**不在固件里**，由 `ThreeSixtyRASystem` 生成/下载）：

```
/data/vendor/360ra/bluetooth.ba.config
/data/vendor/360ra/bluetooth.hki.config
/data/vendor/360ra/wired.ba.config
/data/vendor/360ra/wired.hki.config
/data/vendor/360ra/speaker.hki.config
/data/vendor/360ra/tunedapp_list
/data/vendor/360ra/upl.music.bin
/data/vendor/360ra/upl.cinema.bin
/data/vendor/360ra/upmix.music.hpp.bin
/data/vendor/360ra/upmix.music.hps.bin
/data/vendor/360ra/upmix.cinema.hpp.bin
/data/vendor/360ra/upmix.cinema.hps.bin
/data/vendor/360ra/alc.360ra.bin
/data/vendor/360ra/alc.speaker.bin
/data/vendor/360ra/personalized.hki
/data/vendor/360ra/standard.hki
/data/vendor/360ra/speaker.hki
```

`audio_effects.xml` 需增加：

```xml
<library name="spatializer" path="libtsrspatializer.so"/>
<library name="upmix" path="libtsrupmix.so"/>
<effect name="spatializer" library="spatializer" uuid="93f04452-e4fe-41cc-91fa-e475b6d1d6a0"/>
<effect name="upmix" library="upmix" uuid="eced456e-a166-fcf1-5c7b-44a2701daa1c"/>
```

另外 DE72 的 `audio_policy_configuration.xml` 有专门的 `spatial output` mixPort（`flags="AUDIO_OUTPUT_FLAG_SPATIALIZER"`），并把它加入所有 output profile 的 `sources`。片段见 `06_config/audio_policy_snippets.txt`。**当前 J9110 A11 vendor 的 audio policy 没有这个端口，这是 360RA/Spatial 的真正门槛。**

---

### 2.3 DSEE Ultimate

| 文件 | 说明 |
|---|---|
| `03_dsee/lib(64)/libsonydseehxwrapper.so` | Sony DSEE HX/Ultimate 包装库；DE72 版按 A13 VNDK 构建 |

关键事实：

- DE72 的 `libar-pal.so`（Qualcomm PAL）依赖它；在 J9110 上则由 `audio.primary.msmnile.so` 直接依赖（A11 的旧版 wrapper）。
- **导出符号不兼容**：
  - A11/J9110：`android::SonyDseeHx::SonyDseeHx(int,int,int)` → `_ZN7android10SonyDseeHxC1Eiii`
  - DE72/A13：`android::SonyDseeHx::SonyDseeHx(int,int,int,int)` → `_ZN7android10SonyDseeHxC1Eiiii`
  - A11 还有 `getHeqCodecType(int)`；DE72 换成了 `getDrxCodecType(int)`。
- 因此 **不能只替换 `.so`**；J9110 的 audio HAL 在加载时会找不到 3 参数构造函数。要上 DSEE Ultimate，必须同时换用支持 4 参数 API 的 audio HAL/PAL，而 `audio.primary.kalama.so` 是 SM8475（taro）平台的 AGM/PAL HAL，不能跑在 J9110（SM8150/msmnile + tinyalsa）上。
- 结论：**DSEE Ultimate 这一项在当前 J9110 A11 vendor 上不可独立移植**。现有 A11 wrapper 仍可提供原来的 DSEE HX；若要 Ultimate，需要改 HAL 或逆向算法，不建议在这次移植中做。

---

### 2.4 智能风噪（Intelligent Wind Noise Reduction / DNNR）

| 文件 | 说明 |
|---|---|
| `04_windnoise/lib64/soundfx/libdnnrwrapper.so` | DNNR 效果库；**只有 64 位**（J9110 audioserver 是 64 位，够用） |
| `04_windnoise/etc/windnoise_reduction.data` | 主模型/数据（530,096 B） |
| `04_windnoise/etc/windnoise_reduction_back.data` | 备份（与主文件同 sha256） |
| `04_windnoise/etc/windnoise_reduction_stat.data` | 统计/状态数据（8,208 B） |
| `04_windnoise/etc/windnoise_reduction_stat_back.data` | 备份（同 sha256） |
| `04_windnoise/lib(64)/soundfx/libznrwrapper.so` | 变焦降噪 ZNR（配套；当前 port 只有 32 位 `lib/soundfx/libznrwrapper.so`，`lib64/soundfx` 里没有） |

`audio_effects.xml` 需增加：

```xml
<library name="dnnr" path="libdnnrwrapper.so"/>
<effect name="DNNR" library="dnnr" uuid="fa3cce18-254f-4573-bcec-6bd279476034"/>
...
<preprocess>
  <stream type="mic"><apply effect="DNNR"/><apply effect="ZNR"/></stream>
  <stream type="camcorder"><apply effect="DNNR"/><apply effect="ZNR"/></stream>
</preprocess>
```

这是四个功能里 **最容易移植** 的一项：标准 SW 预处理效果，不依赖 Sony HAL 专有端口；只要 `libdnnrwrapper.so` 能在 A11 vendor 的 linker namespace 里解析依赖即可。

注意控制通路：`audio_effects.xml` 的 preprocess 会让 DNNR 默认挂到 mic/camcorder；但“设置里的风噪开关”是 SoundEnhancement 通过 `AudioManager.setParameters` 下发的，J9110 A11 audio HAL 是否识别该 Sony 参数需要实测。如果 HAL 不识别，效果可能只能常开/常关，或者需要把参数转发逻辑补进 HAL。

---

### 2.5 音效设置 UI（SoundEnhancement）

| 文件 | 包名 / 版本 | 说明 |
|---|---|---|
| `05_soundenhancement/apk/SoundEnhancement.apk` | `com.sonyericsson.soundenhancement`，A15 构建（v35） | “音效”设置；DSEE / 360 Upmix / 空间音频 / 风噪 / 杜比开关 |
| `05_soundenhancement/apk/ExtendedAudioService.apk` | `com.sonymobile.audioutil`，3.0.0 | 音频路由/相机开关监听（风噪自动策略可能用到） |
| `05_soundenhancement/etc/*.xml` | — | priv-app 权限、默认权限、power-save 例外 |
| `05_soundenhancement/lib64/libAdaptiveEQ_recpp.so` | — | Adaptive EQ（配套） |

**建议保留当前 port 里的 A14 版 SoundEnhancement**（`08_current_port_ref/SoundEnhancement_CT72_A14.apk`）。它在 dex 里已经包含 `dsee_ultimate`、`upmix`、`wind_noise`、`spatial_sound`、`DolbyAudioEffect` 等全部字符串，功能与 DE72 A15 版一致；A15 版 targetSdk 35，放到 A14 system 上没有必要冒兼容风险。

补充：A14/A15 的 SoundEnhancement 里 **只有 Dolby DAP 的 UUID `9d4921da` 是直接引用的**；DSEE / Upmix / Spatializer / 风噪都是通过 `AudioManager.setParameters` / Sony 私有参数控制，所以“库在不在 + HAL 认不认这些参数”比“APK 版本”更关键。

---

## 3. 当前 J9110 A14 port 的现状（对照）

当前镜像：`system_v8.img`（QSSI 14）、`product_v30.img`（CT72 A14）、`vendor_v2.img`（J9110 A11 55.2.A.4.154，SDK 30）。

| 组件 | 当前 port 状态 | DE72 209 提供的升级 |
|---|---|---|
| Dolby DAP 效果 | `vendor/lib(64)/soundfx/libswdap.so`（875 KB / 895 KB，A11 旧版） | 2.22 MB / 2.53 MB 新版 |
| Dolby DMS HAL | **1.0**（`vendor.dolby.hardware.dms@1.0-service`） | **2.0** service + impl + interface |
| Dolby daxService | A14 v34，dex 里绑定的是 **DMS 2.0** | v35 仍绑定 2.0 |
| Dolby Game / VQE / Volume | **缺** `libswgamedap`、`libswvqe`、`libdlbvol`、`libdlbdsservice` | 全有 |
| 360RA 应用 | 有：ThreeSixtyRASystem/Settings 2.1.1（system_ext） | 2.1.6 / 2.1.3 |
| 360RA vendor 库 | **完全没有** `libtsr*` / `libXtcApi` / `libiVpt*` / `XTC_speaker_coef.hki` | 全有 |
| 360RA audio policy | 没有 `spatial output` 端口 | 有 `AUDIO_OUTPUT_FLAG_SPATIALIZER` |
| DSEE | A11 wrapper（201 KB / 156 KB），HAL 直接链接 | A13 wrapper（517 KB / 630 KB），但 API 不兼容 |
| 风噪 DNNR | **缺** lib + 4 个 data；只有 ZNR | 全有 |
| SoundEnhancement | A14 版，功能齐全 | A15 版（target 35） |
| audio_effects.xml | 只有 `sonyeffect`、`dap`（旧）、`ZNR` | `dap/dvl/gamedap/vqe`、`spatializer/upmix`、`DNNR` |

结论：**当前 port 的 UI/应用层基本齐全，缺的是 vendor 侧实现**。最值得先做的是风噪，其次是杜比（DMS 2.0 是 daxService 能工作的前提）；360RA 应用虽在，但缺库且缺 spatial 输出端口；DSEE Ultimate 受 HAL ABI 限制。

---

## 4. 集成点清单（真正改镜像时要动的地方）

### 4.1 文件落位

| 内容 | 目标位置 |
|---|---|
| DolbySound、daxService、SoundEnhancement、ThreeSixtyRASystem | `/system_ext/priv-app/<同名>/`（与当前 CT72 布局一致） |
| ThreeSixtyRASettings | `/system_ext/app/`（当前 CT72 布局）或 `/product/app/`（DE72 布局，二选一） |
| 360RA framework jar | `/system_ext/framework/com.sony.threesixtyra.audiofx.jar`，并确认 permission xml 的 `file=` 指向同一路径 |
| 所有 `vendor/*` | `/vendor/...` 原路径 |
| `audio_effects.xml` | J9110 用 `/vendor/etc/audio_effects.xml`（**不是** DE72 的 `vendor/etc/audio/sku_kalama/`），需要合并而不是整份覆盖 |

### 4.2 必须合并的 XML 条目

见 `06_config/audio_effects.xml`（DE72 原文件）与 `08_current_port_ref/vendor_audio_effects_CT72_A14.xml`（当前 port 原文件）：

1. 替换旧 `dap` library/effect 为新版；
2. 增加 `dvl`、`gamedap`、`vqe` 及对应 effect；
3. 增加 `spatializer`、`upmix`；
4. 增加 `dnnr` + `DNNR`；
5. `postprocess/music` 加 `dlb_music_listener`；
6. `preprocess/mic`、`preprocess/camcorder` 加 `DNNR`。

### 4.3 init / VINTF

- `/vendor/etc/init/vendor.dolby.hardware.dms@2.0-service.rc`
- `/vendor/etc/init/vendor.dolby.media.c2@1.0-service.rc`
- `/vendor/etc/vintf/manifest/vendor.dolby.hardware.dms.xml`
- `/vendor/etc/vintf/manifest/vendor.dolby.media.c2@1.0-service.xml`
- 需要替换当前 port 的 `vendor.dolby.hardware.dms@1.0-service` 及其 rc（1.0 与 2.0 不能同时作为默认 IDms 实例）。

### 4.4 SELinux

`07_selinux/contexts_snippets.txt` 已抽取。至少需要：

- `hal_dms_default` / `hal_dms_default_exec` / `hal_dms_hwservice`
- `/data/vendor/dolby` → `vendor_data_file`
- `/data/vendor/360ra` → `threesixtyra_vendor_data_file`
- `vendor_360ra_prop`、`vendor_360ra_restricted_prop`、`vendor_spatializer_prop`、`threesixtyra_config_prop`
- 相关 `allow hal_audio_default ... 360ra ...` 规则

当前 port 的 vendor 是 A11 策略，DE72 是 A13 策略；**不能整份覆盖 policy**，只能按需合并类型和规则。

### 4.5 属性

DE72 中与这些组件相关的属性上下文：

```
persist.vendor.360ra.
persist.vendor.360ra.debug.tuning.parameter
threesixtyra.upmix.auto.video
vendor.360ra.
vendor.sony_spatializer.suppress.dolby
```

需要在 J9110 的 `vendor_property_contexts` 里补同名类型，否则 360RA/空间音频可能因属性被拒而初始化失败。

### 4.6 签名

- `DolbySound` 使用 `com.dolby.permission.DAXSERVICE`（signature 级），必须与 `daxService` 保持同一签名（两者同固件，成对保留最稳）。
- 360RA / SoundEnhancement 的 priv-app 权限是白名单授权，不依赖平台签名，但 user build 上仍需正确的 `privapp-permissions` XML。
- 如果当前 port 里已有 testkey 重签的同包名 APK，替换时注意不要出现“签名不一致导致更新失败”；要么保留 A14 版，要么把 A15 版重签成与现有包相同的 key。

---

## 5. 移植风险排序（从易到难）

| 优先级 | 项目 | 可行性 | 主要风险 |
|---|---|---|---|
| 1 | 智能风噪 DNNR | 较高 | 仅 64 位；需确认 A11 vendor linker 能解析 `libaudioutils` 等依赖；效果是 SW 预处理，不依赖 spatial 端口 |
| 2 | Dolby（DMS 2.0 + 新 DAP） | 中 | A13 vendor `.so` 跑在 A11 vendor；HIDL 2.0 + libhidlbase/VNDK 兼容；SELinux；C2 解码器涉及 mediacodec |
| 3 | 360 Upmix | 中偏低 | effect 本身是标准库，但输出 `AUDIO_CHANNEL_OUT_13POINT_360RA`，J9110 A11 HAL 未必支持；需要 audio policy 改动 |
| 4 | 360RA Spatializer / 空间音频 | 低 | 需要 `AUDIO_OUTPUT_FLAG_SPATIALIZER` 的 `spatial output` 端口和 HAL 支持；J9110 A11 audio.primary.msmnile 没有；HRTF/数据还依赖 360RA 应用生成 |
| 5 | DSEE Ultimate | 很低（独立移植不可行） | wrapper 构造函数 3→4 参数、`getHeqCodecType`→`getDrxCodecType`，J9110 HAL 不兼容；需要换 taro/kalama HAL，硬件平台不同 |

建议验证顺序：先只加 DNNR（不动 Dolby/360），确认录音/视频风噪开关生效；再单独替换 Dolby 1.0→2.0；最后再评估 360 系列。每步都保留可回滚的 vendor 镜像。

---

## 6. 关于 360RA overlay 和“缺失的 provider”

- DE72 的 `ThreeSixtyRASystem-pdx237-Overlay.apk` 只含 `raw/alc_speaker.bin`，是 **pdx237 扬声器专用**；J9110（griffin）不能直接用。当前 A14 port 也没有这个 overlay，360RA 应用会走默认/运行时生成路径。
- SoundEnhancement 里出现的 `com.sonymobile.ra360.hkiprovider`、`com.sonymobile.ra360.coeftranstool` 是外部 Sony 应用（耳机端 HRTF 工具）的包名，**DE72 固件里没有对应 APK**，不是本次移植的必需组件；缺少时应用会走标准 HRTF 路径。
- 360RA 的 HRTF/个性化文件由 `ThreeSixtyRASystem` 在 `/data/vendor/360ra` 生成，固件里没有现成文件可以拷。

---

## 7. 当前 port 对照文件（08 目录）

| 文件 | 版本 |
|---|---|
| `DolbySound_CT72_A14.apk` | com.dolby.daxappui2，DAX3_3.7，v34（A14） |
| `daxService_CT72_A14.apk` | com.dolby.daxservice，v34（A14，绑定 DMS 2.0） |
| `SoundEnhancement_CT72_A14.apk` | com.sonyericsson.soundenhancement（A14） |
| `ThreeSixtyRASystem_CT72_A14.apk` | jp.co.sony.threesixtyra.system 2.1.1（v9） |
| `ThreeSixtyRASettings_CT72_A14.apk` | jp.co.sony.threesixtyra.settings 2.1.1（v9） |
| `vendor_audio_effects_CT72_A14.xml` | 当前 `/vendor/etc/audio_effects.xml` 原件 |

---

## 8. 复核用命令

```bash
# 重新挂载/查看（WSL，只读）
bash /mnt/e/j9110/work/de72_audio_scan3.sh     # 组件与配置扫描
bash /mnt/e/j9110/work/port_audio_scan.sh       # 当前 port 扫描
bash /mnt/e/j9110/work/de72_audio_export.sh     # 重新导出本目录
bash /mnt/e/j9110/work/de72_audio_finalize.sh   # 重新生成 SHA256SUMS/MANIFEST

# 文件校验
sha256sum -c SHA256SUMS
```

---

## 9. 待确认

1. 你实际要的是 **DQ72（Xperia 1 V）** 的 `.209`，还是本机的 **DE72（Xperia 5 V）** `.209`？两者音频组件同源，但 overlay/校准不同。
2. 360RA 采用“仅应用层+Upmix effect”还是要求完整 Spatializer？后者基本需要 J9110 HAL/audio policy 层面的深度改造。
3. DSEE Ultimate 是否接受“维持现有 DSEE HX（A11 wrapper）”的方案？在不换 audio HAL 的前提下，这是唯一稳妥选择。
4. Dolby 是否必须使用 DAX3.7 新版？如果只是让杜比界面不再报错，最小改动是补 DMS 2.0 service，DAP 效果可先保留旧版做 A/B。

---

## 附录 A：第三方 Magisk 模块参考（只读，禁止使用）

`E:\j9110\新建文件夹` 里有两个 2025-06 的第三方模块：

| 模块 | 覆盖内容 | 关键事实 |
|---|---|---|
| `DolbyAtmos-SonyXperia5V-MagiskModule-20250603001432.zip` | Dolby Atmos/DAP | 自带大量第三方支持库（libhidlbase、libsqlite、libstagefright_foundation、effect HAL impl 等）；README 明确放弃 DSEE Ultimate 和智能风噪，理由是“需要 Xperia Audio HAL” |
| `360RealityAudioUpmix-SonyXperia5V-MagiskModule-20250619141135.zip` | **只有 360 Upmix** | 不含 Spatializer/XTC/iVpt；APK 与 framework jar 是改包；README 承认个性化 HRTF/采样音乐需要 ROM audio HAL/codec 支持 |

详细分析（只读，不落地）：`REFERENCE_ONLY_第三方Magisk模块分析.md`

**规则：**
- 两个模块内的 APK、jar、.so、脚本、sepolicy、support lib **一律不得使用**。
- 本目录 01–07 的组件全部来自原厂 `67.2.F.2.209` super；哈希对比也显示模块内不少文件是改过的（例如 DolbySound/daxService、ThreeSixtyRASystem/Settings、framework jar、32-bit libswdap），不能作为移植基线。
- 可以借鉴的只是“思路”：audio_effects 条目合并/别名、VINTF 注入 DMS 2.0、数据目录初始化、冲突服务处理、bring-up 期的 `ro.control_privapp_permissions=log` 等。

两个模块对可行性判断的佐证：
- Dolby 在 SDK30+ 第三方设备上确实需要补 HIDL/Stagefright/effect HAL 兼容层；
- 360 Upmix 可以单独挂载，但个性化/HRTF 仍受 HAL 限制；
- Spatializer 两个模块都没做，说明它比 Upmix 难得多；
- DSEE Ultimate 与智能风噪被模块作者明确放弃，与我们的 ABI 分析一致。

---

## 附录 B：原厂 Android 11 杜比回退分析（DE72 移植失败时）

> 本附录只做分析；**没有修改设备、没有刷机**。A11 组件已单独放在
> `E:\j9110\work\a11_dolby_fallback_export\`（全部来自原厂 J9110 A11 固件）。

### B.1 结论

当前 J9110 A14 port 的 **vendor 分区已经完整保留原厂 A11 杜比 1.0 栈**，且与 A11 OEM 逐字节一致：

| vendor 文件 | 当前 port 状态 |
|---|---|
| `vendor.dolby.hardware.dms@1.0-service` + impl + interface | 存在且运行中 |
| `lib(64)/soundfx/libswdap.so` | 存在；`dumpsys media.audio_flinger` 显示 `DAP FULL` 已加载 |
| `lib64/libdlbdsservice.so`、`lib(64)/libdapparamstorage.so`、`libstagefrightdolby.so` | 存在 |
| `vendor/etc/dolby/dax-default.xml` | 61,280 B，与 A11 OEM 相同 |
| `vendor/etc/media_codecs_dolby_audio.xml` | 2,495 B，与 A11 OEM 相同 |
| `vendor/etc/audio_effects.xml` | 6,435 B，与 A11 OEM **完全相同** |
| VINTF / SELinux `hal_dms_*` | 已声明 1.0 / 已配置 |

真正不匹配的是 **system 侧 A14 应用**：

- `/system_ext/priv-app/daxService/daxService.apk`（A14 v34）dex 只引用 `vendor.dolby.hardware.dms@2.0::IDms`；
- `dms@1.0` / `V1_0` 在 A14 daxService 里没有可用路径；
- A14 `DolbySound`（`com.dolby.daxappui2`）与 A14 `SoundEnhancement` 使用 `com.dolby.permission.DAXSERVICE`，该权限由 A14 daxService 声明。

### B.2 回退方案

| 当前 A14 | 回退为 A11 OEM |
|---|---|
| `/system_ext/priv-app/daxService/daxService.apk`（v34） | `/system_ext/app/daxService/daxService.apk`（v30，`com.dolby.daxservice`） |
| `/system_ext/priv-app/DolbySound/DolbySound.apk`（`com.dolby.daxappui2`） | `/system_ext/app/DaxUI/DaxUI.apk`（`com.dolby.daxappui`，DAX3_1.1.1.24_r1） |
| A14 SoundEnhancement | **保留 A14**（其 `DolbyEffectActivity` 直接控制 DAP UUID `9d4921da`） |
| vendor DMS 1.0 / libswdap / config | **不动**（已经是 A11 OEM） |

可选：把 OEM A11 的 `dolby_dax.jar` 放回 `/system/framework/`；A11 两个 APK 自带 `com.dolby.dax.*` 类，不是运行必需。

### B.3 为什么可行

- A11/A14 的 `framework-res.apk` 与上述 Dolby APK **使用同一平台证书**：
  `CN=Sony_Ericsson_E_Platform_Signing_Live_864f`，
  SHA-256 `6339375ac295cb0cd22811b97accd40104bd4a0185d4dd2289b81860c15d623c`。
  所以 `INTERACT_ACROSS_USERS_FULL`/`MANAGE_USERS` 等 signature|privileged 权限仍可拿到。
- A11 `daxService` 是 `persistent=true`，放在 system_ext 会作为常驻系统应用启动。
- A11 `DaxUI`/`daxService` 的 dex 自带 `com.dolby.dax.DolbyAudioEffect/DsParams/DsTuning`，不依赖 bootclasspath jar。
- A11 vendor 的 DMS 1.0、VINTF、SELinux、`audio_effects.xml` 全部已在当前 port。
- DAP UUID 在 A11/A14 相同，A14 SoundEnhancement 仍能通过 AudioEffect 控制效果。

### B.4 首次启动清理

```
/data/user/0/com.dolby.daxservice/   ← 删除或 pm clear
/data/vendor/dolby/dap_sqlite3.db    ← 删除
/data/vendor/dolby/dax_sqlite3.db    ← 删除
```

A11 daxService 会重建 `dax_sqlite3.db`。

### B.5 风险

| 风险 | 说明 | 对策 |
|---|---|---|
| `DAP_PARAMS_UPDATE` 契约不同 | A14 SoundEnhancement 监听 `com.dolby.intent.action.DAP_PARAMS_UPDATE`；A11 daxService 未必发送 | 核心开关走 AudioEffect UUID；仅 UI 自动刷新可能不灵，实测确认 |
| `DOLBY_UPDATE_BROADCAST` 权限在 A14 未定义 | A11 DaxUI 使用；A14 framework-res 无声明 | 通常非致命；若日志报错再单独处理，不要改 framework-res 签名 |
| 隐藏 API | A11 应用 target 30，`usesNonSdkApi=true`，平台签名 | 平台签名通常豁免；如被拒再加 `hidden-api-whitelisted-app` sysconfig |
| 数据库不兼容 | v34 → v30 | 首次启动清理 `/data/vendor/dolby/*.db` 与 app data |
| 失去 A14 新 Dolby UI | A11 UI 为 DAX3_1.1.1 | 回退目标是“能用”；A14 SoundEnhancement 仍有 Dolby 页面 |

详细步骤、验证清单、回滚方式：`E:\j9110\work\a11_dolby_fallback_export\README_A11_Dolby_Fallback.md`

### B.6 设备实测（只读）

设备 `QV72077F2Z` 上只做了只读查询，未改动：

- `vendor.dolby.hardware.dms@1.0-service` 在运行；
- `com.dolby.daxservice` v34 在运行；
- `dumpsys media.audio_flinger` 显示 `Library dap / DAP FULL` 已加载；
- 当前 vendor 的 Dolby 文件与 A11 OEM sha256 全部相同。

这说明回退只需要动 system 侧应用，vendor 不用回滚或重做。
