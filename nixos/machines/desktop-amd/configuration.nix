{
  pkgs,
  options,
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
  # Vulkan loader for the Vulkan build of llama-server; without it the backend
  # silently fails to load and inference falls back to the CPU.
  programs.nix-ld.libraries = options.programs.nix-ld.libraries.default ++ [ pkgs.vulkan-loader ];

  environment.systemPackages = with pkgs; [
    amdgpu_top
    rocmPackages.rocm-smi
    nvtopPackages.amd
  ];

  desktopEnv = "gnome";
}
