{
  description = "File manager";

  # The binary cache that the CI fills (.github/workflows/nix-cache.yml): `nix run` downloads the program.
  nixConfig = {
    extra-substituters = ["https://cache.froment.software"];
    extra-trusted-public-keys = ["homelab-cache-1:ZaUHSv8slKsAKc9kd0AGI8p1HUjUumfho7ShgUVlnUg="];
  };

  inputs = {
    # The toolkit, at the submodule's commit: a flake fetched from GitHub is a tarball without submodules
    # (gui_toolkit docs/toolbox.md, "The flake's toolkit"). Also supplies prebuilt odin and gt-native from the cache.
    gui_toolkit = {
      url = "github:sachahjkl/gui_toolkit/a35b7fe0a0df9eba2489127500ade45b36335122";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.git-hooks.follows = "git-hooks";
    };
    nixpkgs.url = "https://flakehub.com/f/NixOS/nixpkgs/0.2605";
    git-hooks = {
      url = "https://flakehub.com/f/cachix/git-hooks.nix/0.1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = {
    nixpkgs,
    git-hooks,
    gui_toolkit,
    ...
  }: let
    system = "x86_64-linux";
    pkgs = nixpkgs.legacyPackages.${system};
    inherit (pkgs) lib;
    inherit (gui_toolkit.packages.${system}) odin;
    gtNative = gui_toolkit.packages.${system}.native;

    runtime = with pkgs; [
      vulkan-loader
      mesa
      libxkbcommon
      wayland
      libx11
      libxcb
      libxcb-cursor
      fontconfig
      freetype
      dbus
      librsvg # the SVG icons of the icon theme (gui_toolkit's desktop.file_icon)
      cairo
      glib
    ];

    # APP_VERSION of src/main.odin
    version = let
      line = lib.findFirst (lib.hasPrefix "APP_VERSION ::") "" (lib.splitString "\n" (builtins.readFile ./src/main.odin));
    in
      builtins.head (builtins.match ''APP_VERSION :: "([^"]+)".*'' line);

    # classeur, built from this tree as the release is: classeurtool build release.
    classeur = pkgs.stdenv.mkDerivation {
      pname = "classeur";
      inherit version;
      src = lib.fileset.toSource {
        root = ./.;
        fileset = lib.fileset.unions [
          ./src
          ./tools/classeurtool
          ./assets
          ./i18n
          ./docs/configuration.md
          ./odin.version
          ./LICENSE
          ./README.md
          ./CHANGELOG.md
        ];
      };
      # (the toolkit from its input; tk build_native reuses GT_NATIVE_PREBUILT without invoking Cargo)
      postUnpack = ''
        mkdir -p $sourceRoot/ext
        cp -r ${gui_toolkit} $sourceRoot/ext/gui_toolkit
        chmod -R u+w $sourceRoot/ext/gui_toolkit
      '';

      GT_NATIVE_PREBUILT = gtNative;
      nativeBuildInputs = [odin pkgs.clang pkgs.lld pkgs.autoPatchelfHook pkgs.copyDesktopItems];
      buildInputs = [pkgs.fontconfig pkgs.freetype pkgs.stdenv.cc.cc.lib];
      # what it opens with dlopen goes in its RUNPATH; the Vulkan driver is the system's (/run/opengl-driver)
      runtimeDependencies = runtime;
      # Odin links a foreign library as -l:<absolute path> with -L/, which the purity check of the linker wrapper drops
      NIX_ENFORCE_PURITY = 0;

      buildPhase = ''
        runHook preBuild
        mkdir -p build
        odin run tools/classeurtool -collection:gt=ext/gui_toolkit/src -out:build/classeurtool -- build release
        runHook postBuild
      '';

      desktopItems = [
        (pkgs.makeDesktopItem {
          name = "classeur";
          desktopName = "Classeur";
          genericName = "File Manager";
          comment = "File manager";
          # (folders as paths, and the places that are not paths as URIs: trash:///, smb://..., which classeur reads)
          exec = "classeur %U";
          icon = "classeur";
          mimeTypes = ["inode/directory"];
          categories = ["System" "FileTools" "FileManager"];
          keywords = ["files" "folders" "explorer" "browser"];
          startupWMClass = "classeur";
        })
      ];

      installPhase = ''
        runHook preInstall
        install -Dm755 build/classeur $out/bin/classeur
        for size in 16 32 64 128 256; do
          install -Dm644 assets/logo_$size.png "$out/share/icons/hicolor/''${size}x''${size}/apps/classeur.png"
        done
        install -Dm644 -t $out/share/doc/classeur LICENSE README.md CHANGELOG.md
        install -Dm644 ext/gui_toolkit/src/lucide/LICENSE.txt $out/share/doc/classeur/LUCIDE-LICENSE.txt
        runHook postInstall
      '';

      meta = {
        description = "File manager";
        homepage = "https://classeur.froment.software/";
        license = lib.licenses.mit;
        platforms = [system];
        mainProgram = "classeur";
      };
    };

    preCommitCheck = git-hooks.lib.${system}.run {
      package = pkgs.prek;
      src = ./.;
      hooks = {
        alejandra.enable = true;
        deadnix.enable = true;
        statix.enable = true;
      };
    };
  in {
    packages.${system} = {
      inherit classeur odin;
      gt-native = gtNative;
      default = classeur;
    };
    apps.${system}.default = {
      type = "app";
      program = "${classeur}/bin/classeur";
    };
    checks.${system} = {
      pre-commit = preCommitCheck;
      inherit classeur;
    };
    formatter.${system} = pkgs.alejandra;

    devShells.${system}.default = pkgs.mkShell {
      # (sway: classeurtool shots)
      packages = [odin pkgs.sway] ++ preCommitCheck.enabledPackages;
      buildInputs = [pkgs.fontconfig];
      shellHook =
        preCommitCheck.shellHook
        + ''
          export LD_LIBRARY_PATH=${lib.makeLibraryPath runtime}
          export XDG_DATA_DIRS="${pkgs.mesa}/share''${XDG_DATA_DIRS:+:$XDG_DATA_DIRS}"
          export GT_NATIVE_PREBUILT=${gtNative}
        '';
    };
  };
}
