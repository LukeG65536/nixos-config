{ config, pkgs, inputs, ... }:

{

  imports = [
    ./hardware-configuration.nix
  ];


  networking.hostName = "pc";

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
