{
  lib,
  buildGoModule,
  fetchFromGitHub,
  pkg-config,
  pcsclite,
}:
buildGoModule (finalAttrs: {
  pname = "yubikey-agent";
  version = "0.2.0";

  src = fetchFromGitHub {
    owner = "FiloSottile";
    repo = "yubikey-agent";
    tag = "v${finalAttrs.version}";
    hash = "sha256-YIIw2pqEoG1jZs9uQfhaXM5Tfj6aXTIrpQ4UrAbY/nY=";
  };

  vendorHash = "sha256-yPzy0r5ogxSE6A433OalqcGVuEvtLm+Vn2fRSXfWdk4=";

  nativeBuildInputs = [ pkg-config ];
  buildInputs = [ pcsclite ];

  ldflags = [
    "-s"
    "-w"
    "-X main.Version=v${finalAttrs.version}"
  ];

  # Install the systemd user unit so `services.yubikey-agent` can wire it up.
  postInstall = ''
    install -Dm644 contrib/systemd/user/yubikey-agent.service \
      "$out/lib/systemd/user/yubikey-agent.service"
    sed -i "s|^ExecStart=[^ ]*yubikey-agent|ExecStart=$out/bin/yubikey-agent|" \
      "$out/lib/systemd/user/yubikey-agent.service"
  '';

  # Ensure CGO is enabled for libpcsclite bindings.
  env.CGO_ENABLED = "1";

  # Upstream tests use a fake YubiKey APDU layer and do not require hardware/network.
  doCheck = true;

  meta = {
    description = "Seamless ssh-agent for YubiKeys with post-quantum hybrid SSH key support";
    homepage = "https://github.com/FiloSottile/yubikey-agent";
    license = lib.licenses.bsd3;
    mainProgram = "yubikey-agent";
  };
})
