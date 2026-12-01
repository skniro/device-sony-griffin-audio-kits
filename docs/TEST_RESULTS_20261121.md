# 音效套件实机测试记录 — 2026-11-21

> 设备：`QV72077F2Z`（J9110，A14 system / A11 vendor）
> 方式：设备当前没有 Magisk/KernelSU（`/data/adb` 为空），因此用 `adb root` + 手动 vendor 覆盖/恢复做可行性测试。
> **没有修改任何 ROM 镜像，没有把套件整合进 V6/7z。**
> 测试结束后 vendor 已恢复原厂 A11 状态。

---

## 1. 结论摘要

| 部分 | 结果 | 结论 |
|---|---|---|
| 05 风噪 DNNR | **失败（硬阻断）** | J9110 的 audio HAL effect factory 是 32 位，DE72 只有 64 位 `libdnnrwrapper`，无法加载 |
| 01 DE72 Dolby DMS2/DAP | **部分成功但不稳定** | DMS 2.0 能注册、DAP/gamedap 能加载、A14 daxService 能连上；但 32 位 OEM `libswdap` 在 boot 时 SIGABRT，且 A14 SoundEnhancement 的 Dolby 开关无效 |
| 06 A11 杜比回退（UI 部分） | **成功** | A11 `DaxUI` 以 user app 安装后可正常打开，电源开关有效，DAP 打开（2.7.0.3）；A11 `daxService` 因 persistent 不能作为 user app 更新，完整 06 仍需 system/Magisk |
| 02 360RA Spatializer | 未测（本轮） | 需要 vendor XML 切换；下一轮 |
| 03 360 Upmix | 未测（本轮） | 需要 vendor XML 切换；下一轮 |
| 04 DSEE | 未测 | 已知 ABI 不兼容，不做模块 |

---

## 2. 设备/环境

- `ro.build.version.release=14`，`ro.vendor.build.version.release=11`。
- 没有 Magisk/KernelSU：`/data/adb/modules`、`/data/adb/magisk`、`/data/adb/ksu` 都不存在。
  `magisk`/`ksud` 命令不可用。因此不能直接安装 kit zip。
- `adb root` 可用；`blockdev --setrw /dev/block/by-name/vendor_a` + `mount -o remount,rw /vendor` 可用。
- 测试用的手动脚本和日志在：
  - `E:\j9110\work\audio_kits_20261120\_device_apply_05.sh`
  - `E:\j9110\work\audio_kits_20261120\_device_revert_05.sh`
  - `E:\j9110\work\audio_kits_20261120\_device_apply_01.sh`
  - `E:\j9110\work\audio_kits_20261120\_device_revert_01.sh`
  - `test_logs_01_logcat.txt`、`test_logs_01_flinger.txt`、`test_logs_01_state.txt`
  - `test_logs_a11_daxui_logcat.txt`、`test_logs_a11_daxui_flinger.txt`、`test_logs_a11_daxui_state.txt`
  - 截图：`_device_dolbyui.png`、`_device_a11dax.png`、`_device_a11dax_on.png`

---

## 3. 05 风噪 DNNR — 失败（32 位 vs 64 位）

### 做了什么

把以下文件推到 `/vendor` 并重启 audio HAL/audioserver：

- `/vendor/lib64/soundfx/libdnnrwrapper.so`（DE72，仅 64 位）
- `/vendor/lib64/soundfx/libznrwrapper.so`（64 位）
- `/vendor/etc/windnoise_reduction*.data`（4 个）
- `/vendor/etc/audio_effects.xml`（加入 `dnnr` library、`DNNR` effect、mic/camcorder apply）

### 结果

```
E/EffectsFactoryConfigLoader(12961): Could not find library in effect directories: libdnnrwrapper.so
E/EffectsFactoryConfigLoader(12961): Could not find library dnnr to load effect DNNR
E/EffectsFactoryConfigLoader(12961): 3 errors during loading of configuration: /vendor/etc/audio_effects.xml
```

`dumpsys media.audio_flinger` 显示：

```
Library (null)
  path: dnnr
```

