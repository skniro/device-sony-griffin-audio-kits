# 通知栏“声音和显示屏状态”缺音频状态 — 交接给 Gemini（2026-11-21）

> 设备当前正在被 Gemini 使用。本文只是离线分析/交接，**不要在有其他人在操作设备时自动点按/重启/改设置**。
> 假状态的 `system_v15` 镜像和 7z 已删除，没有刷入设备；设备当前是 `system_v14`。

## 1. 现象

展开通知栏后，“声音和显示屏状态”只有：
- `标准模式`（display_mode_view）
- `更多信息`、`1 个应用处于活动状态`

缺少音频状态（`audio_layout` / `audio_mode_view` / `audio_mode_settings`）。

## 2. 根因链

1. SystemUI `MediaModeController.updateAudioDescription()`
   （`work/tmp/systemui_dec/dis2/com/sonymobile/systemui/media/MediaModeController.smali`）
   查询：
   ```
   content://jp.co.sony.mc.providers.audiomode/audio_mode_description
   ```
   取 `mode_description`、`settings_componentname`、`show_audio_mode_in_qqs`。
   `show_audio_mode_in_qqs != 1` 时隐藏 `audio_layout`。
2. `AudioModeProviderService.checkAudioMode()`
   （`work/tmp/audiomode/dis/jp/co/sony/mc/providers/audiomode/AudioModeProviderService.smali`）
   轮询：
   ```java
   mAudioManager.getParameters("somc_audio_current_mode")
   ```
   解析 `key=value`，value 必须是 `ModeHolder.mDescriptionMap` 里已知的 mode。
3. J9110 A11 HAL 对 `somc_audio_current_mode` 返回空
   → `ModeHolder.mCurrentMode` 保持空
   → `getShowAudioModeInQQS()` 返回 0
   → SystemUI 隐藏音频状态。

`ModeHolder.getShowAudioModeInQQS()` 逻辑：mode 不是 `no_media_sound` 且不是空串时返回 1。

## 3. 已知 mode → 文案/组件（AudioModeProvider 资源）

| mode | 描述 | 设置组件 |
|---|---|---|
| `dolby_atmos` | Dolby Atmos | `com.sonyericsson.soundenhancement/.AudioEffectMenuForDolbyAudioActivity` |
| `dolby_atmos_music` 等 | Dolby Sound (Music/…) | 同上 |
| `360_upmix` | 360 Upmix | 同上 |
| `360_ra` | 360 Reality Audio | 同上 |
| `dsee_ultimate` | DSEE | 同上 |
| `normal` | Others | 同上 |
| `no_effect` | No effect | 同上 |
| `no_media_sound` | No sound | —（此项会隐藏） |
| `ge` | Game | 空组件 |

## 4. 之前的“假修复”（已废弃）

曾做过 `somc_audio_current_mode=dolby_atmos` 的**写死** hook，构建了 `system_v15`；
这是假状态（不管 Dolby 开关都显示 Dolby Atmos），已删除：
- `port/system_v15_audiostatus_20261121/`
- `port/j9110_system_v15_audiostatus_20261121.7z(.sha256)`
- `port/A14_v2/system_v15.img`

framework smali 已恢复到 `system_v14` 状态
（`work/fw_dolby/classes2_v14_restored.dex` 哈希一致：`48d12cac…ca4d`）。

## 5. 推荐的真正修复

### 5.1 数据来源（真实状态）
SoundEnhancement `DolbyEffectSettings` 实际会调用：
```java
AudioManager.setParameters("dolby_dap_enable=1") // 或 0
```
`DolbyEffectSettings.setDAPStatusWithAudioManager()`。
360 Upmix 实际会调用：
```java
AudioManager.setParameters("360ra_upmix_headphone=1") // 或 0
```
`AudioEffectMenuFragment.setHeadphoneUpmixStateInternal()`。

可以在 framework `AudioManager.setParameters` 里拦截这两个 key，
把真实开关写入**跨进程持久存储**，例如：
```
persist.j9110.dolby_on   = 1/0
persist.j9110.upmix_on   = 1/0
```
然后 `AudioManager.getParameters("somc_audio_current_mode")` 返回：
- `upmix_on=1` → `somc_audio_current_mode=360_upmix`
- 否则 `dolby_on=1` → `somc_audio_current_mode=dolby_atmos`
- 否则 → `somc_audio_current_mode=no_effect`

这样 AudioModeProvider 会每秒轮询到真实状态，SystemUI 的音频行会跟着 Dolby/Upmix 开关变化。

### 5.2 跨进程存储注意
- 属性写发生在 SoundEnhancement / daxService 进程；读发生在
  `jp.co.sony.mc.providers.audiomode` 进程。
- 本 port 的 `platform_app` 目前是 permissive（avc 日志 `permissive=1`），
  `SystemProperties.set("persist.j9110.*")` 大概率能写；用
  `logcat | grep avc` 验证。若被拒，需要 vendor sepolicy 允许
  `platform_app`/`priv_app` 写 `persist.j9110_*_prop`，或换其它共享存储。
- 属性默认值用 `0`，避免未初始化时误报。

### 5.3 已知限制
- Dolby 的 **profile**（Movie/Music/Dynamic/Custom）走
  `DolbyAudioEffect.setProfile()`，不经过 `AudioManager.setParameters`，
  所以第一版只能显示 “Dolby Atmos”，不能显示具体 profile。
  要显示 profile，需要再 hook `DolbyAudioEffect.setProfile` 或查询 DAP effect。
- DSEE HX 也可以后续映射到 `dsee_ultimate`/类似 mode（若找到它的 setParameters 路径）。

### 5.4 代码位置
- SystemUI：`/system_ext/priv-app/SystemUI/SystemUI.apk`
  - 本地：`work/tmp/SystemUI.apk`
  - 反编译：`work/tmp/systemui_dec/dis2/...`
- AudioModeProvider：`/product/app/AudioModeProvider/AudioModeProvider.apk`
  - 本地：`work/tmp/audiomode/AudioModeProvider.apk`
  - 反编译：`work/tmp/audiomode/dis/...`
- framework smali：`work/fw_dolby/smali2/android/media/AudioManager.smali`
- 当前稳定 system：`port/A14_v2/system_v14.img`
- 稳定 vendor：`port/vendor_v6_stable_20261121/vendor_v6.sparse.img`

## 6. 测试清单（设备空闲时）
1. 实现后构建新 system 镜像（v16），刷 `system_a`，保留 `/data`。
2. 播放音乐，展开通知栏：
   - Dolby 开 → 音频行显示 “Dolby Atmos”；
   - Dolby 关 → 显示 “No effect”；
   - 360 Upmix 开 → 显示 “360 Upmix”。
3. 点齿轮 → 打开 `AudioEffectMenuForDolbyAudioActivity`。
4. `logcat -s MediaModeController AudioModeProviderService` 看 mode 更新；
   如属性写失败，查 `avc denied`。
5. 回退：刷回 `system_v14.img`。

## 7. 不要做
- 不要刷已删除的假 `system_v15`。
- 不要在 Gemini 操作设备时自动点按/重启。
- 不要使用第三方模块文件。
