{
  description = "File manager";

  # The binary cache that the CI fills (.github/workflows/nix-cache.yml): `nix run` downloads the program.
  nixConfig = {
    extra-substituters = ["https://cache.froment.software"];
    extra-trusted-public-keys = ["homelab-cache-1:ZaUHSv8slKsAKc9kd0AGI8p1HUjUumfho7ShgUVlnUg="];
  };

  inputs = {
    # The toolkit, at the submodule's commit: a flake fetched from GitHub is a tarball without submodules
    # (gui_toolkit docs/toolbox.md, "The flake's toolkit"). Also supplies prebuilt formula and trame-native from the cache.
    gui_toolkit = {
      url = "github:sachahjkl/trame/ed2993fb18e51f8ba95563931f9939da30524568";
      inputs.nixpkgs.follows = "nixpkgs";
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
    inherit (gui_toolkit.packages.${system}) formula;
    trameNative = gui_toolkit.packages.${system}.native;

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
      curl # (trame:http opens libcurl at run time)
      librsvg # the SVG icons of the icon theme (trame:desktop's file_icon)
      cairo
      glib
    ];

    # APP_VERSION of src/main.fm
    version = let
      line = lib.findFirst (lib.hasPrefix "APP_VERSION ::") "" (lib.splitString "\n" (builtins.readFile ./src/main.fm));
    in
      builtins.head (builtins.match ''APP_VERSION +:: "([^"]+)".*'' line);

    # classeur, built from this tree as the release is: classeurtool build release.
    classeur = pkgs.stdenv.mkDerivation {
      pname = "classeur";
      inherit version;
      src = lib.fileset.toSource {
        root = ./.;
        fileset = lib.fileset.difference ./. (lib.fileset.unions [(lib.fileset.maybeMissing ./build) (lib.fileset.maybeMissing ./ext/gui_toolkit)]);
      };
      # (the toolkit from its input; trame build_native reuses TRAME_NATIVE_PREBUILT without invoking Cargo)
      postUnpack = ''
        mkdir -p $sourceRoot/ext
        cp -r ${gui_toolkit} $sourceRoot/ext/gui_toolkit
        chmod -R u+w $sourceRoot/ext/gui_toolkit
      '';

      TRAME_NATIVE_PREBUILT = trameNative;
      nativeBuildInputs = [formula pkgs.clang pkgs.lld pkgs.autoPatchelfHook pkgs.copyDesktopItems];
      buildInputs = [pkgs.fontconfig pkgs.freetype pkgs.stdenv.cc.cc.lib];
      # what it opens with dlopen goes in its RUNPATH; the Vulkan driver is the system's (/run/opengl-driver)
      runtimeDependencies = runtime;
      NIX_ENFORCE_PURITY = 0;

      buildPhase = ''
        runHook preBuild
        mkdir -p build
        formula build --emit-obj \
          --collection trame=ext/gui_toolkit/src \
          --collection vendor=ext/gui_toolkit/vendor \
          tools/classeurtool -o build/classeurtool.o
        cc -no-pie build/classeurtool.o -lm -ldl -lpthread -o build/classeurtool
        rm -f build/classeurtool.o
        ./build/classeurtool build release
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
      inherit classeur formula;
      trame-native = trameNative;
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
      # (sway: classeurtool shots; libwebp: site build)
      packages = [formula] ++ (with pkgs; [clang lld libwebp sway]) ++ preCommitCheck.enabledPackages;
      buildInputs = [pkgs.fontconfig];
      shellHook =
        preCommitCheck.shellHook
        + ''
          export TRAME_NATIVE_PREBUILT=${trameNative}
          export LD_LIBRARY_PATH=${lib.makeLibraryPath runtime}
          export XDG_DATA_DIRS="${pkgs.mesa}/share''${XDG_DATA_DIRS:+:$XDG_DATA_DIRS}"
          export TRAME_TEST_LAVAPIPE=${pkgs.mesa}/share/vulkan/icd.d/lvp_icd.x86_64.json
        '';
    };
  };
}
