# Slow end-to-end check of the boot themes: a UEFI VM boots through GRUB (themed) and Plymouth.
# Run: nix build .#vmTests.x86_64-linux.boot -L ; screenshots land in ./result/
{ pkgs, self }:
pkgs.testers.runNixOSTest {
  name = "mrthn-boot";
  nodes.machine = { ... }: {
    imports = [ self.nixosModules.boot ];
    mrthn-shl.boot = { grub.enable = true; plymouth.enable = true; };
    virtualisation = { useBootLoader = true; useEFIBoot = true; memorySize = 2048; resolution = { x = 1920; y = 1080; }; };
    boot.loader = {
      timeout = 20;
      efi.canTouchEfiVariables = false;
      grub = { enable = true; device = "nodev"; efiSupport = true; efiInstallAsRemovable = true; };
    };
    boot.plymouth.extraConfig = "ShowDelay=0";   # the default 0 s already; set so the test never depends on it
    # the test needs a serial console, which would force Plymouth into its text "details" view
    boot.kernelParams = [ "plymouth.debug" "plymouth.ignore-serial-consoles" ];
  };
  testScript = ''
    import time
    machine.start()
    # GRUB countdown, then the splash; take a series so one lands on each stage
    for i in range(30):
        time.sleep(4)
        machine.screenshot(f"boot-{i:02d}")
    machine.wait_for_unit("multi-user.target")
    machine.copy_from_machine("/var/log/plymouth-debug.log")
  '';
}
