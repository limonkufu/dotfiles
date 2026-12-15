# dotfiles

macOS (Apple silicon) setup, managed with [chezmoi](https://www.chezmoi.io/).

## New Mac

1. Run the bootstrap. It asks for your password, then:

    - **Profile**: `work` has one git identity (work) and starts with a smaller set of groups.
      `hybrid` has both identities and starts with everything.
    - **Groups**: what to install. Press Enter to keep the profile's set, or pick your own.
    - **Apps Script URL** that Claude may call without asking. Leave it blank for none.
    - **Git email** for each identity.

    ``` bash
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/limonkufu/dotfiles/main/executable_bootstrap.sh)"
    ```

    It installs Homebrew and chezmoi, writes the config files, installs the
    [packages](.chezmoitemplates/Brewfile), sets the login shell and applies the macOS preferences.
    If a package fails, fix it and run `chezmoi apply` again.

2. Add what is deliberately not in this public repo:

    - **Work Mac**: a new key (`ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519`), added to GitLab for
      both authentication and signing. Copy the hosts you need into `~/.ssh/config`.
    - **Hybrid Mac**: `id_ed25519` (work), `id_ed25519github` (personal), `config` and the two
      `allowed_signers_*` files.
    - Commits are signed, so `git commit` fails until the key exists.
    - The private files listed in [.chezmoiignore](.chezmoiignore). With Remote Login on for the new
      Mac, run this on the old one. Nushell loads the two scripts only where they exist.

        ``` bash
        NEW=user@new-mac
        scp ~/.claude/CLAUDE.md "$NEW:.claude/"
        scp ~/.config/nushell/aliases/jira-cli.nu "$NEW:.config/nushell/aliases/"
        scp ~/.config/nushell/scripts/set-env.nu "$NEW:.config/nushell/scripts/"
        ```

3. Sign in:

    ``` bash
    gh auth login
    glab auth login --hostname gitlab.com --web -g ssh -p https
    atuin login   # optional: merges shell history with your other Macs
    ```

4. Open any app that needs Accessibility or other permissions (window manager, Raycast).

## Day to day

| Task | Command |
| --- | --- |
| See what has drifted | `chezmoi status`, `chezmoi diff` |
| Keep a local change | `chezmoi re-add FILE`, or `chezmoi merge FILE` for a template |
| Update another Mac | `chezmoi update` |
| Add a package | Edit `.chezmoitemplates/Brewfile`, then `chezmoi apply` |
| Change this Mac's groups | Edit `groups` in `~/.config/chezmoi/chezmoi.toml`, then `chezmoi apply` |

Dropping a group stops managing its files and packages. It does not uninstall them.

This repo is public. `re-add` copies files as they are, so check `git diff` and run
`gitleaks dir .` before you push.
