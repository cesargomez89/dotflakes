{
  pkgs,
  ...
}:

{
  imports = [
    ../../base.nix
    ../../gnome.nix
    ../../options.nix
    ./hardware-configuration.nix
  ];

  networking.hostName = "desktop-amd";

  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      rocmPackages.clr.icd
      rocmPackages.rocm-smi
      rocmPackages.miopen
      rocmPackages.hipblas
    ];
  };

  # Lets prebuilt generic Linux binaries run (e.g. Unsloth's llama-server).
  programs.nix-ld.enable = true;

  environment.systemPackages = with pkgs; [
    amdgpu_top
    rocmPackages.rocm-smi
    nvtopPackages.amd
    vulkan-tools
  ];

  desktopEnv = "gnome";
}
