{ pkgs, ... }:

{
  programs.delta = {
    enable = true;
    enableGitIntegration = true;
    options = {
      navigate = true;
      line-numbers = true;
      side-by-side = true;
    };
  };

  programs.lazygit = {
    enable = true;
    package = null; # Installed system-wide in modules/dev.nix.
    settings.git = {
      paging = {
        colorArg = "always";
        pager = "delta --dark --paging=never --side-by-side=false";
      };
      diffContextSize = 6;
    };
  };

  programs.git = {
    enable = true;
    # Typst PDFs contain no NUL bytes in their header, so git would diff them
    # as text; that dumps raw bytes into Magit and triggers coding prompts.
    attributes = [ "*.pdf binary" ];

    signing = {
      signByDefault = true;
      format = "ssh";
      # Decrypted by sops-nix at boot.
      key = "/run/secrets/git-signing-key";
      # ssh-keygen -Y sign prefers the agent when it holds the same key, which
      # makes Bitwarden ask for approval on every commit. Sign from the file.
      signer = toString (
        pkgs.writeShellScript "ssh-keygen-no-agent" ''
          unset SSH_AUTH_SOCK
          exec ${pkgs.openssh}/bin/ssh-keygen "$@"
        ''
      );
    };

    settings = {
      user = {
        name = "j4n-r";
        email = "jan.rueggeberg@pm.me";
      };
      init = {
        defaultBranch = "main";
      };
      fetch.prune = true;
      rebase.autoSquash = true;
      merge.conflictStyle = "zdiff3";
      diff.algorithm = "histogram";
      rerere = {
        enabled = true;
        autoUpdate = false;
      };
      # Public half of /run/secrets/git-signing-key, so git can verify signatures.
      gpg.ssh.allowedSignersFile = toString (
        pkgs.writeText "git-allowed-signers" ''
          jan.rueggeberg@pm.me ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDEg2nmtDqX7L73SCGOv8RsWY+OKPp1hf0Cm0LW4OU6S
        ''
      );
      push = {
        autoSetupRemote = true;
      };
      core = {
        editor = "nvim";
      };
      color = {
        ui = true;
      };
      github = {
        user = "j4n-r";
      };
      # Repos cloned over HTTPS push over SSH with this laptop's GitHub key.
      url."git@github.com:".pushInsteadOf = "https://github.com/";
    };
  };
}
