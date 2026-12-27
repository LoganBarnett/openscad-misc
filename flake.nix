{
  description = "A flake devShell of a variety of OpenSCAD models.";
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    org-fmt.url = "github:LoganBarnett/org-fmt";
    org-fmt.inputs.nixpkgs.follows = "nixpkgs";
    org-fmt.inputs.rust-overlay.follows = "rust-template/rust-overlay";
    org-fmt.inputs.crane.follows = "rust-template/crane";
    # Provides format-staged, the formatter the pre-commit hook runs.
    rust-template.url = "github:LoganBarnett/rust-template";
    rust-template.inputs.nixpkgs.follows = "nixpkgs";
    rust-template.inputs.org-fmt.follows = "org-fmt";
  };

  outputs = { self, nixpkgs, org-fmt, rust-template }@inputs: let
    # rust-template builds format-staged for these systems only.
    forAllSystems = nixpkgs.lib.genAttrs
      rust-template.lib.systemsSupportedForDevelopment;
    overlays = [];
    pkgsFor = system: import nixpkgs { inherit overlays system; };
    orgFmtFor = pkgs:
      org-fmt.packages.${pkgs.stdenv.hostPlatform.system}.default;
    # The pre-commit hook.  format-staged formats the staged content.  It finds
    # the formatters on PATH, so the hook carries them.  A commit made outside
    # the dev shell, such as one from an editor, is then still formatted.
    preCommitFor = pkgs: let
      format-staged = rust-template.packages
        .${pkgs.stdenv.hostPlatform.system}.format-staged;
    in pkgs.writeShellApplication {
      name = "pre-commit";
      runtimeInputs = [ (orgFmtFor pkgs) ];
      text = ''
        exec ${format-staged}/bin/format-staged "$@"
      '';
    };
    packages = (pkgs: let

    in [
      pkgs.openscad
      # Formats org-mode files.
      (orgFmtFor pkgs)
      # Dispatches each file to the formatter treefmt.toml names for it.
      pkgs.treefmt
    ]);
  in {

    devShells = forAllSystems (system: let
      pkgs = pkgsFor system;
    in {
      default = pkgs.mkShell {
        buildInputs = (packages pkgs);
        # Git reads hooks from its common directory, so one link serves the
        # clone and every linked worktree.  In a linked worktree `.git` is a
        # file, so ask git where that directory is.
        shellHook = ''
          _git_common_dir="$(${pkgs.git}/bin/git rev-parse \
            --path-format=absolute --git-common-dir 2>/dev/null)"
          if [ -n "$_git_common_dir" ]; then
            mkdir --parents "$_git_common_dir/hooks"
            ln --symbolic --force \
              ${preCommitFor pkgs}/bin/pre-commit \
              "$_git_common_dir/hooks/pre-commit"
          fi
          unset _git_common_dir
        '';
      };
    });
  };
}
