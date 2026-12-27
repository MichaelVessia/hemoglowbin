{
  description = "Turn an Elgato Key Light Neo on while any camera is in use";

  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";

  outputs = {
    self,
    nixpkgs,
  }: let
    inherit (nixpkgs) lib;
    each = f: lib.genAttrs ["aarch64-darwin" "x86_64-linux"] (system: f nixpkgs.legacyPackages.${system});

    bloodArchive = {
      aarch64-darwin = {
        name = "macos-arm64";
        hash = "sha256-1IDxPIBaEagpKX/V3MnLDO9x+8u6yuh3Jd0+2qvb5WY=";
      };
      x86_64-linux = {
        name = "linux-x86_64";
        hash = "sha256-DF6Qh37aKhdFANvgLzezWwxedxp+YJGbPrQstRf9foQ=";
      };
    };

    # Blood must stay offline and use our clang. On Linux, generic code runs on CPUs older than
    # x86-64-v3.
    bloodEnv = pkgs: ''
      export BLOOD_OFFLINE=1 BLOOD_CC=$(command -v clang)
      ${lib.optionalString pkgs.stdenv.hostPlatform.isLinux "export BLOOD_CPU=generic"}
    '';
  in {
    packages = each (pkgs: let
      inherit (pkgs.stdenv.hostPlatform) system isLinux;
    in rec {
      blood = pkgs.stdenv.mkDerivation {
        pname = "blood";
        version = "0.0.25";
        src = pkgs.fetchurl {
          url = "https://github.com/anomalyco/blood/releases/download/v0.0.25/blood-0.0.25-${bloodArchive.${system}.name}.tar.gz";
          inherit (bloodArchive.${system}) hash;
        };
        sourceRoot = ".";
        nativeBuildInputs = lib.optional isLinux pkgs.autoPatchelfHook;
        buildInputs = lib.optional isLinux pkgs.stdenv.cc.cc.lib;
        dontStrip = true;
        installPhase = ''
          mkdir -p $out/lib/blood $out/bin
          cp -Rp blood std-store $out/lib/blood/
          ln -s $out/lib/blood/blood $out/bin/blood
        '';
      };

      default = pkgs.clangStdenv.mkDerivation {
        pname = "hemoglowbin";
        version = "0.1.0";
        src = lib.fileset.toSource {
          root = ./.;
          fileset = lib.fileset.fileFilter (f: f.hasExt "blood") ./.;
        };
        nativeBuildInputs = [blood];
        buildInputs = [pkgs.hidapi];
        buildPhase = ''
          runHook preBuild
          export HOME=$TMPDIR
          ${bloodEnv pkgs}
          blood build hemoglowbin.main -o hemoglowbin
          runHook postBuild
        '';
        doCheck = true;
        checkPhase = ''
          runHook preCheck
          blood test
          runHook postCheck
        '';
        installPhase = "install -Dm755 hemoglowbin $out/bin/hemoglowbin";
        meta = {
          description = "Turn an Elgato Key Light Neo on while any camera is in use";
          license = lib.licenses.mit;
          mainProgram = "hemoglowbin";
          platforms = ["aarch64-darwin" "x86_64-linux"];
        };
      };
    });

    checks = each (pkgs: {inherit (self.packages.${pkgs.stdenv.hostPlatform.system}) default;});

    devShells = each (pkgs: {
      default = pkgs.mkShell.override {stdenv = pkgs.clangStdenv;} {
        packages = [self.packages.${pkgs.stdenv.hostPlatform.system}.blood];
        buildInputs = [pkgs.hidapi];
        shellHook = bloodEnv pkgs;
      };
    });

    homeModules.default = import ./nix/home.nix self;
    nixosModules.default = import ./nix/nixos.nix;
  };
}
