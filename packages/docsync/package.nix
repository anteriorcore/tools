{
  diffutils,
  gnused,
  jq,
  lib,
  nodejs,
  npm-overrides,
  package-lock2nix,
  python3,
  runCommand,
  writableTmpDirAsHomeHook,
}:

package-lock2nix.mkNpmModule {
  src = ./.;
  doInstallCheck = true;
  npmOverrides = lib.composeExtensions npm-overrides (
    final: prev: {
      # Native add-on is built in-place, so must be a real file.
      "node_modules/tree-sitter-nix" = prev."node_modules/tree-sitter-nix".overrideAttrs {
        copyCommand = "cp -r";
      };
    }
  );
  nativeBuildInputs = [
    diffutils
    jq
    # Required for building tree-sitter-nix
    python3
    writableTmpDirAsHomeHook
  ];
  postBuild = ''
    export npm_config_nodedir=${nodejs}

    chmod -R u+w node_modules/tree-sitter-nix
    npm explore tree-sitter-nix -- npm run install
  '';
  meta.license = lib.licenses.agpl3Only;
  installCheckPhase =
    let
      fixtures = {
        CmdCheck = "docsync-check checks if two directories' doc tags are in sync.";
        CmdGet = "docsync-get extracts all docsync nodes under a path.";
      };
      fixture = builtins.toFile "fixture" (builtins.toJSON fixtures);
    in
    ''
      $out/bin/docsync-get ${./src} > full-out
      diff -u <(jq --sort-keys . ${fixture}) <(jq --sort-keys . full-out)

      $out/bin/docsync-get ${./src} CmdGet > single-out
      diff -u ${builtins.toFile "test" (fixtures.CmdGet + "\n")} single-out

      ! $out/bin/docsync-get ${./src} KeyWhichDoesntExistForTestingSake
      ! $out/bin/docsync-get ${./src} CmdGet extra-arg
    '';
}
