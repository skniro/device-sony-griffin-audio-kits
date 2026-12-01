# 05 智能风噪（DNNR）详细报告 — 给 Gemini / 其他 AI

> 生成：2026-11-21
> 设备：Sony J9110（Xperia 1，griffin），A14 system（CT72 64.2.A.2.265）+ A11 vendor（J9110 55.2.A.4.154）
> 目标：把 Sony 的 **Intelligent Wind Noise Reduction（DNNR）** 移植到当前 J9110 A14 port。
> 结论：**J9110 上硬阻断**。32 位 audio HAL 无法加载 OEM 只提供的 64 位 `libdnnrwrapper.so`；DE72 和 CT72 都没有 32 位版本。

---

## 0. TL;DR（给 AI 的直接结论）

1. DNNR 的 OEM 实现是 `libdnnrwrapper.so` + `windnoise_reduction*.data` + `audio_effects.xml` 的 `DNNR` preprocess 条目。
2. DE72 67.2.F.2.209 和 CT72 64.2.A.2.265 **都只有 64 位** `lib64/soundfx/libdnnrwrapper.so`，没有 `lib/soundfx/libdnnrwrapper.so`。
   **2026-11-21 补充**：XQ-BE72（Xperia 5 III，A13）和 XQ-AT52（Xperia 1 II，A10/A12）
   实际有 **32 位** `lib/soundfx/libdnnrwrapper.so`；位数问题已解决，但出现了新的
   secure-data/加密模型阻塞（见 §11）。
3. J9110 的 `/vendor/bin/hw/android.hardware.audio.service` 是 **32 位**（ELF class 1），
   `EffectsFactoryConfigLoader` 在 32 位 HAL 进程里只搜索 `/vendor/lib/soundfx`，因此报：
   `Could not find library in effect directories: libdnnrwrapper.so`。
4. 当前 J9110 的 `/vendor/lib/soundfx` 里没有 DNNR；`/vendor/lib64/soundfx` 即使放了也加载不到。
5. 在 **OEM-only** 规则下，32 位 DNNR 已找到（AT52/BE72），但还不能直接用：
   - 32 位 `libdnnrwrapper.so` -> `libaudiosnpewrapper.so` -> `libaudiokeymgr.so`
     -> `libdevice_security_vendor.so` 的 `devsec_get_secure_data`；
   - J9110 A11 只有 `secd@1.0`，其 `libdevice_security_vendor.so` 没有
     `devsec_get_secure_data`；AT52/BE72 用的是 `secd@1.1`；
   - 模型 `windnoise_reduction*.data` 是加密的，所有已检查固件都没有明文 `.dlc`。
   因此当前阻塞点是 **secure data / 模型密钥**，不是位数，也不是 `audio.primary.msmnile.so`。
6. 不要使用 `E:\j9110\新建文件夹` 里的第三方 Magisk 模块文件；其作者也明确放弃风噪/DSEE，
   理由是“requires Xperia Audio HAL”。只可只读参考。
7. 建议：05 暂时搁置；优先做 06 A11 杜比回退 / 01 CT72 杜比。

---

## 1. 设备与系统状态

| 项 | 值 |
|---|---|
| 设备 | `QV72077F2Z`（J9110） |
| system | A14，CT72 64.2.A.2.265（`ro.build.version.release=14`） |
| vendor | A11，J9110 55.2.A.4.154（`ro.vendor.build.version.release=11`） |
| audio HAL 进程 | `/vendor/bin/hw/android.hardware.audio.service`，**32 位**（ELF class byte=1） |
| audioserver | `/system/bin/audioserver`，64 位（ELF class byte=2） |
| Magisk/KernelSU | **当前没有**：`/data/adb/modules`、`/data/adb/magisk`、`/data/adb/ksu` 都不存在 |
| 测试方式 | `adb root` + 手动 vendor 覆盖/恢复；未改 ROM 镜像、未进刷机包 |
| vendor 挂载 | `blockdev --setrw /dev/block/by-name/vendor_a` + `mount -o remount,rw /vendor` 可用 |

