# Dotfiles

Please keep in mind, this scrips are mostly mean to work in a fedora linux distribution, although some of them may run in other oss, fedora is the main target.

Long life to fedora.

Just run this command

```bash
git clone https://github.com/th3fishMk/dotfiles.git ~/.dotfiles && bash ~/.dotfiles/startup.sh
```

To make any new scripts executable, run:

```bash
chmod +x <filename>
```

## What does this project do

- Detects whether or not I am using fedora on bare metal or WSL (just in case)
- Personalize fedora the way I like (specially the terminal)
  - fast-fetch
  - history
  - github info for repos
  - python virtual environment support (auto enable)
  - better directory display
- Adds aliases ([see file](bash/.bash-aliases))
- Adds functions ([see file](bash/.bash-functions))
- Adds git-specific functions (and GitHub)
- install all the developer things I need, such as
  - Cargo
  - dotNET
  - npm
  - Pnpm
- Nvidia driver installation
- Improves DNFs configs
- Install all my personal apps (DNF and Flatpaks)

Optional Scripts

- Some nvidia fixes for known bugs
- Save configs for `zed` and `vscode`

## How did I use AI on this repo

This repo was rewritten using mostly gemini. Most, if not all, functions, where written by AI.  
Reason: I have no interest on learning bash