### 根因

- `/vendor/bin/hw/android.hardware.audio.service` 是 **32 位**（ELF class byte 4 = 1）。
- 解析 `audio_effects.xml` 的 `EffectsFactoryConfigLoader` 在这个 32 位 HAL 服务里，
  它搜索 `/vendor/lib/soundfx`，找不到 `libdnnrwrapper.so`。
- DE72 固件只有 `lib64/soundfx/libdnnrwrapper.so`，没有 32 位版本。
- 因此 **J9110 上 05 无法工作**，除非：
  1. 找到/生成 32 位 OEM `libdnnrwrapper.so`（目前没有）；或
  2. 把 audio HAL 换成 64 位版本（平台/ABI 不允许）。

### 恢复

已恢复 `/vendor/etc/audio_effects.xml`（sha256 `f9a19de0...`），删除新 lib/data，重启 audio HAL/audioserver。
日志里仍能看到旧 PID 的 DNNR 错误，但新 PID 已不再加载 DNNR。

---

## 4. 01 DE72 Dolby DMS2/DAP — 部分成功但不稳定

### 做了什么

把 01 kit 的 vendor 文件覆盖到 `/vendor`：

- DE72 `vendor.dolby.hardware.dms@2.0-service` 放到 A11 的
  `/vendor/bin/hw/vendor.dolby.hardware.dms@1.0-service` 路径（保留 `hal_dms_default_exec` 上下文）。
- DE72 `libswdap/libswgamedap/libswvqe/libdlbvol`、DMS 2.0 接口/实现、
  `libdlbdsservice`、`libdapparamstorage`、`libdeccfg`、`libdlbpreg`。
- `dax-default.xml`、`media_codecs_dolby_audio.xml`、Dolby 版 `audio_effects.xml`。
- `vendor/etc/vintf/manifest/vendor.dolby.hardware.dms.xml`（2.0 fragment）。
- 停止/重启 `vendor.audio-hal`、`audioserver`、`dms-hal-1-0`、`com.dolby.daxservice`。

### 结果

**成功部分：**

```
I/HidlServiceManagement(5340): Registered vendor.dolby.hardware.dms@2.0::IDms/default
I/DaxService(5143): Reconnected to Dolby service, reset retry count.
I/DaxService(5143): Dolby service client initialized, create and enable global effect.
I/DlbDap2Process(5576): DAP library version: MOBILE v1.6.1
I/DaxService(5143): Dax effect recreate successfully
```

- `/system/bin/lshal` 显示 `vendor.dolby.hardware.dms@2.0::IDms/default`。
- `dumpsys media.audio_flinger` 显示 `Library dap` + `Library gamedap`
  （`DAP / Dolby Laboratories`、`DAP_game / Dolby Laboratories`）。
- A14 `daxService`（v34）能连上 DMS 2.0 并创建 effect。

**问题：**

1. **boot 时崩溃**：
   ```
   F/libc (1370): Fatal signal 6 (SIGABRT) ... pid 1370 (dms@1.0-service)
   #03 pc ... /vendor/lib/soundfx/libswdap.so (dolby::EffectContext::serviceDeathHandle())
   F/libc (1341): Fatal signal 6 (SIGABRT) ... pid 1341 (audio.service)
   ```
   服务随后被 init 重启（PID 5340），注册成功；但说明 32 位 OEM DE72 `libswdap` 在
   A11 32 位 audio HAL/effect 框架下不稳定。
2. **A14 SoundEnhancement 的 Dolby 开关无效**：
   打开 `com.sonyericsson.soundenhancement/.DolbyEffectActivity` 正常显示
   “使用Dolby Sound”，但点击开关后 `checked` 仍为 false，
   `dumpsys media.audio_flinger` 仍是 `DolbyEffect On status cached: off`。
   A14 `DolbySound`（`com.dolby.daxappui2.MainActivity`）能启动但约 2 秒后退出。
3. 第三方模块 README 曾说明：其 32 位 `libswdap` 是被 bbn 修改过的。
   我们按 OEM-only 规则使用原厂 32 位 lib，兼容性不足；这与测试现象一致。