ELF class 证据：

```bash
od -An -t u1 -N 5 /vendor/bin/hw/android.hardware.audio.service
# 127 69 76 70 1   → 32-bit ELF
od -An -t u1 -N 5 /system/bin/audioserver
# 127 69 76 70 2   → 64-bit ELF
```

---

## 2. 组件清单

### 2.1 DE72 67.2.F.2.209（Xperia 5 V，A15 system / A13 vendor）

来源：`E:\j9110\work\de72_audio_export\04_windnoise\`

| 文件（固件内路径） | 大小 | 位数 | sha256 |
|---|---:|---|---|
| `vendor/lib64/soundfx/libdnnrwrapper.so` | 247,232 | 64 | `818d304b6a1ea7ee2afeb9b469de2e73f6eaafe22f91a9e8b00f405bbd656e91` |
| `vendor/etc/windnoise_reduction.data` | 530,096 | — | `720d4803fa1e85f752eeb4d4c9c402d446e9fa8eec50ef8e3523098eb2675135` |
| `vendor/etc/windnoise_reduction_back.data` | 530,096 | — | 同主 data |
| `vendor/etc/windnoise_reduction_stat.data` | 8,208 | — | `64dcf280001c3952f79641bc589fa82c287d180e540413421edd0193fb05124e` |
| `vendor/etc/windnoise_reduction_stat_back.data` | 8,208 | — | 同主 stat |
| `vendor/lib/soundfx/libznrwrapper.so` | 11,260 | 32 | `80987197e03e8fcdfc0a9edbef6ce7bacfc9e2267b43f7d72e0f94247ac144d7` |
| `vendor/lib64/soundfx/libznrwrapper.so` | 19,528 | 64 | `f4a549d96134344730c83ecd398018ae7c0ad147fd526f4d7c3c05b3c9b26d16` |

**没有** `lib/soundfx/libdnnrwrapper.so`（32 位）。

DE72 `audio_effects.xml` 相关条目：

```xml
<library name="dnnr" path="libdnnrwrapper.so"/>
<effect name="DNNR" library="dnnr" uuid="fa3cce18-254f-4573-bcec-6bd279476034"/>
...
<preprocess>
  <stream type="mic"><apply effect="DNNR"/><apply effect="ZNR"/></stream>
  <stream type="camcorder"><apply effect="DNNR"/><apply effect="ZNR"/></stream>
