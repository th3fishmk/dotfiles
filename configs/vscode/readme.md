# vscode

Some config worth saving (imo) about vscode

## How to save installed extensions list to a file

```bash
code --list-extensions > extensions.txt
```

## How to install extensions from a file

Assuming that you ran the previous command, or that the file is named `extensions.txt`

```bash
xargs -n 1 code --install-extension < extensions.txt
```
