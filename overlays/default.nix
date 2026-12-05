{ inputs }:
final: prev:
let
  system = prev.stdenv.hostPlatform.system;
  importPackages =
    input:
    import input {
      inherit system;
      inherit (prev) config;
    };
  unstablePkgs = importPackages inputs.nixpkgs-unstable;
  cachedPkgs = importPackages inputs.nixpkgs-cached;
in
{
  # 使用完整上游包集，避免 override 改变构建路径而失去二进制缓存。
  inherit (unstablePkgs) witr tailcat;
  # AI agent 工作流工具：主分支旧版 agent-browser 不带 chromium，unstable 带包装。
  inherit (unstablePkgs) worktrunk agent-browser rea;
  inherit (cachedPkgs) clash-verge-rev;
  claude-code = inputs.llm-agents.packages.${system}.claude-code;

  # 官方固定版本二进制只做重打包，不再本地编译 Go / C++ / Rust。
  quien = final.callPackage ../pkgs/quien { };
  # DNS 全球传播检查 TUI：上游 flake 未进 nixpkgs-unstable，用上游源码 + 本仓库 nixpkgs 编译。
  dnsglobe = final.callPackage ../pkgs/dnsglobe { dnsglobeSrc = inputs.dnsglobe; };
  mark-shot = unstablePkgs.callPackage ../pkgs/mark-shot { };
  splayer-next = final.callPackage ../pkgs/splayer-next { };
  # QQNT — 版本锁定
  qq = final.callPackage ../pkgs/qq { inherit (prev) qq; };
}
