# HANDOFF — J9110 A14 音效组件移植准备（2026-11-20）

> 给下一个 AI：本文只记录“准备工作”。**本次没有修改任何 port 镜像、没有刷机**。
> 详细清单见 `E:\j9110\work\de72_audio_export\README_音效组件清单与移植说明.md`。
> 主线的相机/系统交接见 `E:\j9110\HANDOFF_NEXT_AI_20261120.md`，与此文互不覆盖。

---

## 0. 一句话状态

已从 **XQ-DE72 67.2.F.2.209** 固件中按原路径提取了杜比、360 Reality Audio、360 Upmix、DSEE Ultimate、智能风噪所需的全部组件，分类放在 `E:\j9110\work\de72_audio_export`（197 MB，含 MANIFEST/SHA256SUMS），并完成了与当前 J9110 A14 port 的差异/可行性分析。**尚未写回镜像，尚未实机验证。**

---

## 1. 最重要的前提：型号不对

用户要求的是 **XQ-DQ72**（Xperia 1 V），但本机实际存在的 `.209` 固件是：

```
E:\j9110\XQ-DE72_Customized_CN_67.2.F.2.209   ← XQ-DE72 = Xperia 5 V
```

`E:\j9110\XQ-DQ72_Customized_CN_67.2.F.2.193` 里只有 XperiFirm 下载元数据（`FILE_*`），没有固件。
本机 **没有 DQ72 的 `.209`**。

源固件身份（已核对）：

| 项 | 值 |
|---|---|
| update.xml FINGERPRINT | `Sony/XQ-DE72_CN/XQ-DE72:15/67.2.F.2.209/067002F002020900391840547:user/release-keys` |
| system | `QSSI-15.1.0-REL-MLC-260820-1420`，release 15 |
| odm build.id | `67.2.F.2.209` |
| vendor/odm | `YODO-1.2.0-REL-260818-0825`，release **13**，SDK **33**，fingerprint `pdx237:13` |
| super 源 | `super_X-FLASH-ALL-25B1.sin`（3,782,902,272 B） |

结论：这是 **system 15 + vendor 13（SDK 33）的 vendor-freeze 构建**。下面的 vendor `.so` 都是按 Android 13 VNDK 编译的，而当前 J9110 port 的 vendor 是 Android 11（SDK 30）——这是移植的最大风险来源。

如果用户坚持要 DQ72：需要先下载 DQ72 的 super，再按本文件的脚本重新提取；DQ72 与 DE72 音频栈同源，但 overlay / 扬声器校准 / 部分资源不同。

---

## 2. 源码/产物位置

### 2.1 原始解包（临时、很大，可能被清理）

```
E:\j9110\work\de72\
├─ super_X-FLASH-ALL-25B1.img      14.5 GB（unsin 解出的 raw super）
├─ oem_X-FLASH-ALL-25B1.img        3.2 GB
├─ lp\                             lpunpack.py 解出的逻辑分区
│  ├─ system_a.img                 1,022,455,808 B
│  ├─ product_a.img                1,419,051,008 B
│  ├─ system_ext_a.img             1,344,839,680 B
│  ├─ vendor_a.img                 1,872,121,856 B
│  ├─ odm_a.img                    24,657,920 B
│  ├─ system_dlkm_a.img
│  └─ vendor_dlkm_a.img
└─ extract\                        先前为节电优能/CTA 提取的 APK
```

挂载方式：WSL `Ubuntu-22.04`，`mount -o loop,ro`，挂载点是 `/mnt/de72/{system,product,system_ext,vendor,odm}`。
**WSL 挂载在实例空闲/退出后会消失**，每条命令都要在同一个脚本里重新 mount。不要假设挂载还在。

### 2.2 稳定产物（给移植用）