</preprocess>
```

### 2.2 CT72 64.2.A.2.265（Xperia 1 IV，A14 system / **A12 vendor**）

来源：`E:\j9110\work\ct72\super_parts\vendor_a.img`（TW）与 `E:\j9110\work\cn_ct72\lp\vendor_a.img`（CN），两者文件相同。

| 文件（固件内路径） | 大小 | 位数 | sha256 |
|---|---:|---|---|
| `vendor/lib64/soundfx/libdnnrwrapper.so` | 251,208 | 64 | `e911c8a9576cde0ccd34fa98c6c5ec3a8b69fe5d7a10dd127a428cbb567c24a4` |
| `vendor/etc/windnoise_reduction.data` | 484,864 | — | `d8efe399f618edd9bb8140158ed3036c464acf2b766d92897a6d899745c39523` |
| `vendor/etc/windnoise_reduction_back.data` | 483,888 | — | `69677019198df0193d230c611953ea8a9bbb06b025d6b1f8f562cc2d5699ef85` |
| `vendor/etc/windnoise_reduction_stat.data` | 8,208 | — | `1e4288d2631a18dcb5c9043487c95933a04d5e570d6aed2c595bc37458147091` |
| `vendor/etc/windnoise_reduction_stat_back.data` | 8,208 | — | `832e490d9e79bec18769e71b8d7292ba7bc4029b448a4f045622f4d6adabf4cc` |

**也没有 32 位 `lib/soundfx/libdnnrwrapper.so`**。
CT72 `vendor/etc/audio/sku_{taro,cape,diwali,parrot}/audio_effects.xml` 都含 DNNR 条目，但
CT72 vendor 是 A12 baseline，audio HAL 也是 64 位（taro），所以它自己能用 64 位 DNNR；
J9110 的 32 位 HAL 不行。

### 2.3 J9110 A11 OEM / 当前 port

- A11 OEM 的 `vendor/lib/soundfx/libznrwrapper.so` 存在（32 位）；没有 DNNR。
- 当前 port 的 `vendor/lib/soundfx` 有 ZNR，`lib64/soundfx` 没有 ZNR/DNNR。
- 当前 `vendor/etc/audio_effects.xml`（A11 OEM，sha256 `f9a19de0e6cd0e4a61a11cde169def6794f251a2a096750778fcb6ee070f17b7`）
  只有 ZNR，没有 DNNR。

---

## 3. DNNR 的工作方式（OEM 逻辑）

1. `audio_effects.xml` 注册 `dnnr` library（`libdnnrwrapper.so`）和 `DNNR` effect
   （UUID `fa3cce18-254f-4573-bcec-6bd279476034`）。
2. `preprocess` 的 `mic` / `camcorder` stream 挂 `DNNR`，录音/录像时由 AudioFlinger 自动插入。
3. `libdnnrwrapper.so` 从 `/vendor/etc/windnoise_reduction.data` 等文件读取 DNN 模型/统计；
   `libznrwrapper` 是变焦降噪（ZNR），两者常一起挂。
4. 设置里的“智能风噪”开关由 SoundEnhancement 通过 `AudioManager.setParameters` 下发，
   最终到 audio HAL 的 `adev_get_parameters/set_parameters`；A11 HAL 是否识别该参数需单独确认。
5. 32 位 HAL 的 `EffectsFactoryConfigLoader` 解析 `audio_effects.xml` 并 dlopen 效果库。
   它只搜索与自身位数匹配的 `/vendor/lib/soundfx`。

---

## 4. 失败证据（2026-11-21 实机）

### 4.1 手动应用步骤（已回退）

把 DE72 05 的文件推到 `/vendor`：

- `/vendor/lib64/soundfx/libdnnrwrapper.so`
- `/vendor/lib64/soundfx/libznrwrapper.so`
- `/vendor/etc/windnoise_reduction*.data`
- `/vendor/etc/audio_effects.xml`（A11 基础 + DNNR 条目）

然后重启 `vendor.audio-hal` 和 `audioserver`。

### 4.2 错误

```
E/EffectsFactoryConfigLoader(12961): Could not find library in effect directories: libdnnrwrapper.so
E/EffectsFactoryConfigLoader(12961): Could not find library dnnr to load effect DNNR
E/EffectsFactoryConfigLoader(12961): 3 errors during loading of configuration: /vendor/etc/audio_effects.xml
```

`dumpsys media.audio_flinger`：

```
Library (null)
  path: dnnr