### 结论

- **DMS 2.0 注册链路是通的**（VINTF fragment + 1.0 路径映射有效）。
- 但 **32 位 OEM DE72 libswdap 在 A11 HAL 上不稳定**，且 A14 UI 无法可靠开启 Dolby。
- 01 目前不能作为 J9110 的最终 Dolby 方案；需要修改 32 位 lib 或换 64 位 HAL。
- 已恢复 vendor 到 A11 DMS 1.0（`audio_effects.xml` sha256 `f9a19de0...`，DAP FULL 旧库）。

---

## 5. 06 A11 杜比回退 — UI 部分成功

### 做了什么

1. 先恢复 vendor 到 A11 DMS 1.0。
2. 尝试 `adb install -r -d` A11 `daxService.apk`：
   ```
   Failure [INSTALL_FAILED_INVALID_APK: Package com.dolby.daxservice is a persistent app. Persistent apps are not updateable.]
   ```
   因此 **A11 daxService 不能作为 user app 更新**；必须放 system/priv-app（完整 06 模块/Magisk）。
3. 安装 A11 `DaxUI.apk`（`com.dolby.daxappui`）为 user app：成功。
4. 禁用 A14 `DolbySound`：`pm disable-user --user 0 com.dolby.daxappui2`。

### 结果

- `pm path com.dolby.daxappui`：
  `/data/app/~~28i1.../com.dolby.daxappui-.../base.apk`，versionCode 30。
- 启动 `com.dolby.daxappui/.MainActivity` 成功；截图显示 **Dolby Atmos** UI，
  有“动态/电影/音乐/自定义”和电源按钮。
- 点击电源按钮后：
  - UI 电源变蓝，“动态”页正常显示图形均衡器；
  - 日志：
    ```
    I/DlbDap2Process(13779): init() DAP opened
    I/DlbDap2Process(13779): DAP library version: 2.7.0.3
    D/DlbDap2Process(13779): DAP output mode set to 1 with output channel mask 0x3 ...
    ```
- A14 `daxService`（v34）仍在重试 DMS 1.0 并最终 abort（预期，它只支持 DMS 2.0），
  但不影响 A11 `DaxUI` 直接控制 DAP effect。

### 结论

- **A11 Dolby UI + A11 DMS 1.0 在 J9110 A14 上可用**。
- 完整 06 模块（A11 `daxService` 作为 system/priv-app + A11 `DaxUI` 作为系统应用）
  是可行方向；user-app 方式只验证了 UI/effect，不能提供 persistent daxService。
- 用户可现在听音乐对比 A11 DaxUI 开/关；这是当前设备上的可用 Dolby 测试状态。

---

## 5.5 CT72 组件检查与 CT72 Dolby 实测

用户要求检查 CT72 的组件，用于 05 和 01。

### CT72 来源

- `E:\j9110\work\ct72\super_parts`（`XQ-CT72_Customized_TW_64.2.A.2.265`，A14 system）
- `E:\j9110\work\cn_ct72\lp`（`XQ-CT72_Customized_CN_64.2.F.2.233`，A14 system）
- 两者 vendor Dolby 文件 **逐字节相同**。
- CT72 **vendor baseline 是 A12**（`pdx223:12/SKQ1.220714.001`），system 是 A14；
  比 DE72 的 A13 vendor baseline 更接近 J9110 A11 vendor。

### 05：CT72 不能解决

- CT72 只有 `vendor/lib64/soundfx/libdnnrwrapper.so`（251,208 B），**没有 32 位版本**。
- CT72 的 windnoise data 与 DE72 不同（484,864/483,888 B），但缺少 32 位 lib，
  J9110 的 32 位 audio HAL 仍然无法加载。
- **结论：05 仍为硬阻断，CT72 不改变结论。**

### 01：CT72 Dolby 栈实测（明显优于 DE72）

CT72 vendor Dolby 组件：

