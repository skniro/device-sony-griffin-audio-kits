# HANDOFF 鈥?J9110 A14 闊虫晥鐙珛娴嬭瘯濂椾欢锛?026-11-20锛?
> 缁欎笅涓€涓?AI锛氭湰娆″彧鈥滃仛鍑哄浠垛€濓紝**娌℃湁鏁村悎杩涘埛鏈哄寘銆佹病鏈夊畨瑁呫€佹病鏈夊埛鏈恒€佹病鏈夋敼璁惧**銆?> 濂椾欢鏍圭洰褰曪細`E:\j9110\work\audio_kits_20261120\`
> 鎬昏鏄庯細`E:\j9110\work\audio_kits_20261120\README.md`
> 鍓嶅簭鍒嗘瀽锛歚E:\j9110\HANDOFF_AUDIO_20261120.md`銆乣E:\j9110\work\de72_audio_export\README_闊虫晥缁勪欢娓呭崟涓庣Щ妞嶈鏄?md`

---

## 0. 涓€鍙ヨ瘽鐘舵€?
宸叉妸 Dolby / 360RA / 360 Upmix / DSEE / 鏅鸿兘椋庡櫔 浜斾釜閮ㄥ垎鍒嗗埆鍋氭垚**鐙珛鐨?Magisk/KernelSU 妯″潡 zip**锛圖SEE 涓哄垎鏋?only锛屼笉鍋氭ā鍧楋級锛屽叏閮ㄦ潵鑷師鍘傜粍浠讹紝鏀惧湪 `dist/`锛涙湭杩涘埛鏈哄寘銆傚彟鏈変竴涓師鍘?A11 鏉滄瘮鍥為€€妯″潡浣滀负 Dolby 鐨勫鐢ㄦ柟妗堛€?**2026-11-21 宸插仛棣栬疆瀹炴満娴嬭瘯锛堣澶囨棤 Magisk锛屾墜鍔?vendor 瑕嗙洊锛夛細05 纭樆鏂紱01 閮ㄥ垎鎴愬姛浣嗕笉绋冲畾锛?6 鐨?A11 UI user app 鎴愬姛銆傝瑙?`TEST_RESULTS_20261121.md`銆?*

---

## 1. 浜х墿

鏍圭洰褰曪細`E:\j9110\work\audio_kits_20261120\`

| 閮ㄥ垎 | 妯″潡 ID | zip | 鐘舵€?|
|---|---|---|---|
| CT72 Dolby锛圖MS2/DAP锛?| `j9110_audio_01_dolby` | `dist/j9110_audio_01_dolby_v0.2-ct72-20261121.zip` | 閮ㄥ垎鍙敤锛圲I/鎺у埗锛夛紝boot 浠?SIGABRT |
| 360RA Spatializer | `j9110_audio_02_360ra` | `dist/j9110_audio_02_360ra_v0.1-20261120.zip` | 瀹為獙鎬э紝棰勬湡涓嶅畬鏁?|
| 360 Upmix | `j9110_audio_03_upmix` | `dist/j9110_audio_03_upmix_v0.1-20261120.zip` | 瀹為獙鎬?|
| DSEE Ultimate | 鈥?| `04_dsee_ultimate/README.md` | 鏈仛妯″潡锛圓BI 涓嶅吋瀹癸級 |
| 鏅鸿兘椋庡櫔锛圖NNR锛?| `j9110_audio_05_windnoise` | `dist/j9110_audio_05_windnoise_v0.1-20261120.zip` | 鏈€鍙兘鍙敤 |
| 鍘熷巶 A11 鏉滄瘮鍥為€€ | `j9110_audio_06_a11_dolby` | `dist/j9110_audio_06_a11_dolby_v0.1-20261120.zip` | 鍙鍥為€€ |

SHA-256锛?
```
8fd6619d44eed7e0497e2e5703bb70466d4bbdf1e3d9cfa5813aa85b0422217b  j9110_audio_01_dolby_v0.2-ct72-20261121.zip
7839d388df95f7c8e3cd12fe1dfd41ef546052486ff395b48a593dcb9a946fbd  j9110_audio_02_360ra_v0.1-20261120.zip
ea77c34cb043db49caacef45766d193547044fd20a6d42528c5187730638c58b  j9110_audio_03_upmix_v0.1-20261120.zip
649aea0bb6769cc04fb9220a43b078b861e4ecbe3532810f72e97edc28ed9fe2  j9110_audio_05_windnoise_v0.1-20261120.zip
1fd39d314061f7d3e6a7acabba2b5818d6ccdc903fe317cb0f233bfe5405c11f  j9110_audio_06_a11_dolby_v0.1-20261120.zip
```

`dist/SHA256SUMS`銆乣dist/MANIFEST.csv` 宸茬敓鎴愩€俙build_kits.py` 鏄敮涓€鏋勫缓鍏ュ彛锛屽彲閲嶅鐢熸垚銆?
---

## 2. 姣忎釜妯″潡鍋氫粈涔?
### 2.1 `01_dolby`锛圖E72 Dolby锛屽疄楠岋級

- 鎶?DE72 `vendor.dolby.hardware.dms@2.0-service` **鏀惧埌 A11 鐨?1.0 鏈嶅姟璺緞**锛?  `system/vendor/bin/hw/vendor.dolby.hardware.dms@1.0-service`銆?  杩欐牱 init 浠嶆寜 A11 rc 鍚姩锛屾部鐢?`hal_dms_default_exec` SELinux 涓婁笅鏂囷紝涓嶉渶瑕佹柊 rc/鍩熴€?- 瑕嗙洊 DE72 鐨?`libswdap/libswgamedap/libswvqe/libdlbvol`銆丏MS 2.0 鎺ュ彛/瀹炵幇銆?  `libdlbdsservice`銆乣libdapparamstorage`銆乣libdeccfg`銆乣dax-default.xml`銆?  `media_codecs_dolby_audio.xml`銆?- 瑕嗙洊 `/vendor/etc/audio_effects.xml`锛屽姞鍏?DAP/GAME/VQE/Volume 鏉＄洰銆?- 淇濈暀 A14 `DolbySound`/`daxService`锛堝畠浠湰鏉ュ氨缁戝畾 DMS 2.0锛夈€?- 鏈寘鍚細C2 鏉滄瘮瑙ｇ爜鏈嶅姟锛坄vendor.dolby.media.c2@1.0-service`銆乣libcodec2_*`锛夈€?  A15 鐨?DolbySound APK銆?- 涓昏椋庨櫓锛欰11 `hal_dms_default` 绛栫暐鍙兘缂?2.0 鏂版搷浣滐紱VINTF 浠嶅０鏄?1.0锛?  Magisk overlay 鏂囦欢鐨?SELinux label 鍙兘闇€瑕?`chcon` 鎴栫瓥鐣ヤ慨姝ｃ€?
### 2.2 `02_360ra`锛圫patializer锛屽疄楠岋級

