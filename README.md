# github-actions-ssh-deploy-setup

Automate or manually set up an SSH key pair (ed25519) for GitHub Actions so your workflow can securely deploy to a remote server (e.g. a VPS). This repo gives you:

1. `setup_ssh.sh` – an interactive helper script.
2. This `README.md` – clear manual + automated instructions.

IMPORTANT: Never commit your private key. Only add it as an encrypted GitHub Repository Secret named `SSH_PRIVATE_KEY`.

---
## ✅ Prerequisites

You need these on the machine where you generate the key (your local dev box or a secure jump host):

- `ssh` / `ssh-keygen` (OpenSSH 7.8+ recommended)
- `ssh-copy-id` (available on most Linux distros & macOS via Homebrew: `brew install ssh-copy-id`)
- Bash shell (Linux, macOS, WSL, or Git Bash)
- Access to the remote server over SSH (password or existing key)
- Permissions to append to the remote user's `~/.ssh/authorized_keys`

If on Windows without WSL, install Git for Windows and run inside **Git Bash**, or use **WSL**.

---
## 🚀 Option 1: Automated Setup (Recommended)

Run the included script to generate and install the key, then copy the private key into a GitHub secret.

### Steps

1. Clone (or download) this repository locally.
2. Make the script executable (if needed):
```bash
chmod +x setup_ssh.sh
```
3. Run the script:
```bash
bash setup_ssh.sh
```
4. When prompted:
   - Enter your server login in the form `user@host` (e.g. `deploy@example.com`).
   - Optionally enter a key filename (default: `id_ed25519_github_actions`).
5. The script will:
   - Generate an **ed25519** key (no passphrase).
   - Install the public key on the remote server using `ssh-copy-id` (or show fallback instructions).
   - Display the **private key** with a clear delimiter block.
6. Copy the printed private key (including the `-----BEGIN OPENSSH PRIVATE KEY-----` lines) and add it as a GitHub Secret named: `SSH_PRIVATE_KEY`.

### Add Secret in GitHub

In your target repository (the one that will deploy):

GitHub UI → Settings → Secrets and variables → Actions → New repository secret:

- Name: `SSH_PRIVATE_KEY`
- Value: (paste the private key contents)

Click Save.

---
## 🛠 Option 2: Manual Setup

Follow these steps if you prefer not to run the script.

### 1. Generate an ed25519 key pair (no passphrase)

```bash
ssh-keygen -t ed25519 -N "" -C "github-actions-deploy $(date -u +%Y-%m-%dT%H:%M:%SZ)" -f ~/.ssh/id_ed25519_github_actions
```

This creates:

- Private key: `~/.ssh/id_ed25519_github_actions`
- Public key:  `~/.ssh/id_ed25519_github_actions.pub`

### 2. Copy the public key to the remote server

```bash
ssh-copy-id -i ~/.ssh/id_ed25519_github_actions.pub user@host
```

(Replace `user@host` with your actual server login.)

If `ssh-copy-id` is unavailable, append manually:

```bash
cat ~/.ssh/id_ed25519_github_actions.pub | ssh user@host 'mkdir -p ~/.ssh && chmod 700 ~/.ssh && cat >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys'
```

### 3. Display the private key & copy it

```bash
cat ~/.ssh/id_ed25519_github_actions
```

Copy everything.

### 4. Add GitHub Secret

Add a secret named `SSH_PRIVATE_KEY` in your repository settings (see automated section above).

---
## 🧪 Test the Key Locally (Optional but Smart)

```bash
ssh -i ~/.ssh/id_ed25519_github_actions user@host 'echo Connected via new key.'
```

If you see the message, the key works.

---
## 🧷 Example GitHub Actions Workflow Snippet

Below is a minimal deployment snippet using the secret. Adjust paths and commands to your project.

```yaml
name: Deploy
on:
  push:
    branches: [ main ]

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - name: Checkout
        uses: actions/checkout@v4

      - name: Setup SSH
        run: |
          install -m 700 -d ~/.ssh
          echo "$SSH_PRIVATE_KEY" > ~/.ssh/id_ed25519
          chmod 600 ~/.ssh/id_ed25519
          printf "Host *\n  StrictHostKeyChecking no\n" > ~/.ssh/config
        env:
          SSH_PRIVATE_KEY: ${{ secrets.SSH_PRIVATE_KEY }}

      - name: Deploy
        run: |
          ssh -i ~/.ssh/id_ed25519 user@host 'echo Deploy commands go here'
```

For production tighten security: pin host key, restrict user permissions, avoid `StrictHostKeyChecking no`.

---
## 🔒 Security Notes

- Treat the private key as a credential; rotate periodically.
- Create a *dedicated* deploy user on the server with limited permissions.
- Consider restricting the key in `~/.ssh/authorized_keys` with `command=`, `from=`, or a restricted shell if exposure risk is higher.
- Never echo secrets in workflow logs.

---
## 🧹 Revoking / Rotating

1. Remove the corresponding public key line from `~/.ssh/authorized_keys` on the server.
2. Delete or replace the GitHub secret.
3. Generate a new key and repeat setup.

---
## ❓ Troubleshooting

| Issue | Possible Cause | Fix |
|-------|----------------|-----|
| `ssh-copy-id: command not found` | Not installed | Install via package manager or use manual append method |
| Permission denied (publickey) | Key not installed or wrong user | Verify `authorized_keys` and remote user path |
| Still asked for password | Wrong key file used | Ensure `-i` path matches generated key |
| Workflow fails connecting | Missing secret or wrong formatting | Ensure no extra spaces and correct secret name |

---
## 📄 License

See `LICENSE` (MIT unless otherwise specified).

---
## 🙌 Attribution

Script and docs authored for fast, reproducible GitHub Actions SSH deployment setup.

---
### Next Steps

- Integrate into a full deployment pipeline.
- Add host key pinning in workflow for stronger MITM protection.

Happy deploying!
