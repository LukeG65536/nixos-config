{ config, lib, pkgs, ... }:

{

  imports = [
    ./hardware-configuration.nix
    ./mc.nix
  ];


  networking.hostName = "asus";

  services.udev.extraRules = ''
    SUBSYSTEM=="input", ATTRS{name}=="ELAN9008:00 04F3:2C8C", ENV{LIBINPUT_IGNORE_DEVICE}="1"
  '';

  
  environment.systemPackages = with pkgs; [
    lolcat
    kdePackages.filelight
    asusctl
    supergfxctl
  ];

  programs.virt-manager.enable = true;
  users.groups.libvirtd.members = ["duffy"];
  virtualisation.libvirtd.enable = true;
  virtualisation.spiceUSBRedirection.enable = true;
  
  programs.appimage.enable = true;
  programs.appimage.binfmt = true;

  hardware.opentabletdriver.enable = true;
  

  services.upower.enable = true;

  services.asusd = {
    enable = true;
    # enableUserService = true; # Highly recommended for ROG Control Center features
  };

  services.supergfxd.enable = true;


  hardware.nvidia.powerManagement.enable = true;
  services.power-profiles-daemon.enable = true;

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

  services.logind.settings.Login = {
    HandleLidSwitch = "ignore";
    HandleLidSwitchExternalPower = "ignore";
    HandleLidSwitchDocked = "ignore";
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
  
  services.tailscale.enable = true;
  # Tailscale SSH: identity-based auth over the tailnet, no key management.
  # Requires enabling Tailscale SSH in the admin console (Access Controls).
  services.tailscale.extraSetFlags = [ "--ssh" ];
  users.users.duffy.extraGroups = [ "docker" ];

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {
    modesetting.enable = true;
    open = false; # Set to true if using open-source kernel modules on supported cards
    package = config.boot.kernelPackages.nvidiaPackages.stable;
  };

  
  zramSwap.enable = true;

  swapDevices = [
    {
      device = "/var/lib/swapfile";
      size = 16 * 1024;
    }
  ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  boot.kernelPackages = pkgs.linuxPackages_latest;
}