- `vendor/bin/hw/vendor.dolby.hardware.dms@2.0-service`（11,216 B，64-bit）
- `vendor/lib/soundfx/libswdap.so`（**2,237,076 B，32-bit**）
- `vendor/lib64/soundfx/libswdap.so`（2,399,136 B，64-bit）
- `libswgamedap/libswvqe/libdlbvol`（32/64）、DMS 2.0 libs、
  `libdlbdsservice`（446,592 B）、`libdapparamstorage`、`libdlbpreg`、`libdeccfg`
- `dax-default.xml`（90,640 B）、`media_codecs_dolby_audio.xml`（2,074 B）
- `vendor/etc/audio/sku_taro/audio_effects.xml` 含 DNNR/DAP/DVL/GAME/VQE

实测（把 CT72 2.0 服务映射到 A11 1.0 路径 + CT72 32/64 libswdap + Dolby XML）：

- `lshal`：`vendor.dolby.hardware.dms@2.0::IDms/default` 注册成功。
- `dumpsys media.audio_flinger`：`dap`、`gamedap`、`dvl`、`znrwrapper` 库加载。
- A14 `com.dolby.daxappui2.MainActivity` **保持打开**（DE72 时约 2 秒退出）。
- 日志：
  ```
  I/DolbyAudioEffect(10649): Creating a DolbyAudioEffect to global output mix!
  D/DlbDap2Process(10869): setParam(gebs = #41[...])
  ```
- 电源按钮/自定义/电影/音乐控件可交互；截图 `_device_ct72dolbyapp.png`、
  `_device_ct72dolby_on.png` 显示 Dolby app 已打开且控件可用。
- **仍然存在的问题**：boot 时 32 位 `libswdap` 在
  `dolby::EffectContext::serviceDeathHandle()` 触发 SIGABRT；
  DMS/audio HAL 重启后恢复。DE72/CT72 都有这个问题，是 A11 32 位 HAL 兼容性；
  第三方模块用 bbn 修改过的 32 位 libswdap 绕过，OEM-only 规则下没有该修改版。
- 结论：**CT72 是 01 的最佳 OEM 源**，UI/控制可用；boot 崩溃/重连仍待解决。
  01 kit 已更新为 CT72 源（`v0.2-ct72-20261121`）。

### 02/03：CT72 360 库待测

CT72 vendor 有：

- `lib360raupmix.so`、`lib360ravirtualizer.so`、`lib360raspeakervirtualizer.so`、
  `libupmix-lib.so`（32/64）
- 与 DE72 的 `libtsrupmix/libtsrspatializer` 不同。
- CT72 `audio_effects.xml` 没有直接列 upmix/spatializer，可能由 A14
  `spatializer-aidl-cpp.so` / HAL 直接加载。
- 下一轮可用 CT72 360 库替换 02/03 的 DE72 库测试。

### 当前设备状态（CT72 Dolby 测试）

- vendor：CT72 Dolby 栈（已映射到 1.0 服务路径）；`audio_effects.xml` 为 Dolby 合并版。
- A14 `DolbySound`/`daxService` 启用；A11 `DaxUI` user app 被 `pm disable-user`。
- DMS 2.0 已注册；audio HAL/DMS 在 boot 时 SIGABRT 后重启，当前运行。
- 回退脚本：`_device_revert_01c.sh`（备份在 `/data/local/tmp/kit01c/backup/vendor`）。
- 测试日志/截图：`test_logs_ct72_dolby_*`、`_device_ct72dolby*.png`。

---

## 5.6 02/03 CT72 测试 + libswdap patch

### 03 CT72 Upmix（失败）

- 把 CT72 的 `lib360raupmix/lib360ravirtualizer/libupmix-lib` 放入 `/vendor/lib(64)`，
  重启 audio HAL：没有自动加载日志。
- 再把 `lib360raupmix.so` 放到 `/vendor/lib/soundfx`，在 `audio_effects.xml` 注册
  `upmix`（UUID `eced456e...`）→ `dumpsys media.audio_flinger`：
  ```
  Libraries NOT loaded:
   Library (null)
    path: upmix
  ```
