# Lets the logged-in user open the light's hidraw node. uaccess is applied by 73-seat-late.rules,
# so this file must sort before it.
{pkgs, ...}: {
  services.udev.packages = [
    (pkgs.writeTextDir "lib/udev/rules.d/70-hemoglowbin.rules" ''
      SUBSYSTEM=="hidraw", ATTRS{idVendor}=="0fd9", ATTRS{idProduct}=="00a0", TAG+="uaccess"
    '')
  ];
}