```
E:\j9110\work\de72_audio_export\
├─ README_音效组件清单与移植说明.md    ← 先读这个
├─ MANIFEST.csv                        每个文件的来源/大小/sha256
├─ SHA256SUMS
├─ 01_dolby\                           Dolby Atmos / DAP / Game / VQE / DMS 2.0 / C2
├─ 02_360ra\                           360RA 应用 + Spatializer + Upmix + XTC/iVpt + HRTF
├─ 03_dsee\                            libsonydseehxwrapper.so
├─ 04_windnoise\                       libdnnrwrapper.so + 4 个 data + znr
├─ 05_soundenhancement\                SoundEnhancement / ExtendedAudioService
├─ 06_config\                          DE72 audio_effects.xml、当前 port 原件、audio_policy 片段
├─ 07_selinux\                         property/file contexts + sepolicy 片段
└─ 08_current_port_ref\                当前 port 的同类 APK（版本对照）
```

所有文件保留固件内相对路径，例如：
`01_dolby/lib64/soundfx/libswdap.so` ↔ `/vendor/lib64/soundfx/libswdap.so`。

### 2.3 当前 port 对照基线（只读挂载过）

```
E:\j9110\port\A14_v2\system_v8.img      QSSI 14
E:\j9110\port\A14_v2\product_v30.img    CT72 A14
E:\j9110\port\A14_v2\vendor_v2.img      J9110 A11 55.2.A.4.154，SDK 30
```

注意：主线 V5 准备用 `vendor_v3.img`；本次对照用的是 v2。v3 主要加相机 Scudo/闪光垫片，音频部分预计相同，但真正改 vendor 前应重新扫一遍 v3。

---

## 3. 组件清单（移植时直接照这个找）

### 3.1 杜比

APK（system_ext）：
- `DolbySound.apk` — `com.dolby.daxappui2`，DAX3_3.7，versionCode 35
- `daxService.apk` — `com.dolby.daxservice`，versionCode 35；**dex 里绑定 `vendor.dolby.hardware.dms@2.0::IDms`**

Native（vendor）：
- `lib(64)/soundfx/libswdap.so` — DAP 主效果（UUID `9d4921da-8225-4f29-aefa-39537a04bcaa`）
- `lib(64)/soundfx/libswgamedap.so` — Dolby Game
- `lib(64)/soundfx/libswvqe.so` — Dolby VQE
- `lib(64)/soundfx/libdlbvol.so` — Dolby Volume listener
- `lib(64)/libdlbpreg.so`、`lib(64)/libdapparamstorage.so`
- `lib64/libdlbdsservice.so`、`lib64/libdeccfg.so`
- `lib(64)/vendor.dolby.hardware.dms@2.0.so`、`lib64/...@2.0-impl.so`
- `lib64/libcodec2_soft_dolby.so`、`libcodec2_store_dolby.so`

HAL/配置：
- `vendor/bin/hw/vendor.dolby.hardware.dms@2.0-service`
- `vendor/bin/hw/vendor.dolby.media.c2@1.0-service`
- `vendor/etc/init/vendor.dolby.hardware.dms@2.0-service.rc`
- `vendor/etc/init/vendor.dolby.media.c2@1.0-service.rc`
- `vendor/etc/vintf/manifest/vendor.dolby.hardware.dms.xml`
- `vendor/etc/vintf/manifest/vendor.dolby.media.c2@1.0-service.xml`
- `vendor/etc/dolby/dax-default.xml`
- `vendor/etc/media_codecs_dolby_audio.xml`
- `system_ext/etc/permissions/com.dolby.daxservice.xml`

### 3.2 360 Reality Audio / 360 Upmix

应用/framework：
- `ThreeSixtyRASystem.apk` — `jp.co.sony.threesixtyra.system` 2.1.6（v14）
- `ThreeSixtyRASettings.apk` — `jp.co.sony.threesixtyra.settings` 2.1.3（v11），内含 `ear_model.tflite`、`head_model.tflite`、OpenCV、TFLite
- `ThreeSixtyRASystem-pdx237-Overlay.apk` — **pdx237 专用，只含 `raw/alc_speaker.bin`，不要直接搬到 J9110**
- `com.sony.threesixtyra.audiofx.jar`
- `com.sony.360ra.xml`、`com.sony.threesixtyra.audiofx.xml`、`jp.co.sony.threesixtyra.system.xml`、`default-permissions-360ra.apps.xml`