```

即：XML 条目被解析到，但库文件找不到（不是依赖问题，是目录/位数问题）。

### 4.3 根因

- `EffectsFactoryConfigLoader` 运行在 PID 12961 = `android.hardware.audio.service`，32 位。
- 该 32 位进程搜索 `/vendor/lib/soundfx`；DNNR 只在 `/vendor/lib64/soundfx`。
- 32 位进程不能 dlopen 64 位 ELF；把 `libdnnrwrapper.so` 放到 `/vendor/lib/soundfx` 也需要
  一个 32 位构建，DE72/CT72 都没有。
- 这不是 `audio_effects.xml` 写法问题；XML 条目本身正确（同样的写法 ZNR/DAP 都能加载）。

### 4.4 回退

- 恢复 `/vendor/etc/audio_effects.xml` 原厂 hash `f9a19de0...`
- 删除新增的 lib/data
- 重启 audio HAL/audioserver
- 当前设备已无 05 文件（但之后做了 CT72 Dolby 测试，vendor 现在是 CT72 Dolby 状态；
  如需 A11 原状，见 §7）。

---

## 5. 为什么 CT72 也不能解决问题

- CT72 的 DNNR 也是 `lib64/soundfx/libdnnrwrapper.so` 251,208 B，无 32 位。
- CT72 audio HAL 是 64 位（taro），所以 CT72 自己能用；J9110 是 32 位 HAL（msmnile）。
- CT72 的 data 文件与 DE72 不同（484,864/483,888 vs 530,096/530,096），
  但即使把 data 换成 CT72，也无法加载 64 位 lib。
- **结论：05 在 J9110 上是架构级不匹配，不是组件版本问题。**

---

## 6. 可能的解决路径（按可行性排序）

### A. 找到 32 位 OEM `libdnnrwrapper.so`（唯一低风险路径）

需要搜索其他 Sony OEM 固件中是否有 32 位版本。建议：

1. 对所有已下载的 Sony 固件（Xperia 1/5/10 各代、A11–A15）解包 vendor，
   搜索 `libdnnrwrapper.so`，用 `od -An -t u1 -N5` 检查 ELF class。
2. 关注使用 **32 位 audio HAL** 的机型/固件：
   - J9110 A11 本身没有 DNNR；
   - CT72/DE72 都是 64 位；
   - Xperia 10 系列或更老机型可能没有 DNNR/或 64 位。
3. 如果找到 32 位 lib，配套 data 文件通常同目录，直接做 05 kit 测试。
4. 目前所有已检查的 Sony A14/A15 固件都是 64 位；概率低，但这是最干净的路径。

### B. 把 J9110 的 audio HAL service 换成 64 位（高风险）

- J9110 vendor 同时有 `audio.primary.msmnile.so` 的 32/64 版本；
  但 `/vendor/bin/hw/android.hardware.audio.service` 是 32 位。
- 需要找到一个 **64 位 msmnile/SM8150 audio HAL service**（HIDL 6.0/A11 时代），
  且其 ACDB/路由/音频配置与 J9110 兼容；换掉后 32 位/64 位 HAL 服务都会变化。
- 风险：音频路由、通话、录音、HAL/HIDL 版本、SELinux；不建议在没有完整 HAL 源码/镜像时做。
- 如果成功，32/64 位 effect factory 会搜索 `/vendor/lib64/soundfx`，DNNR 64 位可加载。

### C. 32 位 shim / 跨位数 IPC（极难）

- 写一个 32 位 `libdnnrwrapper.so`，把音频 buffer 通过 IPC 发给 64 位进程处理；
  需要实现完整 AudioEffect API、低延迟、模型数据；无源码/模型，不建议。

### D. 放弃 05

- 保留 ZNR（变焦降噪）现有功能；风噪不可用。
- 优先完成 06 A11 杜比回退 / 01 CT72 杜比 / 02-03 360 系列。

---

## 7. 复现/回退命令（手动）

### 7.1 应用 05（会失败，仅用于复现）

```bash
adb root
adb shell 'rm -rf /data/local/tmp/kit05; mkdir -p /data/local/tmp/kit05'
adb push E:/j9110/work/audio_kits_20261120/modules/j9110_audio_05_windnoise/system/vendor/lib64/soundfx/libdnnrwrapper.so /data/local/tmp/kit05/
adb push E:/j9110/work/audio_kits_20261120/modules/j9110_audio_05_windnoise/system/vendor/lib64/soundfx/libznrwrapper.so /data/local/tmp/kit05/
adb push E:/j9110/work/audio_kits_20261120/modules/j9110_audio_05_windnoise/system/vendor/etc/ /data/local/tmp/kit05/etc/
adb shell 'blockdev --setrw /dev/block/by-name/vendor_a; mount -o remount,rw /vendor'
adb shell 'cp /data/local/tmp/kit05/libdnnrwrapper.so /vendor/lib64/soundfx/; \
          cp /data/local/tmp/kit05/libznrwrapper.so /vendor/lib64/soundfx/; \
          cp /data/local/tmp/kit05/etc/windnoise_reduction*.data /vendor/etc/; \
          cp /data/local/tmp/kit05/etc/audio_effects.xml /vendor/etc/'
