{ config, lib, pkgs, inputs, ... }:

let
  # Frozen nixpkgs (see flake.nix and hosts/pc/configuration.nix): keeps ORT,
  # and thus the darktable-nightly build, stable across `nix flake update`.
  frozenPkgs = import inputs.nixpkgs-frozen {
    inherit (pkgs) system;
    config.allowUnfree = true;
  };
in
{

  # nixpkgs.overlays = [
  #   (final: prev: {
  #     khal = prev.khal.overrideAttrs (_: {
  #       # Nixpkgs' Sphinx hook needs a single string with structured attrs.
  #       sphinxBuilders = [ "html man" ];
  #     });
  #   })
  # ];

  imports = [
    ./hardware-configuration.nix
    # Darktable nightly with AI on stock CPU ONNX Runtime. No ROCm here:
    # building ROCm on the laptop makes updates painfully slow.
    (import ../darktable.nix {
      inherit inputs;
      ort = frozenPkgs.onnxruntime;
    })
  ];

  networking.hostName = "framework";
  networking.nameservers = [ "1.1.1.1" "100.100.100.100" ];
  networking.resolvconf.dnsExtensionMechanism = false;
  
  environment.systemPackages = with pkgs; [
    fswebcam
    framework-tool
    prismlauncher
    lolcat
    kdePackages.filelight
    powertop
    gpclient
    openconnect
  ];

  services.framework-control.enable = true;

  programs.virt-manager.enable = true;
  users.groups.libvirtd.members = ["duffy"];
  virtualisation.libvirtd.enable = true;
  virtualisation.spiceUSBRedirection.enable = true;
  
  programs.appimage.enable = true;
  programs.appimage.binfmt = true;


  services.upower.enable = true;

  powerManagement.powertop.enable = true;
  services.power-profiles-daemon.enable = true;

  # The current Nixpkgs framework-laptop-kmod package lacks a certificate
  # expected by the kernel module aggregator with linuxPackages_latest.
  hardware.framework.enableKmod = lib.mkForce false;

  zramSwap.enable = true;

  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = true;
  services.blueman.enable = true;

  services.keyd = {
    enable = true;
    keyboards.default = {
      ids = [ "*" ];
      settings = {
        main = {
          capslock = "esc";
        };
      };
    };
  };


  environment.etc."libinput/local-overrides.quirks".text = ''
    [keyd virtual keyboard]
    MatchUdevType=keyboard
    MatchName=keyd*keyboard
    AttrKeyboardIntegration=internal
  '';
 
  services.libinput = {
    enable = true;
  };
  
  services.gnome.gnome-keyring.enable = true;

  virtualisation.docker.enable = true;

  systemd.services.docker = {
    after = lib.mkForce [ "firewalld.service" "containerd.service" "time-set.target" ];
    wants = lib.mkForce [ "containerd.service" ];
  };

  systemd.services."NetworkManager-wait-online".enable = false;

  services.cloudflare-warp.enable = true;
  
  services.tailscale.enable = true;
  # Tailscale SSH: identity-based auth over the tailnet, no key management.
  # Requires enabling Tailscale SSH in the admin console (Access Controls).
  services.tailscale.extraSetFlags = [ "--ssh" ];
  users.users.duffy.extraGroups = [ "docker" ];

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  boot.kernelPackages = pkgs.linuxPackages_latest;
}
