# Builds a darktable-nightly NixOS module. Hosts import it with an ORT package
# matching their GPU:
#
#   imports = [ (import ../darktable.nix { inherit inputs; ort = ...; }) ];
#
# The AI feature links against ONNX Runtime; the nightly package's bundled ORT
# is CPU-only, so each host passes the one it wants. The pc passes a ROCm
# build narrowed to gfx1101 (RX 7800 XT); framework passes stock CPU ORT.
{ inputs, ort }: { pkgs, ... }:

let
  darktableNightly = (
    inputs.darktable-nightly.packages.${pkgs.system}.default
  ).overrideAttrs (
    old: {
      buildInputs = (old.buildInputs or [ ]) ++ [ ort ];
      cmakeFlags = (old.cmakeFlags or [ ]) ++ [
        "-DUSE_AI=ON"
        "-DONNXRUNTIME_OFFLINE=ON"
      ];
      postPatch =
        (old.postPatch or "")
        + ''
          # Stage nixpkgs' ORT into the source tree so darktable's
          # FindONNXRuntime.cmake picks it up: it checks
          # src/external/onnxruntime/{include,lib} first, and a system-wide
          # search would flag it as a "system package", which skips
          # bundling libonnxruntime.so into $out/lib/darktable/ (darktable
          # lazy-loads it by bare filename from there at runtime).
          mkdir -p src/external/onnxruntime/include src/external/onnxruntime/lib
          ln -sf ${ort}/include/*.h src/external/onnxruntime/include/
          ln -sf ${ort}/lib/libonnxruntime.so* src/external/onnxruntime/lib/
        '';
    }
  );

  # $HOME in --configdir expands at runtime, so the launcher works the same
  # from system packages as it did from home.packages.
  darktableNightlyLauncher = pkgs.symlinkJoin {
    name = "darktable-nightly-launcher";
    paths = [
      (pkgs.writeShellScriptBin "darktable-nightly" ''
        exec ${darktableNightly}/bin/darktable --configdir "$HOME/.config/darktable-nightly" "$@"
      '')
      (pkgs.makeDesktopItem {
        name = "darktable-nightly";
        desktopName = "Darktable Nightly";
        exec = "darktable-nightly %U";
        icon = "darktable";
        categories = [ "Graphics" "Photography" ];
      })
    ];
  };
in
{
  environment.systemPackages = with pkgs; [
    darktable
    darktableNightlyLauncher
  ];
}