- `nm -D`：`lib360raupmix` 导出的是 `SiaUpmixLib`/`virtualizer_create` 等处理器符号，
  **没有 `EffectCreate`/`EffectGetDescriptor`**，不是标准 AudioEffect。
- 结论：CT72 的 360 库是 HAL/AIDL 处理器，不能通过 `audio_effects.xml` 注册；
  DE72 的 `libtsrupmix` 虽是标准 effect，但 A11 HAL 缺 `360ra_upmix_headphone` 参数。
  两者在 J9110 上都不工作。已恢复。

### 02 CT72 Spatializer（失败）

- 放入 CT72 `lib360ravirtualizer/lib360raspeakervirtualizer/libupmix-lib/libXtcApi/libiVpt*`
  + `XTC_speaker_coef.hki`，创建 `/data/vendor/360ra`，重启 audio HAL。
- 结果：
  ```
  dumpsys media.audio_policy: Spatializer no supportted on this device
  AS.SpatializerHelper: init(): No Spatializer found
  ```
- CT72 的 virtualizer/speakervirtualizer 也是处理器（`virtualizer_create`/
  `speaker_virtualizer_create`），需要 A14 的 AIDL Spatializer HAL（taro）实现；
  J9110 A11 的 `audio.primary.msmnile.so` 没有，无法通过加库解决。已恢复。

### libswdap patch（显式 abort 去掉，但仍不稳定）

- 补丁：CT72 32-bit `libswdap.so`，vaddr `0x11649c` / 文件偏移 `0x11549c`，
  `blx __android_log_assert` → `pop {r7, pc}; nop`（`80 bd 00 bf`）。
- 结果：`Abort message: 'dms service died, restart current process!'` 消失；
  但 DMS 2.0 服务仍因 `Pointer tag ... truncated`（`libstagefright_foundation`/VNDK 30）崩溃，
  audio HAL 随后以 `HIDL ... DEAD_OBJECT` 崩溃；boot 仍会重启。
- 结论：只 patch libswdap 不够；需要 VNDK31/A12 的 `libstagefright_foundation`
  或改用 06 A11 DMS 1.0。
- 补丁文件/哈希/复现：`LIBSWDAP_PATCH_NOTES.md`；
  `E:\j9110\work\ct72_libswdap_patch\libswdap_patched.so`（sha256 `95f238d0...`）。
- 当前设备已恢复 A11 vendor；补丁未加入 kit。

---

## 6. 当前设备状态（02/03 测试后）

- vendor：**已恢复 A11 OEM**；`audio_effects.xml` sha256 `f9a19de0...`；
  `vendor.dolby.hardware.dms@1.0-service`；DMS 1.0 已注册；
  无 CT72 Dolby / CT72 360 / 05 DNNR 文件。
