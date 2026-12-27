{ config, ... }: {
  hardware = {
    nvidia = {
      branch = "latest";
      open = true;
      powerManagement.enable = true;
    };
    nvidia-container-toolkit.enable = true;
  };
  services.xserver.videoDrivers = [ "nvidia" ];
}
