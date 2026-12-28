# venus-nixos

小米 11（venus，SM8350）的 Linux / NixOS 支持：内核取自主线基底的
`omnipha/linux-qualcomm-sm8350`，本仓库只做 NixOS 适配。

## 给外部仓库用

```nix
inputs.venus-nixos.url = "github:<owner>/venus-nixos";

nixosConfigurations.<host>.modules = [ inputs.venus-nixos.nixosModules.venus ];
```

模块自带板级默认值：内核 recipe、固件、WiFi（systemd-networkd + wpa_supplicant）、
USB ACM 串口控制台、RTC 同步、显示链路模块。fleet 侧不需要再写板级配置。

`nixosModules.reDroid`（`nixos/venus-redroid.nix` + `venus-redroid-spoof.nix`，不含内核/DTS/面板）
单独提供 reDroid 容器层（host GPU、硬编解码、机型伪装、per-app 伪装），
供非 venus 的 Adreno 板复用（已验证：dragon-q8b / SC8280XP）。

内核单独取用：

```nix
lantian.kernel = lib.mkForce (
  pkgsCross.aarch64-multiplatform.callPackage (inputs.venus-nixos + "/nixos/kernel.nix") { }
);
```

交叉使用时编译器进程在 x86_64 上原生执行，产物 hostPlatform 仍是 aarch64-linux。

## 部署与启机

M7 起 `boot.img` 在构建期由 `nixos/boot-image.nix` 生成并放进闭包
（`$closure/venus-boot.img`），激活时 `venus-boot-sync` 自动写 `boot_a/boot_b` 并读回校验。
日常部署在 `nixos-config` 里走 colmena：

```sh
nix run .#colmena -- apply --no-substitute --on venus
```

手工工具见 `AGENTS.md` 第 1 节；闭包自带镜像时 `tools/boot-img.sh <closure> <out.img>`
直接使用它。内核输入的内容寻址见 `nixos/linux-source.nix`，板级补丁在
`kernel/venus/patches/`。

## 红线

绝不 flash：`xbl*`、`xbl_config*`、`abl`、`tz`、`hyp`、`keymaster`、`devcfg`、
`cmnlib*`、`qupfw`、`imagefv`、`persist`、`modemst1/2`、GPT 分区表。
可写：`boot_a/b`（双槽写同一镜像，激活时 `venus-boot-sync` 自动写并读回校验）、
`dtbo_a/b`（24MB 全零）、`userdata`。`vendor_boot`/`vbmeta` 属 Android 槽位 a，本项目不写。
