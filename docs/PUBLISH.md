# Publish this project to GitHub

The folder is prepared as a repository working tree. The remote GitHub repository still needs to be created first.

## 1. Create the empty GitHub repository

1. Open GitHub and select **New repository**.
2. Name it `Azure-Virtual-Desktop`.
3. Choose **Public** for a portfolio repository, or Private if you want to review it before publication.
4. Do not initialize it with a README, `.gitignore` or license; those files are already included here.
5. Create the repository.

## 2. Push the project folder

Open PowerShell in the extracted `Azure-Virtual-Desktop` folder and run:

```powershell
git init
git add .
git commit -m "Initial commit: Azure Virtual Desktop lab"
git branch -M main
git remote add origin https://github.com/MarwannHassan/Azure-Virtual-Desktop.git
git push -u origin main
```

Use Git Credential Manager or the supported GitHub sign-in flow when Git asks you to authenticate. Do not put a personal access token in the command, README or repository.

## 3. Enable GitHub Pages

1. Open the new repository → **Settings → Pages**.
2. Under **Build and deployment**, choose **Deploy from a branch**.
3. Select branch `main` and folder `/docs`.
4. Save and wait for the deployment to finish.

The visual guide will be available at:

`https://marwannhassan.github.io/Azure-Virtual-Desktop/`

## Before changing visibility to Public

Review the selected screenshots and remove any detail you do not want public. The included copies have browser chrome cropped and visible GUIDs/subscription names blurred, but you should still make your own final privacy check. Never publish passwords, storage keys, private certificates, tenant IDs, subscription IDs or personal account details.
