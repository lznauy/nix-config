{
  lib,
  rustPlatform,
  dnsglobeSrc,
}:
rustPlatform.buildRustPackage {
  pname = "dnsglobe";
  version = (builtins.fromTOML (builtins.readFile "${dnsglobeSrc}/Cargo.toml")).package.version;

  src = dnsglobeSrc;

  cargoLock.lockFile = "${dnsglobeSrc}/Cargo.lock";

  meta = {
    description = "Global DNS propagation checker TUI on a world map";
    homepage = "https://github.com/514-labs/dnsglobe";
    license = lib.licenses.mit;
    mainProgram = "dnsglobe";
  };
}