adb shell 'stop vendor.audio-hal; stop audioserver; sleep 1; start vendor.audio-hal; start audioserver'
adb logcat -d | grep -iE 'dnnr|EffectsFactoryConfigLoader'
```

### 7.2 回退

```bash
# 恢复原厂 audio_effects.xml（来自备份或 OEM）
adb shell 'cp /data/local/tmp/kit05/audio_effects.xml.orig /vendor/etc/audio_effects.xml'
adb shell 'rm -f /vendor/lib64/soundfx/libdnnrwrapper.so /vendor/lib64/soundfx/libznrwrapper.so /vendor/etc/windnoise_reduction*.data'
adb shell 'stop vendor.audio-hal; stop audioserver; sleep 1; start vendor.audio-hal; start audioserver'
```

> 当前设备实际处于 **CT72 Dolby 测试状态**（不是 A11 原状）。
> 如需恢复 A11 杜比，使用 `E:\j9110\work\audio_kits_20261120\_device_revert_01c.sh`，
> 详见 `TEST_RESULTS_20261121.md` §6。

---

## 8. 相关文件与日志

- 05 kit（OEM 组件，J9110 上不可用）：
  - `E:\j9110\work\audio_kits_20261120\modules\j9110_audio_05_windnoise\`
  - `E:\j9110\work\audio_kits_20261120\dist\j9110_audio_05_windnoise_v0.1-20261120.zip`
  - sha256 `649aea0bb6769cc04fb9220a43b078b861e4ecbe3532810f72e97edc28ed9fe2`
- 05 手动脚本：
  - `_device_apply_05.sh`、`_device_revert_05.sh`
- 05 测试日志（在 `audio_kits_20261120`）：
  - `test_logs_01_*`（01 杜比，含 audio HAL 崩溃）
  - `TEST_RESULTS_20261121.md` §3（05 失败）
- DE72 导出：
  - `E:\j9110\work\de72_audio_export\04_windnoise\`
  - `README_音效组件清单与移植说明.md`
- CT72 组件：
  - `E:\j9110\work\ct72\super_parts\vendor_a.img`
  - `E:\j9110\work\cn_ct72\lp\vendor_a.img`
- 第三方模块只读分析（**禁止使用其文件**）：
  - `E:\j9110\work\de72_audio_export\REFERENCE_ONLY_第三方Magisk模块分析.md`

---

## 9. 给下一个 AI 的建议动作

1. **不要**在当前 J9110 上继续尝试把 DE72/CT72 的 64 位 DNNR 塞进 32 位 HAL；已证实无效。
2. 先搜索其他 OEM 固件的 32 位 `libdnnrwrapper.so`；这是唯一低风险路径。
   搜索时同时检查 `vendor/lib/soundfx/libdnnrwrapper.so`（不是 lib64）和 ELF class。
3. 如果找不到 32 位 lib，05 标记为“J9110 不可移植”，转向：
   - 06 A11 杜比回退（已知可用 UI/控制）；
   - 01 CT72 杜比（DMS2 注册、Dolby app 可控制，boot SIGABRT 待修）；
   - 02/03 360 系列（CT72 360 库与 DE72 不同，待测）。
4. 任何设备写入前先征得用户同意；本报告的文件/命令仅用于复现，不代表已执行。
5. 严格遵守 **OEM-only**：不要使用 `新建文件夹` 第三方 Magisk 模块的 APK/so/脚本/sepolicy。

---

## 10. 待确认

1. 是否有 32 位 OEM `libdnnrwrapper.so` 的来源（其他 Sony 固件）？
2. 是否接受用非 OEM 的 32 位修改版 libswdap/DNNR（当前用户规则是禁止）？
3. 是否值得投入 64 位 msmnile audio HAL 的移植（高风险）？
4. 05 是否可以暂时放弃，只保留 ZNR？

---

## 11. 2026-11-21 BE72 / AT52 32 位复核（更新结论）

### 11.1 检查对象与产物

| 固件 | 版本 | Android | 32 位 DNNR | 路径 |
|---|---|---|---|---|
| XQ-BE72（Xperia 5 III） | 61.2.F.0.256 | 13 (SDK33) | 有 | `work/be72_parts/vendor_a.img` |
| XQ-AT52（Xperia 1 II） | 58.2.A.7.93 | 12 (SDK31) | 有 | `work/at52_parts/vendor_a.img` |
| XQ-AT52 StoreFront | 58.0.A.3.39 | 10 (SDK29) | 有 | `work/at52_a11_parts/vendor_a.img` |
| DE72 / CT72 | 67.2.F.2.209 / 64.2.A.2.265 | A13/A14 | **无**（仅 64 位） | 既有导出 |

32 位组件（`vendor/lib/`）：

| 文件 | BE72 A13 | AT52 A12 | AT52 A10 |
|---|---|---|---|
| `soundfx/libdnnrwrapper.so` | 134,512 B `15e7f6f1...` | 134,224 B `3971eec8...` | 154,468 B `88b4a4da...` |
| `libaudiosnpewrapper.so` | 38,164 B `d81665a5...` | 38,164 B `723cef7f...` | 38,168 B `ab106214...` |
| `libaudiokeymgr.so` | 7,080 B `ac137a38...` | 7,048 B `ac0fe29b...` | 24,328 B `d7b4770a...` |

**位数问题已解决**：J9110 的 32 位 HAL 可以直接作为这些 32 位 wrapper 的宿主。

### 11.2 新的阻塞：依赖链 + secure data

`libdnnrwrapper.so` 的 NEEDED：

```
libaudiosnpewrapper.so
libaudioutils.so, libutils.so, libcutils.so, ...
```

`libaudiosnpewrapper.so` 的 NEEDED：

```
libSNPE.so
libaudiokeymgr.so
libc++_shared.so, ...
```

`libaudiokeymgr.so` 的 NEEDED：

```
libdevice_security_vendor.so
libcrypto.so, libcutils.so, ...
```

并且 `libaudiokeymgr.so` 有未定义符号：

```
devsec_get_secure_data
```

J9110 A11 的实际情况：

- `vendor/lib/libdevice_security_vendor.so` **没有** `devsec_get_secure_data`
  （只有 `devsec_get_imei`、`devsec_get_security_config` 等旧接口）。
- J9110 只有 `vendor.semc.hardware.secd@1.0-service` 和
  `vendor.somc.hardware.security.secd@1.0.so`；AT52/BE72 用的是 `secd@1.1`。
- BE72 的 `libdevice_security_vendor.so` NEEDED
  `vendor.somc.hardware.security.secd@1.1.so`，并调用 V1_1 接口。
- 因此把 AT52/BE72 的 32 位 `libdnnrwrapper.so` + `libaudiosnpewrapper.so` +
  `libaudiokeymgr.so` 放进 `/vendor/lib` 时，`libaudiokeymgr.so` 会在加载阶段
  因 `devsec_get_secure_data` 未解析而失败，DNNR 库整体加载失败。

模型本身也是加密的：

- BE72/AT52 的 `windnoise_reduction.data` 开头是随机字节（不是 DLC/SNPE 头）。
- BE72/AT52/DE72/CT72 都没有明文 `windnoise_reduction.dlc`。
- `libaudiokeymgr.so` 里的字符串包含
  `com.sonyericsson.sdo.appid.17`、`AES_set_decrypt_key`、`SHA256_*`，
  DNNR wrapper 里有 `persist.vendor.audio.dnnr.encrypted`、`decryptDlc`、
  `load_train_stat_l`；模型解密需要 appid 17 的 secure data 密钥。
- 没有该密钥时，即使绕过符号解析，SNPE 也无法加载模型。

### 11.3 设备只读验证（未修改设备）

当前设备 `QV72077F2Z`：

```
# 32 位 HAL 服务（静止状态）加载 effects
/proc/1347/maps (android.hardware.audio.service):
  /vendor/lib/libeffects.so
  /vendor/lib/libeffectsconfig.so
  /vendor/lib/soundfx/libznrwrapper.so
  /vendor/lib/soundfx/libswdap.so
  ...

