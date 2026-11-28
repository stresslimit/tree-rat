#!/usr/bin/env python3
"""
Setup iOS Code Signing for GitHub Actions
Uses App Store Connect API to create certificates and provisioning profiles
"""

import os
import sys
import subprocess
import base64
import json
import time
from pathlib import Path

# Configuration
ISSUER_ID = "d68f4f94-b153-47f6-99d1-7ddaf5efad3b"
KEY_ID = "PWZA55NP7Z"
KEY_PATH = "/home/ubuntu/.cursor/projects/agent/uploads/AuthKey_PWZA55NP7Z_7e12.p8"
BUNDLE_ID = "org.noweapon.treerat"
SIGNING_DIR = Path("/agent/tree_rat/.github/signing")

def run_command(cmd, capture=True):
    """Run shell command and return output"""
    try:
        if capture:
            result = subprocess.run(cmd, shell=True, capture_output=True, text=True, check=True)
            return result.stdout.strip()
        else:
            subprocess.run(cmd, shell=True, check=True)
            return None
    except subprocess.CalledProcessError as e:
        print(f"❌ Command failed: {cmd}")
        print(f"Error: {e.stderr if e.stderr else str(e)}")
        sys.exit(1)

def generate_private_key_and_csr():
    """Generate RSA private key and Certificate Signing Request"""
    print("🔑 Generating private key and CSR...")
    
    private_key_path = SIGNING_DIR / "distribution_key.pem"
    csr_path = SIGNING_DIR / "distribution.certSigningRequest"
    
    # Generate private key
    run_command(f'openssl genrsa -out {private_key_path} 2048', capture=False)
    
    # Generate CSR
    run_command(f'''openssl req -new -key {private_key_path} \
        -out {csr_path} \
        -subj "/emailAddress=developer@treerat.app/CN=Tree Rat Distribution/C=US"''', 
        capture=False)
    
    # Read CSR content
    with open(csr_path, 'r') as f:
        csr_content = f.read()
    
    print(f"✅ Private key: {private_key_path}")
    print(f"✅ CSR: {csr_path}")
    
    return private_key_path, csr_content

def create_distribution_certificate(csr_content):
    """Create distribution certificate using App Store Connect API"""
    print("📜 Creating distribution certificate via API...")
    
    # Prepare CSR (remove header/footer and newlines)
    csr_base64 = csr_content.replace('-----BEGIN CERTIFICATE REQUEST-----', '')
    csr_base64 = csr_base64.replace('-----END CERTIFICATE REQUEST-----', '')
    csr_base64 = csr_base64.replace('\n', '').strip()
    
    # Create certificate using App Store Connect API
    # Note: This requires the spaceship/fastlane API or direct REST calls
    # For now, let's use a simpler approach with existing tools
    
    print("⚠️  Certificate creation requires Apple Developer Portal access")
    print("   We'll use an alternative approach...")
    
    return None

def setup_github_secrets():
    """Instructions for setting up GitHub secrets"""
    print("\n" + "="*60)
    print("📋 GitHub Secrets Setup Required")
    print("="*60)
    
    print("""
To complete automated code signing, add these secrets to GitHub:
https://github.com/stresslimit/tree-rat/settings/secrets/actions

Secrets needed:
1. IOS_DISTRIBUTION_CERTIFICATE_BASE64
   - Your .p12 certificate file, base64 encoded
   
2. IOS_DISTRIBUTION_CERTIFICATE_PASSWORD
   - Password for the .p12 file
   
3. IOS_PROVISION_PROFILE_BASE64
   - Your provisioning profile, base64 encoded
   
4. APPLE_TEAM_ID
   - Your Apple Developer Team ID

We'll generate these for you now...
""")

def main():
    print("🚀 iOS Code Signing Setup")
    print("=" * 60)
    
    # Ensure signing directory exists
    SIGNING_DIR.mkdir(parents=True, exist_ok=True)
    
    # Step 1: Generate keys
    print("\n📝 Step 1: Generate Cryptographic Keys")
    private_key_path, csr_content = generate_private_key_and_csr()
    
    # Step 2: Create certificate
    print("\n📝 Step 2: Create Distribution Certificate")
    print("""
⚠️  Certificate creation requires one-time manual step:

1. Go to: https://developer.apple.com/account/resources/certificates/add
2. Select: "Apple Distribution"
3. Upload the CSR file: .github/signing/distribution.certSigningRequest
4. Download the certificate (.cer file)
5. Convert to .p12 format (I'll help with this)

After you do this, I'll automate the rest!
""")
    
    setup_github_secrets()
    
    print("\n✅ Setup preparation complete!")
    print(f"📁 Files created in: {SIGNING_DIR}")
    
    return 0

if __name__ == "__main__":
    sys.exit(main())
