# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ config, pkgs, ... }:
let
  hasIPv6Internet = true;
  StateDirectory = "dnscrypt-proxy";
in
{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
    ];
  
  # Bootloader.
  # boot.kernelPackages = pkgs.linuxPackages_latest;
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Set your time zone.
  time.timeZone = "Asia/Jakarta";

  # Setup desktop environment (GNOME or Plasma)
  # GNOME
  services.displayManager.gdm.enable = true;
  services.desktopManager.gnome.enable = true;
  services.gnome.gnome-online-accounts.enable = true;
  services.gnome.core-developer-tools.enable = false;
  services.gnome.games.enable = false;
  environment.gnome.excludePackages = with pkgs; [
    showtime # use mpv
    epiphany # use firefox
    gnome-console # use ghostty
  ];
  qt = {
    enable = true;
    platformTheme = "gnome";
    style = "adwaita";
  };
  
  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.inputMethod = {
    enable = true;
    type = "ibus";
    ibus.engines = with pkgs.ibus-engines; [ 
      # mozc
      mozc-ut
    ];
  };

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable sound with pipewire.
  # rtkit (optional, recommended) allows Pipewire to use the realtime scheduler for increased performance.
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true; # if not already enabled
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # If you want to use JACK applications, uncomment the following
    #jack.enable = true;
  };

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.jyrex = {
    isNormalUser = true;
    description = "jyrex";
    extraGroups = [ "networkmanager" "wheel" "docker"];
    # packages = with pkgs; [
    # #  thunderbird
    # ];
  };

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # Install firefox.
  programs.firefox.enable = true;

  # Enable steam 
  programs.steam = {
    enable = true;
    remotePlay.openFirewall = true; # Open ports in the firewall for Steam Remote Play
    dedicatedServer.openFirewall = true; # Open ports in the firewall for Source Dedicated Server
    localNetworkGameTransfers.openFirewall = true; # Open ports in the firewall for Steam Local Network Game Transfers
  };
  boot.kernelModules = [ "ntsync" ];

  # Enable Java
  programs.java.enable = true;
  programs.java.package = pkgs.jdk25;

  # OBS Studio
  programs.obs-studio = {
    enable = true;
    plugins = with pkgs.obs-studio-plugins; [
      wlrobs
      obs-backgroundremoval
      obs-pipewire-audio-capture
      obs-vaapi #optional AMD hardware acceleration
      obs-gstreamer
      obs-vkcapture
      droidcam-obs
    ];
  };

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    wget
    git
    vscodium
    mpv
    qbittorrent
    blender
    obsidian
    tailscale
    rclone
    ghostty
    chromium
    wineWow64Packages.stableFull
    # === MONITORING ===
    pciutils
    dig
    # === GAMING ===
    prismlauncher
    mangohud
    discord
    scrcpy
    # lutris
    protonup-qt
    heroic
    # furmark
    # === GNOME ===
    libreoffice
    gnomeExtensions.appindicator
    gnomeExtensions.dash-to-dock
    gnomeExtensions.freon
    # === DEV ===
    nixd
    python3
    ollama-rocm
    nodejs
    bun
  ];

  # Self hosted photo & video
  services.immich = {
    enable = true;
    port = 2283;
    host = "0.0.0.0";
    openFirewall = true;
    environment.IMMICH_LOG_LEVEL = "warn";
    mediaLocation = "/run/media/jyrex/Gameon/immich-media";
  };
  services.redis.servers.immich.logLevel = "warning";

  # Home media
  services.jellyfin = {
    enable = true;
    openFirewall = true;
  };
  
  # Setup tailscale and nextcloud
  services.tailscale = {
    enable = true;
    useRoutingFeatures = "both";
    authKeyFile = "/run/secrets/tailscale_key";
  };
  # Native nftables Support (Modern Setup)
  # 1. Enable the service and the firewall
  networking.nftables.enable = true;
  networking.firewall = {
    enable = true;
    # Always allow traffic from your Tailscale network
    trustedInterfaces = [ config.services.tailscale.interfaceName ];
    # Allow the Tailscale UDP port through the firewall
    allowedUDPPorts = [ config.services.tailscale.port ];
  };

  # 2. Force tailscaled to use nftables (Critical for clean nftables-only systems)
  # This avoids the "iptables-compat" translation layer issues.
  systemd.services.tailscaled.serviceConfig.Environment = [ 
    "TS_DEBUG_FIREWALL_MODE=nftables" 
  ];

  # 3. Optimization: Prevent systemd from waiting for network online 
  # (Optional but recommended for faster boot with VPNs)
  systemd.network.wait-online.enable = false; 
  boot.initrd.systemd.network.wait-online.enable = false;
  # serve on boot
  systemd.services.tailscale-nextcloud = {
    description = "Serve Nextcloud backend through Tailscale";
    enable = true;
    after = ["network.target" "tailscaled-autoconnect.service"];
    wants = ["network.target" "tailscaled-autoconnect.service"];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "simple";
      ExecStart = ''${pkgs.tailscale}/bin/tailscale serve http://127.0.0.1:11000'';
    };
  };
  
  environment.etc."rclone-mnt.conf".text = ''
    [nextcloud]
    type = webdav
    url = https://nixos.seagull-mackarel.ts.net/remote.php/dav/files/jyrex
    vendor = nextcloud
    user = jyrex
    pass = LMw473C7z_G7oj8kT2F4udJzQKlMBJayHUTJYnD3JDv-PoKj4sT4
  '';

  fileSystems."/run/media/jyrex/Gameon/nextcloud-jyrex" = {
    device = "nextcloud:";
    fsType = "rclone";
    options = [
      "nodev"
      "nofail"
      "allow_other"
      "args2env"
      "config=/etc/rclone-mnt.conf"
      "vfs_cache_mode=writes"
      "x-systemd.after=tailscale-nextcloud.service"
      "x-systemd.requires=tailscale-nextcloud.service"
    ];
  };

  # Bluetooth support
  hardware.bluetooth.enable = true;

  virtualisation.docker = {
    enable = true;
  };
  
  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  networking.hostName = "nixos"; # Define your hostname.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking = {
    nameservers = [ "127.0.0.1" "::1" ];
    # If using dhcpcd:
    dhcpcd.extraConfig = "nohook resolv.conf";
    # If using NetworkManager:
    networkmanager.enable = true;
    networkmanager.dns = "none";
  };
  # networking.firewall.enable = true; enabled above
  networking.firewall.allowPing = true;
  # Open ports in the firewall.
  networking.firewall.allowedTCPPorts = [ 11000 ]; # for tailscale x nextcloud-aio
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;
  # Make sure you don't have services.resolved.enable on.
  # See https://wiki.nixos.org/wiki/Encrypted_DNS


  services.dnscrypt-proxy = {
    enable = true;
    # See https://github.com/DNSCrypt/dnscrypt-proxy/blob/master/dnscrypt-proxy/example-dnscrypt-proxy.toml
    settings = {
      sources.public-resolvers = {
        urls = [
          "https://raw.githubusercontent.com/DNSCrypt/dnscrypt-resolvers/master/v3/public-resolvers.md"
          "https://download.dnscrypt.info/resolvers-list/v3/public-resolvers.md"
        ];
        minisign_key = "RWQf6LRCGA9i53mlYecO4IzT51TGPpvWucNSCh1CBM0QTaLn73Y7GFO3"; # See https://github.com/DNSCrypt/dnscrypt-resolvers/blob/master/v3/public-resolvers.md
        cache_file = "/var/lib/${StateDirectory}/public-resolvers.md";
      };

      # Use servers reachable over IPv6 -- Do not enable if you don't have IPv6 connectivity
      ipv6_servers = hasIPv6Internet;
      block_ipv6 = ! hasIPv6Internet;

      require_dnssec = true;
      require_nolog = false;
      require_nofilter = true;

      # If you want, choose a specific set of servers that come from your sources.
      # Here it's from https://github.com/DNSCrypt/dnscrypt-resolvers/blob/master/v3/public-resolvers.md
      # If you don't specify any, dnscrypt-proxy will automatically rank servers
      # that match your criteria and choose the best one.
      # server_names = [ ... ];
    };
  };
  systemd.services.dnscrypt-proxy.serviceConfig.StateDirectory = StateDirectory;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "25.11"; # Did you read the comment?

}
