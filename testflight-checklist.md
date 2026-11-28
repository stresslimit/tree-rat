# TestFlight Deployment - Quick Checklist

## ✅ Your Tasks (Browser)

### Part 1: App Store Connect Setup (8 minutes)

**Apple Developer Portal** - Create Bundle ID:
- [ ] Go to developer.apple.com/account
- [ ] Certificates, Identifiers & Profiles
- [ ] Identifiers → + button
- [ ] App IDs → Continue
- [ ] Description: "Tree Rat"
- [ ] Bundle ID: `com.treerat.tree-rat` (or custom)
- [ ] Enable Camera capability
- [ ] Register

**App Store Connect** - Create App:
- [ ] Go to appstoreconnect.apple.com
- [ ] My Apps → + button → New App
- [ ] Platform: iOS
- [ ] Name: "Tree Rat"
- [ ] Bundle ID: (select the one you created)
- [ ] SKU: `tree-rat-001`
- [ ] Create

### Part 2: API Key Setup (3 minutes)

**Generate API Key**:
- [ ] App Store Connect → Users and Access → Keys
- [ ] Team Keys tab
- [ ] + button (Generate API Key)
- [ ] Name: "Cursor Agent Deployment"
- [ ] Access: App Manager (or Admin)
- [ ] Generate

**Download & Record**:
- [ ] Download .p8 file (⚠️ ONE TIME ONLY!)
- [ ] Copy **Issuer ID** (top right, UUID format)
- [ ] Copy **Key ID** (from keys list, 10 chars)
- [ ] Save .p8 file securely

### Part 3: Provide to Agent (2 minutes)

**Create credentials file** on your machine:
```bash
cat > ~/tree_rat_secrets.env << 'EOF'
export ASC_ISSUER_ID="your-issuer-id-here"
export ASC_KEY_ID="your-key-id-here"
export ASC_KEY_PATH="/path/to/AuthKey_XXXXXXXXXX.p8"
export BUNDLE_ID="com.treerat.tree-rat"
EOF
chmod 600 ~/tree_rat_secrets.env
```

- [ ] Tell agent: "Credentials ready at ~/tree_rat_secrets.env"

---

## 🤖 Agent Tasks (Automated)

Once you provide credentials:

- [ ] Update Bundle ID in project
- [ ] Build release IPA (`flutter build ipa --release`)
- [ ] Upload to App Store Connect
- [ ] Confirm upload successful

---

## 📱 Final Steps (After Processing)

**Wait for Apple** (10-30 minutes):
- [ ] Check App Store Connect → TestFlight
- [ ] Wait for "Processing" → "Ready to Test"

**Add Testers**:
- [ ] TestFlight → Internal Testing
- [ ] Add tester emails
- [ ] They receive invite

**Test on Device**:
- [ ] Install TestFlight app from App Store
- [ ] Open invite email
- [ ] Install Tree Rat
- [ ] Grant camera permission
- [ ] Test detection overlay

---

## Need Help?

See full guide: `docs/testflight-deployment-guide.md`

## Timeline

- Your setup: ~10 minutes
- Agent build/upload: ~15 minutes  
- Apple processing: ~20 minutes
- **Total**: ~45 minutes to TestFlight ready