Native（vendor）：
- `lib(64)/soundfx/libtsrspatializer.so` — Spatializer（UUID `93f04452-e4fe-41cc-91fa-e475b6d1d6a0`）
- `lib(64)/soundfx/libtsrupmix.so` + `lib(64)/libupmix-lib.so` — 360 Upmix（UUID `eced456e-a166-fcf1-5c7b-44a2701daa1c`）
- `lib(64)/libtsrspkenhance.so`
- `lib(64)/libXtcApi.so`、`libiVptApi.so`、`libiVptLibC.so`、`libiVptHkiDec.so`
- `vendor/etc/XTC_speaker_coef.hki`

运行时数据（固件里没有，由 ThreeSixtyRASystem 生成/下载到 `/data/vendor/360ra/`）：
```
bluetooth.ba.config / bluetooth.hki.config
wired.ba.config / wired.hki.config
speaker.hki.config / tunedapp_list
upl.music.bin / upl.cinema.bin
upmix.music.hpp.bin / upmix.music.hps.bin
upmix.cinema.hpp.bin / upmix.cinema.hps.bin
alc.360ra.bin / alc.speaker.bin
personalized.hki / standard.hki / speaker.hki
```

audio_effects 条目：`spatializer`、`upmix`。
audio policy：DE72 有 `mixPort name="spatial output" flags="AUDIO_OUTPUT_FLAG_SPATIALIZER"`，片段在 `06_config/audio_policy_snippets.txt`。

### 3.3 DSEE Ultimate

- `lib(64)/libsonydseehxwrapper.so`
- DE72 版由 `libar-pal.so`（Qualcomm PAL）依赖；J9110 上由 `audio.primary.msmnile.so` 直接依赖 A11 旧版。
- **ABI 不兼容（已用 `nm -D` 核实）**：
  - A11/J9110：`SonyDseeHx(int,int,int)` → `_ZN7android10SonyDseeHxC1Eiii`，另有 `getHeqCodecType(int)`
  - DE72/A13：`SonyDseeHx(int,int,int,int)` → `_ZN7android10SonyDseeHxC1Eiiii`，改为 `getDrxCodecType(int)`
- 因此 **不能只替换 `.so`**；J9110 HAL 会缺 3 参数构造符号。换 `audio.primary.kalama.so` 也不可行（taro/SM8475 的 AGM/PAL HAL，不是 msmnile/SM8150 + tinyalsa）。
- 结论：**DSEE Ultimate 在当前 J9110 A11 vendor 上不能独立移植**，除非改 HAL 或逆向算法。现有 A11 wrapper 仍提供原 DSEE HX。

### 3.4 智能风噪（DNNR）

- `vendor/lib64/soundfx/libdnnrwrapper.so`（**只有 64 位**；J9110 audioserver 是 64 位）
- `vendor/etc/windnoise_reduction.data`
- `vendor/etc/windnoise_reduction_back.data`（与主文件同 sha256）
- `vendor/etc/windnoise_reduction_stat.data`
- `vendor/etc/windnoise_reduction_stat_back.data`
- 配套 `lib(64)/soundfx/libznrwrapper.so`（当前 port 只有 32 位 `lib/soundfx/libznrwrapper.so`，`lib64/soundfx` 没有）

audio_effects 条目：
```xml
<library name="dnnr" path="libdnnrwrapper.so"/>
<effect name="DNNR" library="dnnr" uuid="fa3cce18-254f-4573-bcec-6bd279476034"/>
...
<preprocess>
  <stream type="mic"><apply effect="DNNR"/><apply effect="ZNR"/></stream>
  <stream type="camcorder"><apply effect="DNNR"/><apply effect="ZNR"/></stream>
</preprocess>
```
注意：设置里的开关是 SoundEnhancement 通过 `AudioManager.setParameters` 下发的，J9110 A11 audio HAL 是否识别这个 Sony 参数需实机验证；不识别时可能只能常开/常关。

### 3.5 设置 UI

- `SoundEnhancement.apk` — `com.sonyericsson.soundenhancement`，A15 构建 v35（targetSdk 35）
- `ExtendedAudioService.apk` — `com.sonymobile.audioutil` 3.0.0
- 权限/sysconfig/AdaptiveEQ 见 `05_soundenhancement`

