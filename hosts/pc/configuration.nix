{ config, pkgs, inputs, lib, ... }:

let
  # Build ORT (and the ROCm stack it links against) from the frozen nixpkgs
  # pinned in flake.nix instead of the moving `pkgs`: otherwise every
  # `nix flake update` changes ORT's dependencies and forces the ~20 min
  # darktable-nightly rebuild. The pin is the rev that was working at the
  # time; bump it deliberately when you want a newer ORT/ROCm.
  frozenPkgs = import inputs.nixpkgs-frozen {
    inherit (pkgs) system;
    config.allowUnfree = true;
  };
in
{

  imports = [
    ./hardware-configuration.nix
    # Darktable nightly with AI, GPU-accelerated via ROCm. The auto-bundled
    # ORT is CPU-only, so pass one built against ROCm, narrowed to the
    # RX 7800 XT (gfx1101) to avoid multi-arch ROCm builds.
    (import ../darktable.nix {
      inherit inputs;
      ort = frozenPkgs.onnxruntime.override {
        rocmSupport = true;
        rocmPackages = frozenPkgs.rocmPackages.gfx1101;
      };
    })
  ];


  networking.hostName = "pc";

  # --- Winter break: keep the desktop online, headless -------------------
  # Boot straight to a TTY instead of greetd/niri. greetd.nix hard-sets
  # defaultUnit = "graphical.target", so this needs mkForce to win.
  # For a one-off GUI boot, press `e` at the systemd-boot menu and append
  #   systemd.unit=graphical.target
  # to the kernel line (works the same behind chainloaded rEFInd).
  systemd.defaultUnit = lib.mkForce "multi-user.target";

  # Declaratively mask everything that can suspend/hibernate (desktop, so
  # nothing should ever trigger sleep while unattended). /dev/null symlinks
  # survive rebuilds, unlike a manual `systemctl mask`.
  environment.etc = lib.genAttrs [
    "sleep.target"
    "suspend.target"
    "hibernate.target"
    "hybrid-sleep.target"
    "suspend-then-hibernate.target"
  ] (target: { source = "/dev/null"; }) // {
    # Disable Wi-Fi power save so the "Mines" connection stays reachable.
    # 2 = disable (applied at next boot / NetworkManager restart).
    "NetworkManager/conf.d/99-wifi-powersave-off.conf".text = ''
      [connection]
      wifi.powersave = 2
    '';
  };
  # ------------------------------------------------------------------------

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  boot.kernelPackages = pkgs.linuxPackages_latest;

  boot.extraModprobeConfig = ''
    # 24 GiB in 4 KiB pages (24 * 262144 = 6291456)
    options ttm pages_limit=6291456
    options ttm page_pool_size=6291456
  '';

  # 30 GiB of RAM and no swap made big ROCm builds (rocblas, rccl, ...) plus
  # llama-server running concurrently exhaust memory and OOM-kill the nix
  # client. Compressed swap absorbs the spikes; asus/framework already have it.
  zramSwap.enable = true;

  environment.systemPackages = with pkgs; [
    lolcat
    openrgb
    clinfo
    rocmPackages.rocminfo
    inputs.llama-cpp.packages.${pkgs.system}.vulkan
  ];
  
  services.tailscale.enable = true;
  # Tailscale SSH: identity-based auth over the tailnet, no key management.
  # Requires enabling Tailscale SSH in the admin console (Access Controls).
  services.tailscale.extraSetFlags = [ "--ssh" ];

  virtualisation.docker.enable = true;


  
  services.hardware.openrgb.enable = true;

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = with pkgs; [
      rocmPackages.clr.icd   # OpenCL ICD for ROCm
    ];
  };


  users.users.duffy.extraGroups = [ "video" "render" "docker" ];
  security.polkit.enable = true;


  
  boot.kernelModules = [ "i2c-dev" "i2c-piix4" ]; # or i2c-i801 depending
}