- system_ext：未修改；A14 `DolbySound`/`daxService` 启用。
- user app：A11 `com.dolby.daxappui`（DaxUI）已安装但被 `pm disable-user` 禁用。
- A14 `daxService` 仍会尝试绑定 DMS 1.0 并 abort（预期；它只支持 DMS 2.0）。
- 05/01/02/03 的测试文件都不在 vendor；各 kit 仍在
  `E:\j9110\work\audio_kits_20261120\dist\`，未安装。

### 如果要听 A11 DaxUI（DMS 1.0）

```bash
adb shell 'pm enable com.dolby.daxappui'
adb shell 'pm disable-user --user 0 com.dolby.daxappui2'
# 打开 com.dolby.daxappui/.MainActivity
```

### 如果要彻底清理 A11 DaxUI

```bash
adb shell 'pm uninstall com.dolby.daxappui'
adb shell 'pm enable com.dolby.daxappui2'
adb reboot
```

### 如果要重新跑 CT72 Dolby / libswdap patch

- CT72 Dolby 应用：`_device_apply_01c.sh`（payload 在 `/data/local/tmp/kit01c`，
  可能已被清理；可从 `E:\j9110\work\ct72_dolby_payload` 重新 push）。
- libswdap 补丁：`LIBSWDAP_PATCH_NOTES.md`，补丁文件
  `E:\j9110\work\ct72_libswdap_patch\libswdap_patched.so`。
- 回退：`_device_revert_01c.sh`。

---

## 7. 下一步建议

1. **先让用户听 A11 DaxUI 的 Dolby 开关**，确认 DAP 实际听感；如果 OK，06 方向成立。
2. 若要完整 06：需要 Magisk/system 安装 A11 `daxService` 到 `/system/priv-app` 并隐藏 A14 APK；
   user app 方式已证明 persistent 更新不可行。
3. 02/03（360RA/Upmix）还没测；需要 vendor XML 切换 + 重启 audio HAL。
   考虑 02 缺 spatial output、03 的 13.1.8 支持，预期风险高。
4. 01 要真正可用，需要解决 32 位 `libswdap` 兼容性（OEM-only 规则下没有现成方案）；
   否则建议直接采用 06。
5. 05 已确认硬阻断（32 位 HAL vs 64 位 lib），除非找到 32 位 OEM DNNR 或 64 位 audio HAL。

---

## 8. 关键日志文件

- 01：`test_logs_01_logcat.txt`、`test_logs_01_flinger.txt`、`test_logs_01_state.txt`
- 06/A11：`test_logs_a11_daxui_logcat.txt`、`test_logs_a11_daxui_flinger.txt`、`test_logs_a11_daxui_state.txt`
- 截图：`_device_dolbyui.png`、`_device_a11dax.png`、`_device_a11dax_on.png`
- 手动脚本：`_device_apply_05.sh`、`_device_revert_05.sh`、`_device_apply_01.sh`、`_device_revert_01.sh`

---

## 9. 01 v0.3（Opus libswdap patch）实测 — 2026-11-21 11:24–11:28

包：`dist/j9110_audio_01_dolby_v0.3-ct72-swdappatch-20261121.zip`
（sha256 `2e43f6b3...4edc`）。设备无 Magisk，仍用 `adb root` + vendor 手动覆盖。

### 9.1 安装校验
- zip 内 32 位 `vendor/lib/soundfx/libswdap.so` sha256
  `95f238d0...8411e`，与 `patches/libswdap_patched.so` 一致。
- 文件 0x11549c：`80 bd 00 bf`（`pop {r7,pc}` + nop），原厂为 `05 f1 f0 ea`。
- 推送并覆盖 vendor 22 个文件；SELinux label `hal_dms_default_exec`/`vendor_file` 正确。

### 9.2 结果（明显好于 v0.2 / 仅补丁）
- **`dms service died, restart current process!` abort 次数 = 0**（补丁按预期生效）。
- boot 时仍各有一次崩溃，但之后稳定（3 分钟以上 PID 不变）：
  1. DMS 2.0 进程 SIGSEGV：`android::AHandler::deliverMessage`（VNDK30
     `libstagefright_foundation`，null deref，fault addr 0x1）——即
     `LIBSWDAP_PATCH_NOTES.md` 中的 tagged-pointer 根因，未解决。
  2. `audio.service` 随后因 `DEAD_OBJECT` abort（DMS 死亡的连带结果）。
- `lshal`：`vendor.dolby.hardware.dms@2.0::IDms/default` 已注册。
- `dumpsys media.audio_flinger`：`dap`/`gamedap`/`vqe`/`dvl` 均加载；
  `Effect ID 19`（DAP UUID `9d4921da...`）`Registered y`。
- **A14 Dolby UI 完全可用**：`com.dolby.daxappui2/.MainActivity` 显示杜比音效；
  点电源按钮 → effect `Enabled n`；再点 → `Enabled y`；
  切换 电影/音乐 → `DapController: Profile Changed to ...`，
  `DlbDap2Process: setParam(dom/mdee/deon/ieon...)` 实际下发到 DAP。
- 截图：`_device_v03_dolbyui.png`（电影，开）、`_device_v03_dolby_off.png`、
  `_device_v03_dolby_on.png`、`_device_v03_profile_movie.png`。
- 日志：`test_logs_01v03_crash.txt`、`test_logs_01v03_flinger.txt`、
  `test_logs_01v03_logcat.txt`、`test_logs_01v03_state.txt`。

### 9.3 结论
- Opus 的 libswdap 补丁**解决了显式 abort**，DMS 2.0 + A14 Dolby app 的组合在
  boot 后一次崩溃重启即可用，开关、模式、参数下发全部工作。
- 唯一剩余 boot 崩溃来自 CT72 A12/VNDK31 的 DMS 2.0 与 A11 VNDK30
  `libstagefright_foundation` 不匹配；按 OEM-only 规则需 OEM 来源的
  VNDK31/A12 64 位 `libstagefright_foundation.so`（当前工作目录未找到）。
- 手动脚本：`_device_apply_01v03.sh` / `_device_revert_01v03.sh`
  （payload 在设备 `/data/local/tmp/kit01v03`）。
- 测试后 vendor 仍为 v0.3 状态（未回退）；回退执行
  `adb shell sh /data/local/tmp/kit01v03/revert.sh`。

---

## 10. A12 `libstagefright_foundation.so` 修复 boot 崩溃 — 2026-11-21 11:37

来源：`XQ-BC72_Customized_TW_61.1.A.11.88`（Xperia 1 III Android 12）。
`unsin.exe` 解 `super_X-FLASH-ALL-4BA8.sin` → `work/lpunpack.py` 切分区 →
7-Zip 从 `system_a.img` 取文件。

- 64 位：`system/lib64/libstagefright_foundation.so`，219,784 B，
  sha256 `eb149641887f484fbe9363249349500c71caea61e29167640afa223d8aeb349e`
- 32 位：`system/lib/libstagefright_foundation.so`，155,276 B，
  sha256 `2429e66dec...a3375`（未使用）
- 对比 J9110 VNDK30：`/apex/com.android.vndk.v30/lib64/...` 165,544 B，
  sha256 `060ec055...c4ac29`。A12 版多依赖 `libbinder.so`，A11 VNDK30
  `libbinder` 可正常满足。

安装：`/vendor/lib64/libstagefright_foundation.so`
（0644 root:root, `u:object_r:vendor_file:s0`）。J9110 A11 vendor 原本没有此文件。

### 10.1 结果
- **DMS 2.0 boot SIGSEGV 消失**；`audio.service` 的 DEAD_OBJECT abort 也消失。
- 重启后 crash buffer 中 DMS/audio HAL 崩溃计数 = **0**，PID 从 boot 起稳定。
- DMS `maps` 确认加载 `/vendor/lib64/libstagefright_foundation.so`。
- 全设备仅 DMS 进程使用该库，其他 vendor 进程不受影响。
- DMS 2.0 注册正常；DAP effect（Effect ID 11）`Registered y`；
  A14 杜比 UI 电源开/关 → `Enabled y` / `Enabled n` 均正常。
- 日志：`test_logs_01v03_a12lib_{crash,flinger,state}.txt`；
  截图：`_device_v03_a12lib_dolbyui.png`。

### 10.2 三个固件版本的 64 位库对比（均已实际解包）
| 固件 | 设备/Android | 大小 | sha256 前 16 | VNDK | 结果 |
|---|---|---|---|---|---|
| `58.0.A.3.39` | Xperia 1 II / A10 | 184,696 | `1219288996a4c0c0` | 29 | 太旧，不用 |
| `58.1.A.5.530` | Xperia 1 II / A11 | 213,696 | `b5b4338ac1c5e7d2` | 30 | 与 J9110 同代，不解决 tagged-pointer |
| `61.1.A.11.88` | Xperia 1 III / A12 | 219,784 | `eb149641887f484f` | 31 | **实测修复，已采用** |

- 用户写的 `58.1.A.5.330` 本地实际为 `58.1.A.5.530`。
- A10/A11 的 vendor 只有 DMS 1.0；A12（Xperia 1 III）为 DMS 2.0 候选来源。
- 解包文件保留在 `work/x1ii_a10/`、`work/x1ii_a11/`、`work/x1iii_a12/`
  （`parts/` 与 `libs/`，raw super 已删除）。`work/lpunpack2.py` 支持 A10 的
  `header_size=128` 布局。