- 鍔犲叆 `libtsrspatializer`銆乣libtsrspkenhance`銆乣libXtcApi`銆乣libiVpt*`銆乣XTC_speaker_coef.hki`銆?- `audio_effects.xml` 澧炲姞 `spatializer`銆?- 鐜版湁 A14 360RA 搴旂敤涓嶆敼銆?- **棰勬湡涓嶅畬鏁?*锛欰11 audio policy 娌℃湁 `spatial output` / `AUDIO_OUTPUT_FLAG_SPATIALIZER`锛?  HAL 涔熸湭蹇呮敮鎸?13.1.8銆傝繖涓ā鍧椾富瑕侀獙璇佸簱鑳藉惁鍔犺浇銆?
### 2.3 `03_upmix`锛?60 Upmix锛屽疄楠岋級

- 鍔犲叆 `libtsrupmix` + `libupmix-lib`锛?2/64锛夛紝`audio_effects.xml` 澧炲姞 `upmix`銆?- 鐜版湁 A14 360RA 搴旂敤涓嶆敼銆?- 椋庨櫓锛氳緭鍑?`AUDIO_CHANNEL_OUT_13POINT_360RA`锛孉11 HAL 鍙兘涓嶆敮鎸併€?
### 2.4 `04_dsee_ultimate`锛堜笉鍋氭ā鍧楋級

