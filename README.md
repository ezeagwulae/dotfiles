# Mac dotfiles

My macOS shell, Git configuration, and software list, managed with [chezmoi](https://www.chezmoi.io/) and stored in [ezeagwulae/dotfiles](https://github.com/ezeagwulae/dotfiles).

## What this repository restores

| Repository file | Installed location | Contents |
| --- | --- | --- |
| `dot_zshrc` | `~/.zshrc` | Oh My Zsh configuration, the `robbyrussell` theme, the bundled `git` plugin, and Bun/PATH settings |
| `dot_gitconfig` | `~/.gitconfig` | Git identity, Git LFS filters, and a global ignore-file path |
| `Brewfile` | `~/Brewfile` | Homebrew packages, Docker Desktop, editor extensions, and npm packages |

Chezmoi copies configuration into the home directory. Installing packages is a separate step. There are currently no automatic installation scripts or machine-specific templates. `.chezmoiignore` keeps this README out of the home directory.

SSH keys, authentication sessions, project files, terminal profiles, and macOS system preferences are not included. Keep a separate backup for data and settings outside this repository.

## Set up a new Mac

### 1. Install the prerequisites

Install Apple's command-line tools if they are missing:

```sh
xcode-select --install
```

Wait for installation to finish. Install Homebrew using the instructions at [brew.sh](https://brew.sh/). Follow the installer's next steps to add Homebrew to your shell environment; the location differs between Apple Silicon and Intel Macs.

```sh
brew install chezmoi git-lfs
```

Git LFS is needed by the tracked Git configuration but is not currently listed in the Brewfile. Homebrew's shell setup, usually in `~/.zprofile`, is also not tracked here.

### 2. Set up SSH access to GitHub

If this Mac already has GitHub SSH access, test it and continue to step 3. Otherwise, create a key for this Mac:

```sh
ssh-keygen -t ed25519 -C "ezeagwulae@gmail.com"
```

Replace the email placeholder. Use a passphrase and do not overwrite an existing key. The commands below assume the default filename, `~/.ssh/id_ed25519`.

```sh
eval "$(ssh-agent -s)"
/usr/bin/ssh-add --apple-use-keychain ~/.ssh/id_ed25519
pbcopy < ~/.ssh/id_ed25519.pub
```

In [GitHub's SSH settings](https://github.com/settings/keys), add the copied public key as an authentication key. Give it a name that identifies this Mac.

Run this command to add the settings to `~/.ssh/config`. It creates the file if needed, adds a `Host github.com` block if one is missing, and adds any missing settings to an existing block. It leaves existing values in place, so review the file if the block already defines one of these settings.

```sh
mkdir -p ~/.ssh
python3 - <<'PY'
from pathlib import Path
import re

config = Path.home() / ".ssh" / "config"
lines = config.read_text().splitlines() if config.exists() else []
settings = ["  AddKeysToAgent yes", "  UseKeychain yes", "  IdentityFile ~/.ssh/id_ed25519"]

start = next(
    (i for i, line in enumerate(lines)
     if re.match(r"^\s*Host\s+", line)
     and "github.com" in line.split()[1:]),
    None,
)

if start is None:
    if lines and lines[-1].strip():
        lines.append("")
    lines.extend(["Host github.com", *settings])
else:
    end = next(
        (i for i in range(start + 1, len(lines))
         if re.match(r"^\s*(Host|Match)\s+", lines[i])),
        len(lines),
    )
    present = {line.strip().split()[0].lower() for line in lines[start + 1:end] if line.strip()}
    missing = [setting for setting in settings if setting.strip().split()[0].lower() not in present]
    lines[start + 1:start + 1] = missing

config.write_text("\n".join(lines) + "\n")
config.chmod(0o600)
Path.home().joinpath(".ssh").chmod(0o700)
print(f"Updated {config}")
PY
```

Test access:

```sh
ssh -T git@github.com
```

On the first connection, compare the host fingerprint with [GitHub's published fingerprints](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/githubs-ssh-key-fingerprints) before accepting it. Success should greet `ezeagwulae`. The message that GitHub does not provide shell access is expected, as is exit code 1 for this test.

### 3. Download the configuration and install Oh My Zsh

On a Mac that does not already manage this repository with chezmoi:

```sh
chezmoi init git@github.com:ezeagwulae/dotfiles.git
```

This downloads the source without applying it. If chezmoi already manages another repository, back up its source and configuration before changing it.

The tracked `.zshrc` expects Oh My Zsh at `~/.oh-my-zsh`. If that directory does not exist, install it:

```sh
git clone --depth=1 https://github.com/ohmyzsh/ohmyzsh.git "$HOME/.oh-my-zsh"
```

The configured theme and `git` plugin are included in Oh My Zsh. No third-party Zsh plugins are currently declared.

### 4. Review portability details before applying

Back up any existing `.zshrc`, `.gitconfig`, and `Brewfile` that you want to keep. Preview the proposed changes:

```sh
chezmoi diff
```

Review these details in the current configuration:

- Git uses a Contentful email address and the name `Manny`. Change the identity before making commits from a personal machine.
- The Bun completion line refers to `/Users/emmanuel.ezeagwula/.bun/_bun`. For another username, change both occurrences in that line to `$HOME/.bun/_bun`. The completion file itself is not tracked; the line loads it only if it exists.
- Git's `core.excludesfile` refers to `/Users/emmanuel.ezeagwula/.config/git/ignore`. Use `~/.config/git/ignore` for a portable path. The ignore file itself is not tracked yet, so restore its rules separately or add it from the original Mac.

Edit the managed source with `chezmoi edit ~/.zshrc` or `chezmoi edit ~/.gitconfig`. Shared fixes can be committed using the workflow below. Use templates for values that must differ between Macs.

Once the preview is correct:

```sh
chezmoi apply
```

### 5. Install the listed software

Review `~/Brewfile` before running it. It includes editor extensions, including `anysphere.*` entries, but does not install an editor. Install the intended editor and its command-line launcher first. Check extension availability for that editor; remove or replace incompatible entries in the managed Brewfile before installation.

```sh
brew bundle install --file="$HOME/Brewfile"
brew bundle check --file="$HOME/Brewfile"
```

If an extension fails to install, resolve that entry and rerun the commands. A Brewfile records desired packages, not an exact version snapshot. Installation may upgrade existing packages; add `--no-upgrade` to the install command to avoid upgrading installed dependencies.

Open a new terminal window to load the restored shell configuration. Sign into apps separately. If you use GitHub CLI, run `gh auth login`; SSH access for Git does not authenticate `gh`.

## Use the configuration across multiple Macs

Each Mac has two copies: the files you use in your home directory, and chezmoi's Git-backed source directory. Run `chezmoi source-path` to locate the source. Changes sync only when you commit, push, pull, and apply them.

### Receive changes on another Mac

Before pulling, inspect both the source repository and the home-directory files:

```sh
chezmoi git status --short
chezmoi diff
```

If either shows work you want to keep, save it using the publishing workflow below before proceeding. `chezmoi diff` compares source with the live files; review its direction before applying anything.

With local work saved and committed, pull without applying:

```sh
chezmoi git -- pull --ff-only
chezmoi diff
```

Review the preview, then apply:

```sh
chezmoi apply
```

If the Brewfile changed, run `brew bundle install --file="$HOME/Brewfile"` separately. When you want to pull and apply immediately, `chezmoi update` combines those operations. It does not install the Brewfile's packages.

### Edit and publish a shared setting

Receive the latest changes first. Edit the managed source, preview it, and apply it locally:

```sh
chezmoi edit ~/.zshrc
chezmoi diff
chezmoi apply
```

If you edited the live file directly in your editor, capture that change instead:

```sh
chezmoi add ~/.zshrc
```

For this `.zshrc` example, review and publish only the intended source file:

```sh
chezmoi git diff
chezmoi git add dot_zshrc
chezmoi git -- diff --cached
chezmoi git -- commit -m "Update Zsh configuration"
chezmoi git push
```

Use `dot_gitconfig` for Git configuration changes and `Brewfile` for package-list changes. On the other Mac, follow the receive workflow above. Editing a live file alone does not update the repository, and editing the source alone does not update the live file.

If a fast-forward pull or push fails because both Macs have new commits, commit local work first. Run `chezmoi git -- pull --rebase`, resolve any reported conflicts in the source directory, and continue with `git rebase --continue` there. Review with `chezmoi diff` before applying, then push. Do not force-push to resolve routine sync conflicts.

### Add a file or update the software list

Add individual reviewed files rather than whole configuration directories. For example, on the Mac with the global Git ignore rules:

```sh
chezmoi add ~/.config/git/ignore
chezmoi git diff
chezmoi git status --short
```

Review new files as well as tracked diffs before staging them. Commit and push the resulting source paths shown by Git status.

To refresh the software list from a Mac:

```sh
brew bundle dump --file="$HOME/Brewfile" --force
chezmoi add ~/Brewfile
chezmoi git diff
```

The dump replaces the list with that Mac's supported installed packages. Review additions and removals before committing so one Mac does not accidentally remove software needed by another.

## Keep machine-specific settings separate

The current files are shared verbatim. A local edit to a managed file can be overwritten by a later apply. Prefer `$HOME` in shell paths and `~/...` for Git path settings.

For different Git identities, you can convert `.gitconfig` to a chezmoi template. This is an optional extension, not configured in this repository yet:

1. On each Mac, add a `[data]` section to `~/.config/chezmoi/chezmoi.toml`, preserving any existing configuration:

   ```toml
   [data]
     gitName = "Your name"
     gitEmail = "your-email@example.com"
   ```

2. On one Mac, run `chezmoi add --template ~/.gitconfig`, then `chezmoi edit ~/.gitconfig`.
3. Replace only the existing `[user]` name and email values with these template expressions, keeping the rest of the file:

   ```ini
   [user]
       name = {{ .gitName | quote }}
       email = {{ .gitEmail | quote }}
   ```

4. Run `chezmoi diff`, apply, and commit the rename to `dot_gitconfig.tmpl` and its content changes. Configure the data on every other Mac before applying the template there.

The local `chezmoi.toml` stays on each Mac. Once a file is templated, edit its source with `chezmoi edit` so you preserve the template expressions.

Keep private SSH keys, tokens, passwords, shell history, and authentication files out of Git. Register a separate SSH key for each Mac. A private repository is still not a secret store.

## References

- [Chezmoi daily operations](https://www.chezmoi.io/user-guide/daily-operations/)
- [Chezmoi machine-specific configuration](https://www.chezmoi.io/user-guide/manage-machine-to-machine-differences/)
- [Homebrew Bundle](https://docs.brew.sh/Brew-Bundle-and-Brewfile)
- [GitHub SSH setup](https://docs.github.com/en/authentication/connecting-to-github-with-ssh/generating-a-new-ssh-key-and-adding-it-to-the-ssh-agent)
- [Oh My Zsh installation](https://github.com/ohmyzsh/ohmyzsh#manual-installation)
