{
  config,
  lib,
  namespace,
  ...
}:
{
  imports = [
    (lib.custom.microvm.mkMicrovms ./.)
  ];
  ${namespace}.microvms.vmLan = config.hostSpec.networking.subnets.c-lan;
}