- DE72 wrapper 鐨勬瀯閫犲嚱鏁版槸 4 涓?int锛孉11 HAL 璋冪敤 3 涓?int锛涜繕鏈?  `getHeqCodecType`鈫抈getDrxCodecType`銆備笉鑳藉崟鎹?`.so`銆?- 闇€鎹?taro/kalama audio HAL锛孞9110锛圫M8150/msmnile锛変笉鍙兘銆?- 鍙暀 README锛屼笉瑕佺敓鎴愬彲鍒锋ā鍧楋紱淇濈暀鐜版湁 A11 DSEE HX銆?
### 2.5 `05_windnoise`锛圖NNR锛屾渶鍙兘鍙敤锛?
- 鍔犲叆 `libdnnrwrapper.so`锛堜粎 64 浣嶏級銆? 涓?`windnoise_reduction*.data`銆?  64 浣?`libznrwrapper.so`銆?- `audio_effects.xml` 澧炲姞 `DNNR`锛屽苟 apply 鍒?`mic`/`camcorder` preprocess銆?- 椋庨櫓锛氳缃紑鍏抽€氳繃 `AudioManager.setParameters` 涓嬪彂锛孉11 HAL 鍙兘涓嶈瘑鍒紝
  鏁堟灉鍙兘甯稿紑/甯稿叧銆?
### 2.6 `06_a11_dolby`锛圓11 鍥為€€锛屽彲琛岋級

- A11 `DaxUI`锛坄com.dolby.daxappui`锛? `daxService`锛坄com.dolby.daxservice`锛夋斁鍦?  `system/priv-app`锛岀敱 Magisk overlay 鎻愪緵銆?- 鐢?0 瀛楄妭 `placeholder.apk` bind mount 闅愯棌 A14 鐨勶細
  `/system_ext/priv-app/daxService/daxService.apk`
  `/system_ext/priv-app/DolbySound/DolbySound.apk`
- 淇濈暀 A14 `SoundEnhancement`锛坄DolbyEffectActivity` 鐩存帴鎺у埗 DAP UUID锛夈€?- vendor 瀹屽叏涓嶅姩锛堝綋鍓?vendor 宸叉槸 A11 OEM DMS 1.0锛屼笌 OEM 閫愬瓧鑺備竴鑷达級銆?- 棣栨鍚姩娓?`/data/vendor/dolby/{dap,dax}_sqlite3.db` 鍜?daxService app data銆?- 椋庨櫓锛歚DAP_PARAMS_UPDATE` 骞挎挱濂戠害銆乣DOLBY_UPDATE_BROADCAST` 鏉冮檺鍦?A14 鏈畾涔夈€?  闅愯棌 API銆丄11 UI 杈冩棫锛圖AX3_1.1.1锛夈€?- 涓?`01` 浜掓枼锛沗customize.sh` 浼氭娴嬪苟 abort銆?
---

## 3. 鐙珛鎬?鍐茬獊瑙勫垯

- 姣忎釜 zip 鍙崟鐙畨瑁呫€?- `01` 涓?`06` 浜掓枼锛圖olby 浜岄€変竴锛夈€?- `01/02/03/05` 鍚勮嚜甯﹀畬鏁?`audio_effects.xml`锛?*涓嶈鍚屾椂瑁呬袱涓?*锛?  Magisk overlay 鍙湁涓€涓敓鏁堛€俙customize.sh` 浼氳鍛娿€?- 闇€瑕佺粍鍚堬紙渚嬪 Dolby + 椋庡櫔锛夋椂锛岀敤 `build_kits.py` 閲岀殑 `make_xml()` 鐢熸垚鍚堝苟 XML锛?  鎴栦慨鏀逛竴涓ā鍧楃殑 XML锛涗笉瑕佺洿鎺ュ彔涓や釜瀹屾暣 XML 妯″潡銆?- `06` 涓嶄慨鏀?vendor锛屽拰 `02/03/05` 鐨?audio_effects 涓嶅啿绐侊紙浣?06 涓?01 鍐茬獊锛夈€?
---

## 4. 宸插畬鎴愮殑绂荤嚎鏍￠獙

