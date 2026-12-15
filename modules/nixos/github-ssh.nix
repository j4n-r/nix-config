{ config, ... }:

{
  # Each laptop has its own key for all GitHub SSH access (see home/base/ssh.nix),
  # so pushes work without Bitwarden running and one laptop's key can be revoked alone.
  sops.secrets."github-ssh-key" = {
    sopsFile = ../../secrets/github-ssh-keys.yaml;
    key = "github-${config.networking.hostName}";
    mode = "0400";
    owner = "j4n-r";
  };

  # Pushes run unattended, so ssh must not stop to ask about GitHub's host key.
  programs.ssh.knownHosts."github.com".publicKey =
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl";
}
