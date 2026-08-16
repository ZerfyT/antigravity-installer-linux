# 🚀 Antigravity Linux Installer

A unified installer and updater for the Google Antigravity ecosystem on Linux 🐧. Automatically scrapes and installs the latest versions of the Antigravity Desktop App, CLI, and IDE.

## ✨ Features

- 🖥️ **Antigravity 2.x Desktop App**: Installs the latest desktop client.
- ⌨️ **Antigravity CLI**: Sets up the command-line interface.
- 🛠️ **Antigravity IDE**: Installs the integrated development environment.
- 🔄 **Auto-Updater**: Integrates with your system so you can easily update all installed products later using the `antigravity-update` command.

## 📥 Installation

You can run the installer directly from GitHub without cloning the repository. Simply run the following command in your terminal:

```bash
curl -sL https://raw.githubusercontent.com/<USERNAME>/<REPO_NAME>/main/antigravity-installer.sh | bash
```

> ⚠️ **Note**: Replace `<USERNAME>` and `<REPO_NAME>` with your actual GitHub username and repository name.

### 🎛️ Interactive Menu

When you run the installer, it will present an interactive menu allowing you to choose which products to install:

1. Antigravity 2.x Desktop App
2. Antigravity CLI
3. Antigravity IDE
4. Install ALL
5. Exit

## ⬆️ Updating

If you used the installer, it will automatically set up the `antigravity-update` command on your system. To update your installed Antigravity apps in the future, simply run:

```bash
antigravity-update
```

Alternatively, you can manually run the updater directly via curl by passing the `update` argument:

```bash
curl -sL https://raw.githubusercontent.com/<USERNAME>/<REPO_NAME>/main/antigravity-installer.sh | bash -s -- update
```

## 📋 Requirements

The installer relies on standard Linux utilities. Ensure you have the following installed (most are included by default on modern distributions):

- `curl`
- `tar`
- `sudo`
- `grep`
