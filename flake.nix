{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };
  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
    }:
    let
      system = "aarch64-darwin";

      # pkgs = nixpkgs.legacyPackages.${system};
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };

      stdenvRaw = pkgs.stdenvNoCC.override { extraBuildInputs = [ ]; };
      mkShellRaw = pkgs.mkShellNoCC.override { stdenv = stdenvRaw; };

      xcode = pkgs.darwin.xcode_16_4;

      alerterGit = fetchGit {
        url = "https://github.com/vjeantet/alerter.git";
        ref = "1.0.1";
        rev = "0a654d1e38b7aeb94242757a84354b111dd1f6cf";
      };
    in
    {
      inherit alerterGit;

      packages.${system} = {
        alerter =
          let
            version =
              let
                # infoPath = ${alerterGit}/Info.plist;
                key = "CFBundleShortVersionString";
                xpath = "/plist/dict/key[text()='${key}']/following-sibling::string[1]";
              in
              builtins.readFile (
                pkgs.runCommand "get-version"
                  {
                    nativeBuildInputs = [ pkgs.xmlstarlet ];
                  }
                  ''
                    xmlstarlet sel -t -v "${xpath}" ${alerterGit}/alerter/Info.plist | tr -d '\n' >$out
                  ''
              );

          in
          stdenvRaw.mkDerivation {
            pname = "alerter";
            version = version;
            src = alerterGit;

            nativeBuildInputs = [
              xcode
              pkgs.xcbuild
            ];

            buildPhase = ''
              runHook preBuild

              DEVELOPER_DIR="${xcode}/Contents/Developer" \
                xcrun --sdk macosx \
                xcodebuild -project alerter.xcodeproj \
                -scheme alerter \
                -configuration Release \
                -derivedDataPath ./DerivedData \
                build \
                CODE_SIGNING_ALLOWED=NO \
                SYMROOT=./build

              runHook postBuild
            '';

            installPhase = ''
              runHook preInstall

              mkdir -p $out/bin
              cp build/Release/alerter $out/bin/alerter

              runHook postInstall
            '';
          };
      };
    };
  /*
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
      in
      with pkgs;
      {
        devShells.default = mkShell {
          packages = [ ];
        };
      }
    );
  */
}