**建议保留当前 port 的 A14 版 SoundEnhancement**（`08_current_port_ref/SoundEnhancement_CT72_A14.apk`）。已核实 A14 版 dex 里同样有 `dsee_ultimate`、`upmix`、`wind_noise`、`spatial_sound`、`DolbyAudioEffect` 等全部字符串；功能不缺，A15 版没必要。

关键控制通路：A14/A15 SoundEnhancement 里**只有杜比 DAP UUID `9d4921da` 是直接引用的**；DSEE / Upmix / Spatializer / 风噪都通过 `AudioManager.setParameters` / Sony 私有参数控制。所以“库在不在 + HAL 认不认参数”比 APK 版本更关键。

### 3.6 第三方模块参考（只读，禁止使用）

用户 2026-11-20 明确要求：`E:\j9110\新建文件夹` 里的两个第三方 DE72 音频 Magisk 模块，**只能用于分析参考，绝对不能使用其中的任何文件；实际移植内容必须全部来自原厂包**。

两个模块：

- `DolbyAtmos-SonyXperia5V-MagiskModule-20250603001432.zip`（v1.2，2025-06-03）
- `360RealityAudioUpmix-SonyXperia5V-MagiskModule-20250619141135.zip`（2025-06-19）

它们能提供的“参考信息”：

1. **Dolby 模块**在非 Xperia / 老 vendor 上跑 DMS 2.0，需要额外补：`libhidlbase`、`libstagefright_foundation`、`libsqlite`、`android.hardware.audio.effect@{2.0..7.0}-impl.so`、`libstagefright_soft_{ac4,ddp}dec` 等兼容层；并通过 VINTF 注入 DMS 2.0、SELinux live 规则、`ro.control_privapp_permissions=log` 防卡开机。
2. **Dolby 模块 README 明确放弃 DSEE Ultimate 和智能风噪**，理由是需要 Xperia audio HAL 支持——与我们的 DSEE ABI 分析一致。
3. **360 模块只做 Upmix**（`libtsrupmix` + `libupmix-lib`），不含 `libtsrspatializer` / `libXtcApi` / `libiVpt*`，也没有 spatial output audio policy；其 README 承认个性化 HRTF 需要 ROM audio HAL、采样音乐需要 codec 支持。
4. **360 模块的 APK 和 framework jar 是改包**（sha256 与 OEM 不同；jar 16,660 B vs OEM 7,789 B），Dolby 模块的 DolbySound/daxService 和部分 32-bit 库也 DIFF。这正是不能使用模块文件的原因。
5. 可以借鉴的只是通用思路：audio_effects 条目用 `dap_mod`/`upmix_mod` 别名合并、VINTF 注入、`/data/vendor/{dolby,360ra}` 初始化、冲突服务处理。**不要照抄其脚本或 sepolicy。**

详细只读分析：`E:\j9110\work\de72_audio_export\REFERENCE_ONLY_第三方Magisk模块分析.md`

**出处约束**：本交接 01–07 的组件全部由 `work/de72` 的原厂镜像提取（`de72_audio_export.sh` 只读 `/mnt/de72`）；没有复制任何模块文件。

### 3.7 原厂 Android 11 杜比回退分析（DE72 失败时）

用户要求：如果 DE72 杜比移植失败，就降级回原厂 A11 杜比；**只加入分析，不动设备**。

已完成分析（只读；设备 `QV72077F2Z` 未改动）：

- 当前 port 的 **vendor 分区已经完整保留 A11 OEM 杜比 1.0 栈**，与 A11 OEM **逐字节一致**：
  `vendor.dolby.hardware.dms@1.0-service`、`lib(64)/soundfx/libswdap.so`、`libdlbdsservice.so`、
  `libdapparamstorage.so`、`libstagefrightdolby.so`、`vendor/etc/dolby/dax-default.xml`、
  `media_codecs_dolby_audio.xml`、`audio_effects.xml`（6435 B，与 A11 OEM 完全相同）。
- 设备上 `vendor.dolby.hardware.dms@1.0-service` 在运行，`dumpsys media.audio_flinger` 显示
  `Library dap / DAP FULL` 已加载。