# 64 位 audioserver（静止状态）只映射 effectsconfig
/proc/1477/maps (audioserver):
  /system/lib64/libeffectsconfig.so
```

结论：DNNR 是 mic/camcorder 的 preprocess effect，静止状态下这些 soundfx 库由
**32 位 audio HAL service** 加载；不是 64 位 audioserver。所以必须用 32 位 DNNR；
BE72/AT52 的 32 位库方向正确。
`audio.primary.msmnile.so` 只是该服务加载的 HAL 模块，换它不会改变服务位数/effect 目录。

设备当前状态（只读）：

```
/vendor/lib/soundfx/libdnnrwrapper.so       不存在
/vendor/lib64/soundfx/libdnnrwrapper.so     不存在
/vendor/lib/libaudiosnpewrapper.so          不存在
/vendor/lib/libaudiokeymgr.so               不存在
/vendor/etc/audio_effects.xml               无 DNNR 条目
persist.vendor.audio.dnnr.encrypted         空
secd                                        vendor.semc.hardware.secd@1.0-service
```

### 11.4 关于替换 `audio.primary.msmnile.so`

- 单独替换这个 `.so` **不能**解决 05：它不改变 32 位 HAL service 的位数，
  也不提供 `devsec_get_secure_data`/模型密钥。
- 换成 kona/lahaina 的 HAL（AT52/BC72）不可行：平台/DSP/mixer/acdb/内核都不同。
- 换成 64 位 msmnile HAL 需要同时换 64 位 HAL service；
  但 BE72/AT52 **只有 32 位 DNNR**，换成 64 位反而会让 DNNR 无法加载。
- 对 DSEE Ultimate 同理：J9110 的 msmnile HAL 没有 Ultimate 代码，
  换 HAL 文件不会补上；kona/lahaina 的 HAL 不能在 msmnile 上运行。

### 11.5 结论

- **05 仍然不可用**，但根因从“没有 32 位库”更新为
  “32 位库存在，但依赖 `devsec_get_secure_data`（secd@1.1）和加密模型密钥，
  J9110 A11 没有”。
- 不建议通过替换 `libdevice_security_vendor.so`/`secd@1.0` 来强行测试：
  这是安全 HAL 替换，影响面大，且 appid 17 的密钥很可能没有在 J9110 上 provisioning。
- 若未来要做高风险实验，唯一 OEM 路线是把 AT52/BE72 的 32 位
  `libdnnrwrapper` + `libaudiosnpewrapper` + `libaudiokeymgr` +
  `libdevice_security_vendor` + `secd@1.1` 整套移植，合并 DNNR XML 条目，
  在完整备份的设备上验证；预期会在密钥/TA 处失败。
- 当前建议：05 保留 analysis-only；不构建 v0.2 zip；继续 ZNR / 06 / 01 方向。

### 11.6 产物路径

- BE72 解包：`E:\j9110\work\be72_parts`（super 已提取，raw 已删除）
- AT52 解包：`E:\j9110\work\at52_parts`、`E:\j9110\work\at52_a11_parts`
- 05 模块说明：`E:\j9110\work\audio_kits_20261120\modules\j9110_audio_05_windnoise\README.md`
- 本次未生成新 zip，未写入设备。

---

## 12. “只移植 secd 1.1”是否可行（2026-11-21 追加）

结论：**不够。** secd 1.1 不是 1.0 的功能追加，而是把
`get_credential`（credmgr）换成了 `get_secure_data`（secure_data_result）；
而且真正的阻塞在 **secure data 的 provisioning/密钥数据**，不在 service 二进制。

### 12.1 API 差异（硬证据）

J9110 `vendor.somc.hardware.security.secd@1.0.so`：

```
HIDL::IDeviceSecurity::get_credential::server
get_credential(... credmgr_result ...)
```

BE72/AT52 `vendor.somc.hardware.security.secd@1.1.so`：

```
HIDL::IDeviceSecurity::get_secure_data::server
get_secure_data(... secure_data_result ...)
```

`libdevice_security_vendor.so` 也一样：

- J9110 A11：没有 `devsec_get_secure_data`，只有 `credmgr_get_credential`
  等 1.0 接口。
- BE72/AT52：`devsec_get_secure_data` 直接调用 secd@1.1 的 `get_secure_data`。

所以至少需要 **1.1 service + 1.1 interface lib + 1.1 client
`libdevice_security_vendor.so`** 三件套，不能只换 service。

### 12.2 1.1 service 的额外依赖

BE72 `vendor.semc.hardware.secd@1.1-service`（64 位）NEEDED 包括：

```
libmiscta.so
vendor.somc.hardware.security.secd@1.1.so
libtpm.so
libkeymasterutils.so
libkeymasterprovision.so
libkeymasterdeviceutils.so
libqtikeymaster4.so
libhardware.so
vendor.qti.hardware.soter@1.0.so
libifaa.so
```

J9110 有 TPM/keymaster/SOTER 客户端，但：

- **没有 `libifaa.so`**（32/64 都没有）；
- **没有 IFAA HAL/service**（BE72 有 `vendor.semc.hardware.ifaa@1.0-service`、
  `vendor.somc.hardware.ifaa@1.0.so`、system_ext IFAA jar/JNI）；
- `vendor/firmware_mnt/image` 下 **没有 `soter64.mdt` / `tzifaa.mdt`**
  （BE72 1.1 service 字符串明确引用这两个 TZ app）。

所以“光 secd 1.1”还会牵出 IFAA/SOTER 子系统和 TEE 固件。

### 12.3 真正致命的是密钥数据

`devsec_get_secure_data` 返回的是 **Secure Data Key / appid 17 的数据**：

- J9110 secd 1.0 的字符串里能看到
  `com.sonyericsson.sdo.appid.141`、`com.sonymobile.security.appid.1`，
  **没有 `com.sonyericsson.sdo.appid.17`**。
- `libaudiokeymgr.so` 用的正是 `com.sonyericsson.sdo.appid.17`。
- J9110 的 `/mnt/vendor/persist/pc` 是空的；`/data/vendor/pc` 不存在。
- BE72/AT52 的模型 `.data` 是加密的，且没有明文 `.dlc`。

即使把 1.1 service/client 全部移植过去，如果 J9110 的 TEE/credmgr 里没有
appid 17 的 Secure Data Key（或对应的加密模型密钥），`get_secure_data` 仍然会
返回 `MISSING_KEY`/空数据，`AudioSnpeWrapper::decryptDlc` 失败，DNNR 无法初始化。
这个密钥是设备/工厂 provisioning 的数据，不能靠复制二进制或复制别的设备的
`credmgr2.db` 获得（数据库内容与设备 TEE 绑定）。

### 12.4 替换 client lib 的副作用

`libdevice_security_vendor.so` 还被 IMEI、attestation、rooting status、
key provisioning、credential manager 等使用。直接覆盖成 1.1 版本可能导致：

- J9110 现有 `credmgr_get_credential` 调用方失去符号；
- `secd@1.0` 的旧客户端与新 client lib 不匹配；
- 开机 key provisioning / IMEI / attestation 相关服务异常。

如果一定要试验，较安全的做法是 **并行** 运行 1.1 service（保留 1.0 service），
并只为 `libaudiokeymgr` 提供一个 `devsec_get_secure_data` shim；但仍绕不过
12.3 的密钥数据问题。

### 12.5 建议

- 不要把 secd 1.1 当成 05 的“最后一根稻草”；它只能解决符号/API 层，
  解决不了 appid 17 密钥 provisioning。
- 05 继续维持 analysis-only；不构建 v0.2 zip。
- 若用户坚持做高风险实验，最小范围是：并行 1.1 service + 1.1 interface +
  只给 `libaudiokeymgr` 的 shim（不动 J9110 原有 client lib），完整备份后
  在设备上验证 `get_secure_data` 是否返回数据；预期失败点在 `MISSING_KEY`。