- 姣忎釜 zip 鐨?`unzip` 缁撴瀯姝ｇ‘锛歚module.prop`銆乣customize.sh`銆乣post-fs-data.sh`銆?  `service.sh`銆乣uninstall.sh`銆乣system/...`銆?- 鎵€鏈?`.sh` 閫氳繃 `bash -n`銆?- 姣忎釜 `audio_effects.xml` 閫氳繃 XML 瑙ｆ瀽锛涙潯鐩鏌ワ細
  - 01锛歚dvl/gamedap/vqe` + 6 涓?dlb listener + gamedap/vqe锛?  - 02锛歚spatializer`锛?  - 03锛歚upmix`锛?  - 05锛歚dnnr` + `DNNR`锛宲reprocess mic/camorder 鏈?`DNNR`銆?- 鎵€鏈夋枃浠舵潵鑷師鍘傚鍑猴紱娌℃湁璇诲彇绗笁鏂规ā鍧?zip銆?
**娌℃湁鍋氱殑鏍￠獙**锛氭病鏈夊湪 Magisk/KernelSU 鐜瀹夎锛屾病鏈夊湪璁惧涓婂惎鍔?娴嬭瘯锛?娌℃湁楠岃瘉 SELinux label銆乂INTF銆乤udio HAL 鍙傛暟銆傝繖鏄笅涓€姝ュ疄鏈哄伐浣溿€?
### 4.5 瀹炴満娴嬭瘯缁撴灉锛?026-11-21锛宍TEST_RESULTS_20261121.md`锛?
璁惧 `QV72077F2Z` 褰撳墠**娌℃湁 Magisk/KernelSU**锛坄/data/adb` 涓虹┖锛夛紝鎵€浠ユ湰杞敤
`adb root` + 鎵嬪姩 vendor 瑕嗙洊/鎭㈠娴嬭瘯锛屼笉鏄€氳繃 kit zip 瀹夎銆?
- **05 椋庡櫔 DNNR锛氬け璐ワ紙纭樆鏂級**
  - `/vendor/bin/hw/android.hardware.audio.service` 鏄?32 浣嶏紙ELF class 1锛夈€?  - `EffectsFactoryConfigLoader` 鍦?`/vendor/lib/soundfx` 鎵句笉鍒?`libdnnrwrapper.so`銆?  - DE72 鍙湁 `lib64/soundfx/libdnnrwrapper.so`锛屾病鏈?32 浣嶇増鏈€?  - 缁撹锛欽9110 涓?05 涓嶅彲鐢紱闄ら潪鏈?32 浣?OEM DNNR 鎴?64 浣?audio HAL銆?  - 宸叉仮澶?vendor 鍘熺姸銆?  - **璇︾粏 05 鎶ュ憡锛堢粰 Gemini/鍏朵粬 AI锛?*锛歚E:\j9110\HANDOFF_05_WINDNOISE_DNNR_20261121.md`
    锛堝惈 DE72/CT72 缁勪欢娓呭崟銆佸搱甯屻€佸鐜?鍥為€€鍛戒护銆佸彲琛岃矾寰勶級銆?- **01 DE72 Dolby锛氶儴鍒嗘垚鍔熶絾涓嶇ǔ瀹?*
  - DE72 2.0 鏈嶅姟鏀惧埌 A11 1.0 璺緞鍚庯紝DMS 2.0 **鑳芥敞鍐?*
    锛坄Registered vendor.dolby.hardware.dms@2.0::IDms/default`锛夛紝
    `DAP`/`gamedap` 鑳藉姞杞斤紝A14 daxService 鑳借繛涓婂苟鍒涘缓 effect
    锛坄DAP library version: MOBILE v1.6.1`锛夈€?  - 浣?boot 鏃?32 浣?OEM `libswdap` 鍦?`dolby::EffectContext::serviceDeathHandle()`
    SIGABRT锛宍audio.service` 涔?SIGABRT锛涙湇鍔￠噸鍚悗鎭㈠銆?  - A14 SoundEnhancement 鐨?Dolby 寮€鍏崇偣鍑诲悗浠?`checked=false`锛?    `DolbyEffect On status cached: off`锛汚14 DolbySound 鍚姩绾?2 绉掑悗閫€鍑恒€?  - 鎺ㄦ祴锛氱涓夋柟妯″潡鐨?32 浣?`libswdap` 鏄?bbn 淇敼杩囩殑锛汷EM-only 鍘熷巶 32 浣?lib
    鍦?A11 32 浣?HAL 涓婂吋瀹规€т笉瓒炽€?1 涓嶈兘浣滀负鏈€缁堟柟妗堛€?  - vendor 宸叉仮澶?A11 DMS 1.0锛坄audio_effects.xml` sha256 `f9a19de0...`锛夈€?- **06 A11 鍥為€€锛歎I 閮ㄥ垎鎴愬姛**
  - A11 `daxService.apk` 浣滀负 user app 鏇存柊澶辫触锛?    `INSTALL_FAILED_INVALID_APK: Package com.dolby.daxservice is a persistent app. Persistent apps are not updateable.`
  - A11 `DaxUI.apk` 浣滀负 user app 瀹夎鎴愬姛锛涘惎鍔?`com.dolby.daxappui/.MainActivity`
    姝ｅ父鏄剧ず Dolby Atmos UI锛岀數婧愭寜閽彲寮€/鍏筹紝DAP 鎵撳紑锛坄DAP library version: 2.7.0.3`锛夈€?  - A14 `daxService` 浠嶅湪閲嶈瘯 DMS 1.0 骞?abort锛堥鏈燂級锛涗笉褰卞搷 A11 DaxUI 鐨?effect 鎺у埗銆?  - 缁撹锛?*A11 UI + A11 DMS 1.0 鍦?J9110 A14 涓婂彲鐢?*锛涘畬鏁?06 浠嶉渶鎶?A11 daxService
    鏀捐繘 system/priv-app锛圡agisk 鎴?system 淇敼锛夈€?- **CT72 妫€鏌ワ紙2026-11-21锛?*锛欳T72 TW/CN vendor Dolby 鏂囦欢閫愬瓧鑺傜浉鍚岋紱
  CT72 鏄?A14 system + **A12 vendor baseline**锛屾瘮 DE72锛圓13锛夋洿鎺ヨ繎 J9110 A11銆?  - 05锛欳T72 涔熷彧鏈?`lib64/soundfx/libdnnrwrapper.so`锛屾棤 32 浣?鈫?**05 浠嶇‖闃绘柇**銆?  - 01锛氭敼鐢?CT72 婧愬悗锛孌MS 2.0 娉ㄥ唽銆乣dap/gamedap/dvl/znr` 鍔犺浇锛?    A14 Dolby app **淇濇寔鎵撳紑**銆佸垱寤?`DolbyAudioEffect`銆佺數婧?鑷畾涔夋帶浠跺彲鐢ㄣ€?    DAP `setParam(gebs=...)` 鍙锛沚oot 鏃?32 浣?libswdap 浠?SIGABRT/reconnect銆?    **01 kit 宸叉洿鏂颁负 CT72 婧?*锛坄v0.2-ct72-20261121`锛夈€?  - 02/03锛欳T72 鏈?`lib360raupmix/lib360ravirtualizer/lib360raspeakervirtualizer/libupmix-lib`
    锛?2/64锛夛紝涓?DE72 涓嶅悓锛屽緟涓嬩竴杞祴璇曘€?- **02/03 CT72 瀹炴満缁撴灉锛?026-11-21锛?*锛?  - 03锛欳T72 `lib360raupmix` 鏃?`EffectCreate`/`EffectGetDescriptor`锛堝彧鏈?`SiaUpmixLib`/
    `virtualizer_create` 绛夊鐞嗗櫒绗﹀彿锛夛紝娉ㄥ唽涓?AudioEffect 鍚庡嚭鐜板湪
    `Libraries NOT loaded: Library (null) path: upmix`锛涗笉鏄爣鍑?effect銆?    DE72 `libtsrupmix` 鑳藉姞杞斤紝浣?A11 HAL 缂?`360ra_upmix_headphone` 鍙傛暟銆備袱鑰呴兘涓嶅伐浣溿€?  - 02锛歚dumpsys media.audio_policy` 鈫?`Spatializer no supportted on this device`锛?    `AS.SpatializerHelper: init(): No Spatializer found`銆侰T72 virtualizer 澶勭悊鍣ㄩ渶瑕?    A14 AIDL Spatializer HAL锛坱aro锛夛紝J9110 A11 HAL 娌℃湁銆傚凡鎭㈠銆?- **libswdap patch锛?026-11-21锛?*锛氭妸 CT72 32-bit `serviceDeathHandle` 鐨?  `__android_log_assert` 鏀规垚 `pop {r7,pc}`锛坴addr 0x11649c / file 0x11549c锛夈€?  鏄惧紡 `dms service died` abort 娑堝け锛涗絾 DMS 2.0 鏈嶅姟浠嶅洜
  `Pointer tag ... truncated`锛圓11 VNDK30 libstagefright_foundation锛夊穿婧冿紝
  audio HAL 浠嶄互 `HIDL DEAD_OBJECT` 閲嶅惎銆傚彧 patch libswdap 涓嶅锛?  闇€瑕?VNDK31/A12 `libstagefright_foundation` 鎴?06 A11 DMS1.0銆?  璇﹁ `LIBSWDAP_PATCH_NOTES.md`锛涜ˉ涓佹湭鍔犲叆 kit銆?- 褰撳墠璁惧鐘舵€侊紙02/03 娴嬭瘯鍚庯級锛歷endor 宸叉仮澶?A11 OEM锛坄audio_effects.xml` hash
  `f9a19de0...`锛孌MS 1.0锛屾棤 CT72/360/05 鏂囦欢锛夛紱A14 DolbySound/daxService 鍚敤锛?  A11 DaxUI user app 琚鐢ㄣ€?  A14 DolbySound/daxService 鍚敤锛汚11 DaxUI user app 琚?`pm disable-user`锛?  DMS 2.0 宸叉敞鍐岋紱audio HAL/DMS boot 鏃?SIGABRT 鍚庨噸鍚€?  鍥為€€鑴氭湰 `_device_revert_01c.sh`锛涙竻鐞?淇濈暀瑙?`TEST_RESULTS_20261121.md` 搂5.5/搂6銆?
---

## 5. 寤鸿娴嬭瘯椤哄簭锛堢敱鐢ㄦ埛/涓嬩竴涓?AI 鎵ц锛?
1. **05_windnoise**锛?*宸插湪 2026-11-21 瀹炴祴涓虹‖闃绘柇**锛?2 浣?HAL vs 64 浣?lib锛夛紝涓嶈鍐嶈瘯锛?   闄ら潪鎵惧埌 32 浣?OEM DNNR 鎴栨崲 64 浣?audio HAL銆?2. **06_a11_dolby**锛欰11 `DaxUI` user app 宸插疄娴嬪彲鐢紙鐢垫簮寮€鍏虫湁鏁堛€丏AP 2.7.0.3 鎵撳紑锛夈€?   瀹屾暣 06 闇€瑕佹妸 A11 `daxService` 鏀捐繘 `/system/priv-app`锛圡agisk 鎴?system 淇敼锛夛紝
   鍥犱负 persistent app 涓嶈兘 user-update銆傚厛璁╃敤鎴峰惉 A11 DaxUI 鐨?Dolby 寮€/鍏炽€?3. **03_upmix**锛?*2026-11-21 宸叉祴 CT72/DE72**銆侰T72 `lib360raupmix` 涓嶆槸鏍囧噯 effect
   锛堟棤 `EffectCreate`锛宍Libraries NOT loaded`锛夛紱DE72 `libtsrupmix` 鑳藉姞杞戒絾 HAL 缂?   `360ra_upmix_headphone`銆侸9110 涓婁笉宸ヤ綔锛屼笉寤鸿缁х画銆?4. **02_360ra**锛?*2026-11-21 宸叉祴 CT72**锛歚Spatializer no supportted on this device` /
   `No Spatializer found`銆傞渶瑕?A14 AIDL Spatializer HAL锛坱aro锛夛紝J9110 A11 HAL 娌℃湁銆?   涓嶅缓璁户缁€?5. **01_dolby锛圕T72 婧愶紝v0.2锛?*锛?*宸插湪 2026-11-21 瀹炴祴锛欴MS 2.0 鑳芥敞鍐屻€?   DAP/GAME/DVL 鑳藉姞杞姐€丄14 Dolby app 鑳戒繚鎸佹墦寮€骞舵帶鍒?DAP**锛?   浣?32 浣?OEM libswdap 鍦?A11 HAL boot 鏃朵粛 SIGABRT/reconnect銆?   宸茶瘯 patch libswdap锛坄LIBSWDAP_PATCH_NOTES.md`锛夛細鏄惧紡 abort 鍘绘帀锛屼絾 DMS 鏈嶅姟浠嶅洜
   VNDK30/tagged-pointer 宕╂簝锛涘共鍑€鏂规浠嶉渶 VNDK31 libstagefright_foundation 鎴?06 A11 DMS1.0銆?6. **04_dsee**锛氫笉璇曪紱鍙繚鐣欏垎鏋愩€?
