# J9110 A14 音效测试套件（每个部分独立）

> 生成：2026-11-20。**只做出套件，没有整合进刷机包，没有修改设备/镜像。**
> 所有组件来自原厂固件；`新建文件夹` 的第三方 Magisk 模块只读参考，**未使用任何文件**。
> 详细交接：`E:\j9110\HANDOFF_AUDIO_KITS_20261120.md`

---

## 1. 套件定位

每个音频部分做成**独立的 Magisk/KernelSU 模块 zip**，可以单独安装、单独测试、单独卸载。
它们不是 ROM 刷机包的一部分，也不会写入 `port/A14_v2/*.img` 或 `j9110_Customized_*_V*.7z`。

| 部分 | 模块 ID | 产物 | 状态 | 说明 |
|---|---|---|---|---|
| 杜比（CT72 源） | `j9110_audio_01_dolby` | `dist/j9110_audio_01_dolby_v0.2-ct72-20261121.zip` | 部分可用（UI/控制），boot 仍 SIGABRT | CT72（A14 system/A12 vendor）DMS 2.0 能注册、A14 Dolby app 可保持打开并控制 DAP；32 位 libswdap boot 时仍 SIGABRT/reconnect |
| 360 Reality Audio（Spatializer） | `j9110_audio_02_360ra` | `dist/j9110_audio_02_360ra_v0.1-20261120.zip` | **CT72 实测失败** | `Spatializer no supportted on this device`；CT72 lib 是处理器，需要 AIDL Spatializer HAL |
| 360 Upmix | `j9110_audio_03_upmix` | `dist/j9110_audio_03_upmix_v0.1-20261120.zip` | **CT72/DE72 均失败** | CT72 `lib360raupmix` 无 `EffectCreate`；DE72 `libtsrupmix` 能加载但 HAL 缺 `360ra_upmix_headphone` |
| DSEE Ultimate | — | `04_dsee_ultimate/README.md` | **未做成模块** | wrapper ABI 不兼容（3→4 参数），需换 audio HAL |
| 智能风噪（DNNR） | `j9110_audio_05_windnoise` | `dist/j9110_audio_05_windnoise_v0.1-20261120.zip`（不可用，勿刷） | **仍不可用** | BE72/AT52 有 32 位 `libdnnrwrapper`，但依赖 `devsec_get_secure_data`（secd@1.1）和加密模型；J9110 A11 只有 secd@1.0，无该接口 |
| 原厂 A11 杜比回退 | `j9110_audio_06_a11_dolby` | `dist/j9110_audio_06_a11_dolby_v0.1-20261120.zip` | UI 部分已实测成功 | A11 `DaxUI` 以 user app 安装即可打开、电源开关有效；A11 `daxService` 因 persistent 不能 user-update，完整模块仍需 system/Magisk |

> **实机测试记录（2026-11-21）**：`TEST_RESULTS_20261121.md`
> 设备当前无 Magisk/KernelSU，本轮用 `adb root` + 手动 vendor 覆盖测试。
> 结论：05 硬阻断（J9110 32 位 audio HAL，DE72/CT72 都只有 64 位 DNNR）；
> 01 的 DE72 版本不稳定，**CT72 版本明显更好**（详见下）；
> 06 的 A11 UI 已成功（user app 方式）。
>
> **CT72 检查（2026-11-21）**：
> - CT72 TW/CN 的 Dolby vendor 文件**逐字节相同**；CT72 是 A14 system + **A12 vendor baseline**，
>   比 DE72（A13）更接近 J9110 A11。
> - 05：CT72 也只有 `lib64/soundfx/libdnnrwrapper.so`（无 32 位）。**2026-11-21 复核**：
>   BE72（Xperia 5 III A13）和 AT52（Xperia 1 II A10/A12）有 32 位
>   `libdnnrwrapper`，位数问题解决；但它们依赖 `libaudiosnpewrapper` ->
>   `libaudiokeymgr` -> `devsec_get_secure_data`（secd@1.1），而 J9110 A11 只有
>   secd@1.0、没有该接口；模型 `windnoise_reduction.data` 也是加密的（无明文 `.dlc`）。
>   05 仍不可用，详见 §11 of `HANDOFF_05_WINDNOISE_DNNR_20261121.md`。
> - 01：改用 CT72 源后，DMS 2.0 注册、`dap/gamedap/dvl/znr` 加载、
>   A14 Dolby app 保持打开并创建 `DolbyAudioEffect`，电源/自定义控件可用，
>   DAP `setParam(gebs=...)` 可见；但 boot 时 32 位 `libswdap` 仍 SIGABRT/reconnect，
>   属于同一 A11-32-bit-HAL 兼容问题。可作为 Dolby 的最佳 OEM 源继续打磨。
> - 02/03：CT72 有 `lib360raupmix`、`lib360ravirtualizer`、`lib360raspeakervirtualizer`、
>   `libupmix-lib`（32/64），与 DE72 的 `libtsrupmix/libtsrspatializer` 不同，待下一轮测试。
>
> **libswdap 32-bit patch**：已试（`LIBSWDAP_PATCH_NOTES.md`）。
> 把 `serviceDeathHandle` 的 `__android_log_assert` 改成 `pop {r7,pc}` 后，显式
> `dms service died` abort 消失；但 DMS 2.0 服务仍因 VNDK/libstagefright_foundation
> tagged-pointer 问题崩溃，audio HAL 仍以 HIDL DEAD_OBJECT 重启。
> 补丁未加入 kit；当前设备已恢复 A11 vendor。
>
> **05 详细报告（给 Gemini/其他 AI）**：`E:\j9110\HANDOFF_05_WINDNOISE_DNNR_20261121.md`

---

## 2. “独立”的边界

- **每个 zip 都可以单独安装**，不依赖其他套件。
- **Dolby 二选一**：`01`（DE72 DMS2）与 `06`（A11 回退）互斥，`customize.sh` 会检测并 abort。
- **audio_effects.xml 冲突**：`01/02/03/05` 各自带一份完整的 `/vendor/etc/audio_effects.xml`
  （A11 基础 + 本部分条目）。同时安装两个时，Magisk 的 overlay 只会有一个生效；
  这是“独立测试”的取舍。需要组合时，用 `build_kits.py` 里的 `make_xml()` 生成一份合并 XML，
  或修改一个模块的 XML，不要把多个完整 XML 模块叠在一起。
- `02/03/05` 不会 abort，但 `customize.sh` 会打印警告，提示已有其他 audio_effects 模块。

---

## 3. 来源

- DE72 组件：`E:\j9110\work\de72_audio_export`（来自 XQ-DE72 67.2.F.2.209 原厂 super）。
- A11 回退组件：`E:\j9110\work\a11_dolby_fallback_export`（来自 J9110 A11 原厂 system）。
- 没有读取/复制 `E:\j9110\新建文件夹` 两个第三方模块中的任何文件。
- 构建脚本：`build_kits.py`（PC 端，可重复生成）。
- 产物校验：`dist/SHA256SUMS`、`dist/MANIFEST.csv`。

---

## 4. 安装与测试（由用户/下一个 AI 执行，AI 本次未执行）

1. 一次只装一个 zip（Magisk app → Modules → Install from storage，或 KernelSU）。
2. 重启。
3. 运行只读检查脚本（不要修改设备）：
   ```
   adb push VERIFY_ON_DEVICE.sh /data/local/tmp/
   adb shell sh /data/local/tmp/VERIFY_ON_DEVICE.sh
   ```
   或直接在设备终端执行。
4. 查看 `/data/adb/j9110_audio_*.log` 与 logcat：
   ```
   adb logcat -d | grep -iE "avc:|hal_dms|audioserver|dolby|dnnr|tsr|upmix"
   ```
5. 卸载：Magisk/KernelSU 里移除模块并重启；`06` 的 `uninstall.sh` 会重新启用 A14 DolbySound。

**不要**把任何 zip 解压进 `port/A14_v2` 或 V5 刷机包；它们只作为 Magisk 模块使用。

---

## 5. 各模块预期与风险

### 01 DE72 Dolby（实验）
- 把 DE72 `vendor.dolby.hardware.dms@2.0-service` 放到 A11 的
  `/vendor/bin/hw/vendor.dolby.hardware.dms@1.0-service` 路径，沿用 init 的启动和
  `hal_dms_default_exec` SELinux 上下文。
- 替换 `libswdap/libswgamedap/libswvqe/libdlbvol`、DMS 2.0 库、`dax-default.xml`、
  `audio_effects.xml`。
- 保留 A14 `DolbySound`/`daxService`（它们本来就期望 DMS 2.0）。
- 风险：A11 `hal_dms_default` 策略可能缺 2.0 新操作；VINTF 仍写 1.0；C2 杜比解码未纳入；
  Magisk overlay 的文件 SELinux label 可能需要 `chcon`/策略修正。
- 失败就回退 `06`。

### 02 360RA Spatializer（实验，预期不完整）
- 加入 `libtsrspatializer/libtsrspkenhance/libXtcApi/libiVpt*`、`XTC_speaker_coef.hki`、
  `spatializer` effect。
- A11 audio policy 没有 `spatial output`（`AUDIO_OUTPUT_FLAG_SPATIALIZER`），
  HAL 也未必支持 13.1.8；可能只看到库加载，听感不变。
- 现有 A14 360RA 应用不改。

### 03 360 Upmix（实验）
- 加入 `libtsrupmix` + `libupmix-lib`、`upmix` effect。
- 效果输出 `AUDIO_CHANNEL_OUT_13POINT_360RA`；A11 HAL 可能不支持。
- 现有 A14 360RA 应用不改。

### 04 DSEE Ultimate（不做模块）
- wrapper 构造函数 3→4 参数、`getHeqCodecType`→`getDrxCodecType`；
  J9110 `audio.primary.msmnile.so` 不能直接换 DE72 wrapper。
- 需换 taro/kalama audio HAL，硬件平台不同，不可行。
- 保留现有 A11 DSEE HX。

### 05 智能风噪 DNNR（最可能可用）
- 加入 `libdnnrwrapper`（仅 64 位）、4 个 `windnoise_reduction*.data`、64 位 `libznrwrapper`。
- `audio_effects.xml` 把 `DNNR` 加到 `mic`/`camcorder` preprocess。
- 设置开关通过 `AudioManager.setParameters`；A11 HAL 可能不识别，效果可能常开/常关。

### 06 A11 杜比回退（可行）
- A11 `DaxUI`/`daxService` 放在 `/system/priv-app`（Magisk overlay），
  用空 `placeholder.apk` bind mount 隐藏 A14 的 `/system_ext/priv-app/daxService` 和
  `DolbySound` APK。
- vendor 完全不动（已经是 A11 OEM DMS 1.0，逐字节一致）。
- 首次启动清 DAP 数据库和 daxService 数据。
- 风险：`DAP_PARAMS_UPDATE` 广播契约、`DOLBY_UPDATE_BROADCAST` 权限未定义、隐藏 API、
  A11 UI 较旧。

---

## 6. 重新构建

```bash
cd E:/j9110/work/audio_kits_20261120
python build_kits.py
```

要求：
- `E:\j9110\work\de72_audio_export` 存在且完整。
- `E:\j9110\work\a11_dolby_fallback_export` 存在且完整。
- Python 3（Windows 或 WSL 均可）。

产物在 `dist/`，每个 zip 独立；`SHA256SUMS`/`MANIFEST.csv` 会刷新。

---

## 7. 本次没有做的事

- 没有安装/刷入任何模块。
- 没有修改 `port/A14_v2` 的任何镜像。
- 没有修改 V5 7z 刷机包。
- 没有在设备上执行任何写操作（分析阶段只做过只读 adb 查询）。
- 没有使用第三方 Magisk 模块文件。
