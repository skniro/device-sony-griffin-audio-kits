# 03 Upmix v0.2 实机测试准备（在已整合 Dolby 的 vendor_v4 之上）

设备当前已刷入：
- `system_v11.img`：framework.jar 中 `AudioManager.getParameters("dolby_enable")`
  返回 `dolby_enable=1`，设置里的“音频设定”已出现 Dolby Sound。
- `vendor_v4.img`：CT72 Dolby DMS 2.0 + 补丁 libswdap + A12 libstagefright_foundation。

本目录是 **03 Upmix v0.2** 的手动测试包，不会覆盖 Dolby：
- `vendor/lib/libupmix-lib.so`
- `vendor/lib/soundfx/libtsrupmix.so`
- `vendor/lib64/libupmix-lib.so`
- `vendor/lib64/soundfx/libtsrupmix.so`
- `etc/audio_effects_combined.xml`：01 Dolby 全部条目 + `upmix` 库/effect +
  music postprocess 的 `<apply effect="upmix"/>`。
- `apply_03.sh` / `revert_03.sh` / `diagnose_03.sh`

## 1. 推送并安装

```bash
adb push E:/j9110/work/03_upmix_device_test /data/local/tmp/kit03
adb shell sh /data/local/tmp/kit03/apply_03.sh
adb reboot
```

`apply_03.sh` 会：
- 备份 `/vendor/etc/audio_effects.xml`、`/vendor/build.prop` 到
  `/data/local/tmp/kit03/backup/`；
- 写入 4 个 upmix 库（`vendor_file`）；
- 写入合并后的 `audio_effects.xml`（`vendor_configs_file`）；
- 在 `/vendor/build.prop` 追加：
  ```
  vendor.360ra.effect=1
  ro.audio.ignore_effects=false
  ro.360ra.music_stream=true
  ```

## 2. 重启后先看诊断

```bash
adb shell sh /data/local/tmp/kit03/diagnose_03.sh
```

重点：
- 三个属性是否都读到（`ro.*` 必须在 build.prop 里，重启后生效）；
- `/data/vendor/360ra` 是否已有 `upmix.music.*.bin`、`upl.*.bin`、`*.hki.config`
  （当前设备已有，由 `jp.co.sony.threesixtyra.system` 写入）；
- `dumpsys media.audio_flinger` 是否出现 upmix/tsr 库，或 `Libraries NOT loaded`；
- `logcat` 里是否出现 `TsrUpm`、`upm lib`、`root path`、`avc: ... 360ra`。

## 3. SELinux 判定测试

先正常听一次（有线耳机，播放音乐）。然后：

```bash
adb shell setenforce 0
# 播放音乐/切换一次输出，让 upmix 重新初始化
adb shell sh /data/local/tmp/kit03/diagnose_03.sh
adb shell 'logcat -d | grep -iE "avc:.*(360ra|threesixty|vendor_data_file)"'
adb shell setenforce 1
```

判定：
- **permissive 下 upmix 能加载/生效** → SELinux 是阻塞点。把上面的 `avc denied`
  记录发回来，再设计 vendor sepolicy（允许 app 写、HAL 读
  `vendor_data_file`/`threesixtyra_vendor_data_file`）。
- **permissive 下仍不工作** → 可能设备上的 A14 360RA app 与 pdx237 版不同；
  需要找 OEM pdx237 的 `ThreeSixtyRASystem`（不能用第三方模块里的文件）。

## 4. 回退

```bash
adb shell sh /data/local/tmp/kit03/revert_03.sh
adb reboot
```

回退会恢复 `/vendor/build.prop` 和 `audio_effects.xml`，并删除 4 个 upmix 库；
Dolby 不受影响。

## 注意

- 不要直接安装 `dist/j9110_audio_03_upmix_v0.2-*.zip`：它的 `audio_effects.xml`
  会覆盖 Dolby 的 XML。本目录使用合并 XML，专门避免这个问题。
- `setenforce 0` 是临时全局 permissive，仅用于判定；测完立刻 `setenforce 1`。
- `vendor.360ra.effect` 是普通 `vendor.` 属性，也可以运行时 `setprop`；但
  `ro.audio.ignore_effects`、`ro.360ra.music_stream` 是 `ro.*`，只能放 build.prop
  并重启。