姣忔閮藉厛鍗歌浇鍓嶄竴涓?audio_effects 妯″潡锛岄伩鍏?XML overlay 鍐茬獊銆?
---

## 6. 澶辫触鏃跺厛鐪嬩粈涔?
- `/data/adb/j9110_audio_*.log`锛氭ā鍧楄嚜宸辩殑鏃ュ織銆?- `adb logcat -d | grep -iE "avc:.*(hal_dms|audioserver|dolby|dnnr|tsr|upmix|magisk)"`锛?  SELinux denial銆?- `dumpsys media.audio_flinger | grep -A6 "Library"`锛歟ffect 鏄惁鍔犺浇銆?- `pm path com.dolby.daxservice`锛?6 鏄惁鎴愬姛鎶?A14 APK 闅愯棌銆丄11 APK 鐢熸晥銆?- `ps -A | grep -iE "dolby|dms"`锛欴MS 1.0/2.0 鏈嶅姟杩涚▼銆?- 01 澶辫触甯歌锛歚hal_dms_default` denial銆乂INTF 1.0/2.0 mismatch銆佸簱 label 涓嶅彲璇汇€?  鍙皾璇曞湪 `post-fs-data.sh` 閲?`chcon u:object_r:hal_dms_default_exec:s0` 2.0 浜岃繘鍒惰矾寰勶紝
  鎴栨敼鐢?06 鍥為€€銆?- 02/03 澶辫触甯歌锛?3.1.8 閫氶亾涓嶆敮鎸併€佺己 spatial output銆丠AL 鐩存帴涓㈠純銆?
---

## 7. 閲嶆柊鏋勫缓

```bash
cd E:/j9110/work/audio_kits_20261120
python build_kits.py
```

渚濊禆锛?- `E:\j9110\work\de72_audio_export`锛圖E72 OEM锛?- `E:\j9110\work\a11_dolby_fallback_export`锛圓11 OEM锛?- Python 3

鏋勫缓鍚庝細鍒锋柊 `dist/*.zip`銆乣SHA256SUMS`銆乣MANIFEST.csv`銆?
---

## 8. 瑙勫垯涓庤竟鐣岋紙閲嶈锛?
- **涓嶈**鎶婁换浣?kit zip 瑙ｅ帇/鍚堝苟杩?`port/A14_v2/*.img` 鎴?`j9110_Customized_*_V*.7z`锛?  瀹冧滑鍙槸鐙珛鐨?Magisk/KernelSU 娴嬭瘯妯″潡銆?- **涓嶈**浣跨敤 `E:\j9110\鏂板缓鏂囦欢澶筦 涓や釜绗笁鏂?Magisk 妯″潡鐨勪换浣曟枃浠讹紱
  鍙厑璁稿彧璇诲弬鑰冦€傜‖瑙勫垯瑙佽蹇?`audio-port-oem-only`銆?- 鍒嗘瀽/鍑嗗闃舵涓嶈鍐欒澶囷紱娴嬭瘯瀹夎鐢辩敤鎴锋槑纭悓鎰忓悗鍐嶅仛銆?- `04_dsee_ultimate` 涓嶈鍐嶅皾璇曞仛鎴愭ā鍧楋紙ABI 涓嶅吋瀹癸級銆?- A11 鏉滄瘮鍥為€€鐨勮缁嗘楠?楠岃瘉/鍥炴粴瑙?  `E:\j9110\work\a11_dolby_fallback_export\README_A11_Dolby_Fallback.md`銆?
---

## 9. 寰呯敤鎴风‘璁?
1. 鍏堟祴鍝竴涓紵锛堝缓璁?05 椋庡櫔锛?2. 鏄惁鍏佽鎶婃ā鍧楀畨瑁呭埌璁惧娴嬭瘯锛燂紙AI 鏈鏈畨瑁咃級
3. 鏄惁闇€瑕佹妸 05/06 涔嬪鐨勫疄楠屾ā鍧楃户缁墦纾紙01/03/02 鐨?SELinux/HAL 闂锛夛紵
4. 濡傛灉 01 澶辫触锛屾槸鍚︾洿鎺ラ噰鐢?06 浣滀负鏈€缁?Dolby 鏂规锛?
---

## 10. 01 libswdap patch 已打进 kit（2026-11-21，待 Claude Code/DeepSeek 实测）

- 新 zip：`dist/j9110_audio_01_dolby_v0.3-ct72-swdappatch-20261121.zip`（sha256 `2e43f6b37468cd9ee97f88cf8ebe5d2ff05f2b5169d09cce1fc25eb707c14edc`）。
- 与 v0.2 唯一区别：32 位 `vendor/lib/soundfx/libswdap.so` 换成 `patches/libswdap_patched.so`（sha256 `95f238d0...8411e`，file 0x11549c = `80 bd 00 bf`）。`module.prop` version 已改；v0.2 zip 保留。
- `build_kits.py` 未改（重新构建会丢掉补丁）。
- 已知：仅此补丁仍不够，DMS 2.0 会因 VNDK30 `libstagefright_foundation` 的 tagged-pointer abort 崩溃（见 `LIBSWDAP_PATCH_NOTES.md`）。测试重点：boot 后 `logcat -b crash`、`dms service died` 是否消失、DMS/audio.service 重启次数、A14 Dolby 开关能否生效。设备没有 Magisk，按 §4.5 手动 vendor 覆盖，测完用 `_device_revert_01c.sh` 回退。

## 11. 03 Upmix v0.2 重新尝试（2026-11-21，待 DeepSeek 实测）

- zip：`dist/j9110_audio_03_upmix_v0.2-postproc-20261121.zip`（sha256 `见 dist/SHA256SUMS`）。
- 思路：DE72 `libtsrupmix`（有 32 位、标准 effect、支持 `AUDIO_CHANNEL_OUT_STEREO` 输出）不再依赖 HAL 参数 `360ra_upmix_headphone`，改为在 `audio_effects.xml` `<postprocess><stream music>` 里直接 `apply upmix`。
- 离线分析发现真正前置条件：`vendor.360ra.effect` 属性（无则 `Cannot find property to create upm lib`），以及 `/data/vendor/360ra/` 下系数文件（`upmix.{music,cinema}.{hpp,hps}.bin`、`upl.{music,cinema}.bin`、`{wired,bluetooth}.{hki,ba}.config`、`tunedapp_list`），缺失会报 `missing root path`。这些文件应由 `ThreeSixtyRASystem` 部署（APK `res/Gz.bin` 等 526192/1696/176 B 混淆资源疑似来源，映射未确认）。
- 测试要点：先 `ls -laZ /data/vendor/360ra`；无文件则先打开 A14 360RA 设置/让 ThreeSixtyRASystem 部署；看 `logcat | grep -iE 'TsrUpm|upm lib|root path|avc'`；`dumpsys media.audio_flinger` 看 upmix 是否挂到 music 输出；有线耳机听感。service.sh 已自动输出这些诊断到 `/data/adb/j9110_audio_03_upmix.log`（无 Magisk 时手动执行同样命令）。

### 11.1 与已知可用模块对比（只读参考：新建文件夹\360RealityAudioUpmix-SonyXperia5V，未复制任何文件）

- 4 个 lib（libtsrupmix/libupmix-lib 32/64）sha256 **与我们 03 完全一致** → 库本身没问题。
- 它额外装了 pdx237 的 `ThreeSixtyRASystem`/`ThreeSixtyRASettings` priv-app + `com.sony.threesixtyra.audiofx.jar` + 权限 xml；`/data/vendor/360ra` 系数文件由 **这些 app 写入**（模块本身不带 bin）。
- 默认 **不** apply 到任何 stream（由 app 控制）；可选 stream 模式下才在 `<stream music>` apply，同时 `ro.360ra.music_stream=true`。我们 v0.2 对应其 music stream 模式。
- 属性：`vendor.360ra.effect=1`、`ro.audio.ignore_effects=false`、`ro.360ra.music_stream`（v0.2 已加入 service.sh）。
- SELinux：它把 `hal_audio_default/audioserver/priv_app/untrusted_app` 设 permissive，并允许 app 写、HAL 读 `vendor_data_file/threesixtyra_vendor_data_file`。**J9110 上很可能也需要**；无 Magisk 时测试可临时 `setenforce 0` 验证是否是 SELinux 问题，再决定正式策略。
- 测试重点：设备现有 A14 360RA app 能否把系数写进 `/data/vendor/360ra`（看 avc denial）；HAL 能否读到。

### 11.2 03 v0.2 实机结果（2026-11-21 12:37）

- 已按合并 XML 方式安装（保留 Dolby）：`/vendor/lib/soundfx/libtsrupmix.so` 已加载，
  effect `eced456e-a166-fcf1-5c7b-44a2701daa1c` 已注册；`TsrUpm: Upm lib created`。
- 但 effect `Enabled n`，`UpmixEffect mode cached: 0`，
  `Upmix Supported Pkg status cached: upmix non-supported pkg`，
  `SoundEnhancement: UPMIX = false`。
- `setenforce 0` 对照结果完全相同；`avc denied` 里没有 360ra/audio 相关项
  → **SELinux 不是原因**。
- 真正原因：A11 HAL 对这些 key 返回空：
  `is_360sdk_supported`、`360ra_upmix_headphone`、
  `IS_X360_PERSONALIZATION_SUPPORTED`、`dsee_ultimate_supported`。
  SoundEnhancement 的 `isSupported360Audio()` 要求 `is_360sdk_supported=true`，
  `getHeadphoneUpmixState()` 要求 `360ra_upmix_headphone=<int>`。
- 下一步：在 framework 的 `AudioManager.getParameters` hook 里补
  `is_360sdk_supported=true`、`360ra_upmix_headphone=1`（同 `dolby_enable` 方案），
  再重建系统镜像。

## 12. 02 360RA — XQ-AT52 A10 检查（2026-11-21）

- 固件：`XQ-AT52_StoreFront_58.0.A.3.39-R4A`，解包在 `work/x1ii_a10/`。
- Xperia 1 II 的 360RA 是 **HAL 内部集成**，不是 AudioEffect：
  - `lib/hw/audio.primary.kona.so`（SM8250）含
    `libsony3daudioeffect.so`、`sony_3daudio_effect_apply`、
    `sony_3daudio_effect_update_3d_pos_head_track`、VPT/HRTF 路径。
  - `lib/libsony3daudioeffect.so`（28,908 B，`Sony3dAudioEffect`，
    无 `EffectCreate`）。
  - VPT 库 `libiVptApi/libiVptHkiDec/libiVptLibC/libvpt3d`（32/64）
    + ADSP `lib/rfsa/adsp/libvpt3d_skel.so`。
  - `/vendor/etc/3da/` HRTF/系数；`audio_effects.xml` 无 spatial/360 条目。
- J9110 A11 `vendor_v3.img` 没有上述任何文件，`audio.primary.msmnile.so`
  也没有 VPT/3D/360 字符串。
- 结论：02 仍然硬阻断。A10 方案依赖 SM8250 HAL + ADSP vpt3d，不能移植到
  SM8150；A14 CT72 的 Spatializer 路线又缺 AIDL Spatializer HAL。
  详见 `work/x1ii_a10/360RA_A10_CHECK.md`。

---

## 12. 00 ʵ���� 64 λ Audio HAL��2026-11-21��

- �� zip��`dist/j9110_audio_00_hal64_exp_v0.1-ct72-20261121.zip`��
- ԭ����J9110 A11 vendor �� `/vendor/lib64/hw/*` �� `/vendor/lib64/soundfx/*` ���Դ����� 64 λ��Ƶ HAL/effect �⣨102 �������հ���� `MISSING: none`������ `/vendor/bin/hw/android.hardware.audio.service` �� 32 λ��
- �������� CT72 ԭ�� 64 λ `android.hardware.audio.service_64`���������豸��ȫ�����㣩�滻 `system/vendor/bin/hw/android.hardware.audio.service`������ A11 ԭ rc �� `hal_audio_default_exec` �����ģ�**���޸�** `audio_effects.xml`��
- Ǳ�ڼ�ֵ���� 64 λ HAL ����ע�Ტ�ȶ���֮ǰ�� 32 λ HAL Ӳ��ϵ� **05_windnoise���� 64 λ libdnnrwrapper.so��** ���߱�����������
- ���գ�CT72 ������Ϊ A12 �������� A11 VNDK30 �¿��ܴ��� HIDL/SELinux ����̱������գ�����ǰ��ر���ԭ 32 λ `/vendor/bin/hw/android.hardware.audio.service`��9608 B����

### 12.1 ���������ʵ���� 64 λ Audio HAL vendor ����2026-11-21��

- ����·����`E:\j9110\vendor_hal64_exp_20261121.img`��1,073,741,824 B��
- SHA-256��`d20a746b4c457301bcc72b5db2056c27dadf22ac36a323101845aa17c6442f71`
- ���ߣ����� `E:\j9110\port\A14_v2\vendor_v4.img` �����޸ģ�ԭ `vendor_v4.img` δ������
- �޸����ݣ����� `/bin/hw/android.hardware.audio.service` �滻Ϊ CT72 ԭ�� 64 λ `android.hardware.audio.service_64`��19,624 B��ELF64��`0755`��`0:2000`��`u:object_r:hal_audio_default_exec:s0`����
- У�飺`e2fsck -fn` 5 �� Pass ȫ��ͨ������ȷ����ȡУ�� `ELF_CLASS=02`��
