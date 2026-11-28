# GitHub Actions - Automated TestFlight Deployment

Deploy Tree Rat to TestFlight **from your phone** using GitHub Actions!

## 🎯 One-Time Setup (5 minutes)

### Step 1: Create GitHub Repository

If not done yet:
1. Go to [github.com/new](https://github.com/new) on your phone/computer
2. Name: `tree-rat`
3. Public or Private
4. Create repository

### Step 2: Push Code to GitHub

**From this agent** (I'll do this):
```bash
git remote add origin https://github.com/YOUR_USERNAME/tree-rat.git
git push -u origin main
```

### Step 3: Add GitHub Secrets

**On your phone** (or computer):

1. Go to your repo: `https://github.com/YOUR_USERNAME/tree-rat`
2. Tap **Settings** tab
3. Scroll to **Secrets and variables** → **Actions**
4. Click **New repository secret** (create each of these):

#### Secret 1: ASC_ISSUER_ID
- **Name**: `ASC_ISSUER_ID`
- **Value**: `d68f4f94-b153-47f6-99d1-7ddaf5efad3b`
- Click **Add secret**

#### Secret 2: ASC_KEY_ID
- **Name**: `ASC_KEY_ID`
- **Value**: `PWZA55NP7Z`
- Click **Add secret**

#### Secret 3: ASC_API_KEY_CONTENT
- **Name**: `ASC_API_KEY_CONTENT`
- **Value**: Copy and paste the **entire contents** of your `AuthKey_PWZA55NP7Z.p8` file
  - Should look like:
    ```
    -----BEGIN PRIVATE KEY-----
    MIGTAgEAMBMGByqGSM49AgEGCCqGSM49AwEHBHkwdwIBAQQg...
    (multiple lines)
    -----END PRIVATE KEY-----
    ```
- Click **Add secret**

✅ **Secrets configured!**

---

## 🚀 Deploy to TestFlight (From Your Phone!)

### Every Time You Want to Deploy:

1. **Go to your GitHub repo on your phone**
   - `https://github.com/YOUR_USERNAME/tree-rat`

2. **Tap Actions tab** (top menu)

3. **Tap "Deploy to TestFlight"** (left sidebar)

4. **Tap "Run workflow"** button (right side)
   - Branch: `main`
   - Tap **Run workflow** (green button)

5. **Watch it build!** ⏱️ (~10-15 minutes)
   - Tap on the running workflow to see progress
   - Green checkmark ✅ = Success!
   - Red X ❌ = Failed (tap to see logs)

6. **Check App Store Connect** (~20-30 min after success)
   - Build will appear in TestFlight
   - Status: Processing → Ready to Test

---

## 📱 From Your Phone: Complete Flow

```
1. Open GitHub repo on phone browser
   ↓
2. Actions → Deploy to TestFlight → Run workflow
   ↓
3. Wait 10-15 minutes (build runs on GitHub's Mac)
   ↓
4. Success! ✅
   ↓
5. Wait 20-30 minutes (Apple processes)
   ↓
6. Open App Store Connect → TestFlight
   ↓
7. Add testers → Send invites
   ↓
8. Install from TestFlight app! 🎉
```

---

## 🔧 Troubleshooting

### "Invalid Bundle Identifier"
- Make sure your App Store Connect app uses: `org.noweapon.treerat`
- Check GitHub Actions logs for exact error

### "Authentication failed"
- Verify secrets are correct in Settings → Secrets
- Key ID and Issuer ID must match exactly

### "No provisioning profiles found"
- First build might fail - this is normal
- Xcode needs to generate profiles
- May require manual Xcode setup (one time)

### Build Failed
- Tap on failed workflow
- Read the error logs
- Common issues:
  - Code signing (needs Apple Developer account setup)
  - Missing certificates (may need manual Xcode setup first time)

---

## 🎨 Customization

### Auto-deploy on every push

Edit `.github/workflows/deploy-testflight.yml`:

Uncomment these lines:
```yaml
push:
  branches: [ main ]
```

Now every `git push` automatically deploys!

### Change Flutter version

In workflow file:
```yaml
flutter-version: '3.50.1'  # Change to desired version
```

---

## 📊 Monitor Builds

**On your phone:**
1. GitHub repo → Actions tab
2. See all build history
3. Download IPA artifacts (if you want local copy)

**Get notifications:**
- GitHub mobile app → Settings → Notifications
- Get push notifications for build success/failure

---

## 💰 Cost

**GitHub Actions is FREE for:**
- Public repos: Unlimited
- Private repos: 2,000 minutes/month free
- Each build takes ~10-15 minutes
- = ~130 builds/month free on private repos

---

## 🔐 Security

✅ **Secure:**
- Secrets encrypted by GitHub
- Only visible to workflows
- Can't be read after creation
- Automatically injected during builds

❌ **Never:**
- Commit secrets to code
- Share secrets in issues/PRs
- Post secrets in public

---

## 🎯 Quick Reference

**Deploy**: GitHub repo → Actions → Deploy to TestFlight → Run workflow

**Check status**: Actions tab → Latest run

**View in TestFlight**: appstoreconnect.apple.com → TestFlight

**Add testers**: TestFlight → Internal Testing → Add (+)

---

## ✨ Benefits

- 📱 Deploy from anywhere (phone, tablet, laptop)
- ☁️ No Mac required
- 🔄 Automated builds
- 📦 Version tracking
- 🚀 One-click deployment
- 💾 IPA artifacts saved
- 📧 Email notifications

---

## Need Help?

1. Check workflow logs in Actions tab
2. See TestFlight deployment guide in docs/
3. Check App Store Connect for build status

**Ready to set up?** Add those three secrets to your GitHub repo and you're done! 🚀
