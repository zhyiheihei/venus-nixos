{
  pkgs,
  lib,
}:
let
  version = "7.3.8";
  rev = "cc5057d70998477711826e0389adf213f3b24044";

  buildPkgs = pkgs.buildPackages;

  src = buildPkgs.fetchFromGitHub {
    owner = "omnipha";
    repo = "linux-qualcomm-sm8350";
    inherit rev;
    hash = "sha256-/zRi3uhpet99/V3rKdJ8GLjoy7BXTmhqXHQat2fffzI=";
  };

  # SM8350 iris 编码器在上游 7.3.8 还缺两条前置：secure non-pixel 上下文
  # （VMID 0xb / SID 0x2104）和 gen1 encoder 的窗口/控制修补。缺它时
  # STREAMON 会把 persist 缓冲放错上下文，TrustZone/CP watchdog 直接把
  # 整机打进硬复位。前置是 kernel/venus/patches 里的 0003–0005。
  patchFiles = map
    (name: buildPkgs.writeText "venus-${name}.patch"
      (builtins.readFile (../kernel/venus/patches + "/${name}")))
    [
      "0003-arm-smmu-vmid-sharing.patch"
      "0004-iris-sm8350-venc.patch"
      "0005-sm8350-dtsi-iris-nonpixel.patch"
      "0006-sm8350-cpu-capacity.patch"
      "0007-sm8350-cpu-power.patch"
      "0008-sm8350-epss-l3.patch"
      "0009-sm8350-cpu-opp-bandwidth.patch"
      "0010-sm8350-bwmon.patch"
      "0011-sm8350-gpu-bandwidth.patch"
    ];

  patchedSrc = buildPkgs.runCommand "linux-venus-${version}-patched" {
    nativeBuildInputs = [ buildPkgs.patch ];
  } ''
    mkdir -p source
    cp -a ${src}/. source/
    chmod -R u+w source
    cd source
    ${lib.concatMapStringsSep "\n" (p: "patch -p1 -N --fuzz=0 < ${p}") patchFiles}
    cd ..
    mv source $out
  '';
in
{
  inherit version src patchedSrc rev;
}