- 不匹配的是 system 侧 A14 应用：A14 `daxService` v34 只引用 `dms@2.0` / `V2_0`，没有 `V1_0` 路径；
  A14 `DolbySound` / `SoundEnhancement` 使用 `com.dolby.permission.DAXSERVICE`（由 A14 daxService 声明）。
- 回退方案：把 A14 `daxService` + `DolbySound` 换成原厂 A11 `daxService` + `DaxUI`（成对），
  **保留 A14 SoundEnhancement**；vendor 完全不动。
- 可行性关键：A11/A14 `framework-res.apk` 与 Dolby APK 使用同一平台证书
  `CN=Sony_Ericsson_E_Platform_Signing_Live_864f`（SHA-256 `6339375a...`），signature|privileged 权限仍可用；
  A11 daxService 是 `persistent=true`；A11 APK 自带 `com.dolby.dax.*` 类，不依赖 bootclasspath jar。
- 需要首次启动清理：`/data/user/0/com.dolby.daxservice`、`/data/vendor/dolby/{dap,dax}_sqlite3.db`。
- 已知风险：A14 SoundEnhancement 的 `DAP_PARAMS_UPDATE` 广播契约与 A11 daxService 不同；
  `DOLBY_UPDATE_BROADCAST` 权限在 A14 framework-res 未定义（通常非致命）；隐藏 API；
  数据库版本；失去 A14 新 Dolby UI（A11 UI 为 DAX3_1.1.1）。

组件已按 OEM 单独放好（**未刷机**）：
`E:\j9110\work\a11_dolby_fallback_export\`
- `system_ext/app/DaxUI/DaxUI.apk`（`com.dolby.daxappui`，DAX3_1.1.1.24_r1，v30）
- `system_ext/app/daxService/daxService.apk`（`com.dolby.daxservice` v30）
- `system/framework/dolby_dax.jar`（可选）
- `optional/SoundEnhancement_A11.apk`（仅最后备选，targetSdk 29，不推荐）
- `vendor_ref/`、`etc/`（A11 OEM 对照文件）
- 详细步骤/验证/回滚：`README_A11_Dolby_Fallback.md`

**再次强调：本节只是分析；没有改设备、没有刷机。**

### 3.8 独立测试套件（2026-11-20，未安装/未进刷机包）

已把各部分分别做成独立 Magisk/KernelSU 模块，放在
`E:\j9110\work\audio_kits_20261120\dist\`：

| 模块 | zip | 状态 |
|---|---|---|
| `j9110_audio_01_dolby` | `j9110_audio_01_dolby_v0.1-20261120.zip` | 实验性（DE72 DMS2/DAP） |
| `j9110_audio_02_360ra` | `j9110_audio_02_360ra_v0.1-20261120.zip` | 实验性（Spatializer，预期不完整） |
| `j9110_audio_03_upmix` | `j9110_audio_03_upmix_v0.1-20261120.zip` | 实验性（360 Upmix） |
| `j9110_audio_05_windnoise` | `j9110_audio_05_windnoise_v0.1-20261120.zip` | 最可能可用（DNNR） |
| `j9110_audio_06_a11_dolby` | `j9110_audio_06_a11_dolby_v0.1-20261120.zip` | 可行的 A11 回退 |
| DSEE Ultimate | — | 分析-only，未做模块（ABI 不兼容） |

- **每个部分独立**：每个 zip 可单独安装/卸载；`01` 与 `06` 互斥；
  `01/02/03/05` 各自带完整 `audio_effects.xml`，不要同时安装。
- **未安装、未刷机、未整合进 V5 7z**；只生成套件。
- 来源：OEM DE72 / OEM A11；未使用第三方 Magisk 模块文件。
- 详细交接：`E:\j9110\HANDOFF_AUDIO_KITS_20261120.md`
- 总说明/校验：`E:\j9110\work\audio_kits_20261120\README.md`、`SHA256SUMS`、`VERIFY_ON_DEVICE.sh`
- **2026-11-21 实机结果**：05 硬阻断（J9110 32 位 audio HAL；DE72/CT72 都只有 64 位 DNNR）；
  01 改用 **CT72 源**（A14 system/A12 vendor baseline）后 DMS 2.0 注册、DAP/GAME/DVL 加载、
  A14 Dolby app 保持打开并控制 DAP；boot 时 32 位 libswdap 仍 SIGABRT/reconnect；
  06 的 A11 `DaxUI` 以 user app 安装可用，电源开关有效，DAP 2.7.0.3 打开；
  A11 `daxService` 因 persistent 不能 user-update，完整 06 仍需 system/Magisk。
  详见 `work/audio_kits_20261120/TEST_RESULTS_20261121.md`。

---

## 4. 当前 port 的差距（已扫描核实）

当前 port（system_v8 + product_v30 + vendor_v2）：

| 组件 | 现状 | DE72 209 能补什么 |
|---|---|---|
| Dolby DAP | `libswdap.so` A11 旧版（875/895 KB） | 新版 2.22/2.53 MB |
| Dolby DMS HAL | **1.0** service | **2.0** service + impl + interface |
| Dolby daxService | A14 v34，但绑定 **DMS 2.0** | v35 仍绑定 2.0 |
| Dolby Game/VQE/Volume | 缺 | 全有 |
| 360RA 应用 | 有 2.1.1（system_ext） | 2.1.6 / 2.1.3 |
| 360RA vendor 库 | **完全没有** | 全有 |
| 360RA audio policy | 无 `spatial output` | 有 SPATIALIZER 端口 |
| DSEE | A11 wrapper，HAL 直接链接 | A13 wrapper，但 ABI 不兼容 |
| 风噪 DNNR | **缺 lib + 4 data**，只有 32 位 ZNR | 全有 |
| audio_effects.xml | 只有 `sonyeffect`、旧 `dap`、`ZNR` | `dap/dvl/gamedap/vqe`、`spatializer/upmix`、`DNNR` |

**一句话：应用层基本齐全，缺的是 vendor 侧实现。**

---

## 5. 移植顺序与风险（建议照这个做）

| 顺序 | 项目 | 可行性 | 风险/阻塞 |
|---|---|---|---|
| 1 | 风噪 DNNR | 较高 | 仅 64 位；A11 vendor linker 能否解析 `libaudioutils` 等；开关参数 HAL 是否识别 |
| 2 | Dolby DMS 1.0→2.0 + 新 DAP | 中 | A13 vendor `.so` 跑在 A11 vendor；HIDL2.0/VNDK；SELinux；C2 解码涉及 mediacodec |
| 3 | 360 Upmix | 中偏低 | 输出 `AUDIO_CHANNEL_OUT_13POINT_360RA`，A11 HAL 未必支持；要改 audio policy |
| 4 | 360RA Spatializer | 低 | 需要 `AUDIO_OUTPUT_FLAG_SPATIALIZER` 的 spatial output 端口/HAL 支持，J9110 A11 HAL 没有 |
| 5 | DSEE Ultimate | 很低（独立不可行） | wrapper 3→4 参数 ABI，J9110 HAL 不兼容 |

每步都保留可回滚的 vendor 镜像；先只加 DNNR，确认录音/视频风噪生效，再动 Dolby，最后评估 360 系列。

---

## 6. 真正改镜像时要动的地方

### 6.1 文件落位

| 内容 | 目标 |
|---|---|
| DolbySound、daxService、SoundEnhancement、ThreeSixtyRASystem | `/system_ext/priv-app/<同名>/`（与当前 CT72 布局一致） |
| ThreeSixtyRASettings | `/system_ext/app/`（当前布局）或 `/product/app/`（DE72 布局，二选一） |
| 360RA framework jar | `/system_ext/framework/com.sony.threesixtyra.audiofx.jar`，并让 permission xml 的 `file=` 指向同一路径（DE72 原件指向 `/product/framework`，要改） |
| vendor 文件 | `/vendor/...` 原路径 |
| audio_effects | J9110 用 `/vendor/etc/audio_effects.xml`，**不是** DE72 的 `vendor/etc/audio/sku_kalama/`；要合并，不要整份覆盖 |

### 6.2 audio_effects.xml 合并点

见 `06_config/audio_effects.xml`（DE72 原件）和 `08_current_port_ref/vendor_audio_effects_CT72_A14.xml`（当前原件）：

1. 替换旧 `dap` library/effect 为新版；
2. 增加 `dvl`、`gamedap`、`vqe` 及对应 effect；
3. 增加 `spatializer`、`upmix`；
4. 增加 `dnnr` + `DNNR`；
5. `postprocess/music` 加 `dlb_music_listener`；
6. `preprocess/mic`、`preprocess/camcorder` 加 `DNNR`。

### 6.3 init / VINTF / SELinux / 属性

- 替换当前 `vendor.dolby.hardware.dms@1.0-service` 相关 rc/VINTF 为 2.0；1.0 和 2.0 不能同时作为默认 `IDms` 实例。
- SELinux 不能整份覆盖，只能按需合并：`hal_dms_default(_exec)`、`hal_dms_hwservice`、`vendor_data_file`（`/data/vendor/dolby`）、`threesixtyra_vendor_data_file`（`/data/vendor/360ra`）、`vendor_360ra_prop`、`vendor_360ra_restricted_prop`、`vendor_spatializer_prop`、`threesixtyra_config_prop`。
- 属性上下文：`persist.vendor.360ra.`、`persist.vendor.360ra.debug.tuning.parameter`、`threesixtyra.upmix.auto.video`、`vendor.360ra.`、`vendor.sony_spatializer.suppress.dolby`。
- 片段在 `07_selinux/contexts_snippets.txt`。

### 6.4 签名

- `DolbySound` 使用 `com.dolby.permission.DAXSERVICE`（signature 级），必须与 `daxService` 同一签名；两者同固件，成对保留最稳。
- 360RA/SoundEnhancement 的 priv-app 权限是白名单授权，不依赖平台签名，但 user build 上仍需正确的 `privapp-permissions` XML。
- 如果当前 port 里已有 testkey 重签的同包名 APK，替换时注意“签名不一致导致更新失败”。

---

## 7. 脚本与复现

本次用到的脚本（都在 `E:\j9110\work`）：

| 脚本 | 用途 |
|---|---|
| `de72_audio_scan.sh` | 初扫 DE72 音频相关文件 |
| `de72_audio_scan2.sh` ~ `scan7.sh` | 版本/权限/依赖/360RA/dex 字符串扫描 |
| `de72_audio_export.sh` | 重建 `de72_audio_export`（拷贝组件） |
| `de72_audio_finalize.sh` | 生成 `audio_policy_snippets.txt`、SELinux 片段、`SHA256SUMS`、`MANIFEST.csv` |
| `de72_hki_scan.sh` | 360RA HKI/HRTF 相关扫描 |
| `port_audio_scan.sh` ~ `scan4.sh` | 当前 port 的音频栈对照扫描 |
| `de72_audio_scan3.sh` | 读取 `de72` 分区的入口（挂载 + 版本 + 配置） |

复现要点：

```bash
# WSL Ubuntu-22.04，root
MSYS_NO_PATHCONV=1 wsl.exe -d Ubuntu-22.04 -u root -- bash /mnt/e/j9110/work/de72_audio_scan3.sh
MSYS_NO_PATHCONV=1 wsl.exe -d Ubuntu-22.04 -u root -- bash /mnt/e/j9110/work/de72_audio_export.sh
MSYS_NO_PATHCONV=1 wsl.exe -d Ubuntu-22.04 -u root -- bash /mnt/e/j9110/work/de72_audio_finalize.sh
```

**坑（本次踩过）**：
- Git Bash 调 WSL 时，内联 `bash -c '...$VAR...'` 的变量可能被吞掉（`$P`/`$B` 变空），导致 `mount` 到 `/system`。**一律把逻辑写进 `.sh` 文件再 `bash /mnt/e/...` 执行。**
- WSL 挂载会随实例空闲退出而消失；脚本里必须每次 `mountpoint -q ... || mount -o loop,ro ...`。
- `wsl: Failed to mount K:\` 是 WSL 启动时的正常噪音，可忽略。
- `unsin.exe` 解 `super_X-FLASH-ALL-25B1.sin` 得到 14.5 GB raw；`work/lpunpack.py` 再切逻辑分区。
- 磁盘占用：`work/de72` 约 21 GB，`de72_audio_export` 约 197 MB。E: 盘空间紧张时先确认再重建。

---

## 8. 已确认的“事实”与“推测”分开

**已核实（有命令输出）**：
- DE72 209 system=15、vendor/odm=13/SDK33。
- 当前 port system_v8 release=14，vendor_v2=11/SDK30。
- A14 `daxService` dex 引用 `vendor.dolby.hardware.dms@2.0::IDms`；当前 vendor 只有 dms 1.0 service。
- DE72 DSEE wrapper 导出 `SonyDseeHx(int,int,int,int)`；A11 wrapper 导出 `(int,int,int)`。
- 当前 vendor 没有 `libtsr*` / `libXtcApi` / `libiVpt*`，没有 `libdnnrwrapper`，没有 windnoise data。
- 当前 `audio_effects.xml` 没有 `spatializer/upmix/DNNR`；只有 `sonyeffect`、旧 `dap`、`ZNR`。
- DE72 360RA 应用版本 2.1.6/2.1.3；当前 2.1.1。
- DE72 SoundEnhancement dex 有 `dsee_ultimate/upmix/wind_noise/spatial_sound`；A14 版同样有。
- 360RA 应用/系统组件里引用了 `eced456e`（upmix UUID）和 `vendor.360ra` 属性；SoundEnhancement 直接引用 `9d4921da`（Dolby DAP），其余走参数。

**推测/需实测**：
- DNNR 在 A11 vendor 的 linker namespace 下能否加载（依赖 `libaudioutils` 等）。
- A11 HAL 是否识别 SoundEnhancement 下发的风噪/Upmix/DSEE 参数。
- 360 Upmix 的 13.1.8 输出在 J9110 HAL 上能否走通。
- 替换 DMS 2.0 后 Dolby 能否与 A14 daxService 正常绑定（HIDL/VNDK/SELinux）。
- DQ72 与 DE72 组件是否 100% 同源（未验证，本机无 DQ72 固件）。

---

## 9. 需要用户确认的问题

1. 实际目标是 **DQ72** 还是本机的 **DE72**？如果是 DQ72，需要先拿到 DQ72 `.209` 的 super。
2. 360RA 是只要“应用 + Upmix effect”，还是要求完整 Spatializer？后者基本需要 HAL/audio policy 深改。
3. DSEE Ultimate 是否接受“维持现有 DSEE HX（A11 wrapper）”？不换 audio HAL 的情况下这是唯一稳妥方案。
4. Dolby 是否必须上新版 DAP？如果只是让界面不报错，最小改动是先补 DMS 2.0 service，DAP 效果可以保留旧版做 A/B。
5. 是否允许把组件写回 `vendor_v3.img` / `system_v8.img` 做首轮实机实验（当前未做）。

---

## 10. 下一个 AI 的建议动作

1. 先读 `E:\j9110\work\de72_audio_export\README_音效组件清单与移植说明.md`、`REFERENCE_ONLY_第三方Magisk模块分析.md` 和本文件。
   **记住：新建文件夹里的两个 Magisk 模块只读参考，禁止使用；落盘组件只能用原厂包。**
2. `sha256sum -c E:\j9110\work\de72_audio_export\SHA256SUMS` 校验导出目录。
3. 如果用户确认继续：**只做风噪 DNNR 的最小实验**——在 vendor 镜像里加 `lib64/soundfx/libdnnrwrapper.so` + 4 个 data + `audio_effects.xml` 的 `dnnr`/`DNNR`/preprocess 条目，保留可回滚镜像；不要同时动 Dolby/360。
4. 如果用户要先修杜比：先只替换 DMS 1.0→2.0 service + 依赖库，不改 APK；确认 `daxService` 能绑定、Dolby UI 不报错，再考虑换新 `libswdap`。
5. 360 系列先不要动；等风噪/杜比验证完，再评估 audio policy 的 `spatial output` 和 13.1.8 通道支持。
6. 任何写回镜像/刷机操作前，先向用户确认；本次交接明确**没有**做这些操作。
