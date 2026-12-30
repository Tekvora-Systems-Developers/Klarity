#!/usr/bin/env node
/**
 * Klarity Offline License Key Generator & Verifier (Ed25519)
 * Zero external dependencies — uses Node.js built-in `crypto`.
 *
 * Usage:
 *   1. Generate keypair once (keep private key secret, embed public key in Klarity):
 *      node scripts/generate-license.mjs --init-keys
 *
 *   2. Issue a license key when a customer purchases:
 *      node scripts/generate-license.mjs --email "alex@company.com" --plan personal --seats 1
 *
 *   3. Verify a license key:
 *      node scripts/generate-license.mjs --verify "KLR1...."
 */

import crypto from "node:crypto";
import fs from "node:fs";
import path from "node:path";

const KEYS_DIR = path.resolve(process.cwd(), ".keys");
const PRIV_PATH = path.join(KEYS_DIR, "klarity_ed25519_private.pem");
const PUB_PATH = path.join(KEYS_DIR, "klarity_ed25519_public.pem");

function parseArgs(argv) {
  const args = {};
  for (let i = 2; i < argv.length; i++) {
    const k = argv[i];
    if (k.startsWith("--")) {
      const key = k.slice(2);
      const next = argv[i + 1];
      if (!next || next.startsWith("--")) {
        args[key] = true;
      } else {
        args[key] = next;
        i++;
      }
    }
  }
  return args;
}

function initKeys() {
  fs.mkdirSync(KEYS_DIR, { recursive: true });
  if (fs.existsSync(PRIV_PATH)) {
    console.log("Keys already exist in .keys/ — skipping generation.");
    return;
  }
  const { publicKey, privateKey } = crypto.generateKeyPairSync("ed25519");
  const privPem = privateKey.export({ type: "pkcs8", format: "pem" });
  const pubPem = publicKey.export({ type: "spki", format: "pem" });
  const pubRaw = publicKey.export({ type: "spki", format: "der" }).subarray(-32).toString("base64");

  fs.writeFileSync(PRIV_PATH, privPem, { mode: 0o600 });
  fs.writeFileSync(PUB_PATH, pubPem, { mode: 0o644 });

  console.log("Generated Ed25519 keypair:");
  console.log("  Private (KEEP SECRET):", PRIV_PATH);
  console.log("  Public  (embed in app):", PUB_PATH);
  console.log("  Public Raw Base64 (for Swift CryptoKit):", pubRaw);
}

function issueLicense({ email, plan = "personal", seats = 1 }) {
  if (!email) {
    console.error("Error: --email is required.");
    process.exit(1);
  }
  if (!fs.existsSync(PRIV_PATH)) {
    console.error("Error: Private key not found. Run with --init-keys first.");
    process.exit(1);
  }
  const privateKey = crypto.createPrivateKey(fs.readFileSync(PRIV_PATH, "utf8"));
  const payloadObj = {
    v: 1,
    app: "com.tekvora.klarity",
    email: email.trim().toLowerCase(),
    plan,
    seats: Number(seats),
    issuedAt: new Date().toISOString().slice(0, 10)
  };
  const payloadB64 = Buffer.from(JSON.stringify(payloadObj), "utf8").toString("base64url");
  const signature = crypto.sign(null, Buffer.from(payloadB64, "utf8"), privateKey);
  const sigB64 = signature.toString("base64url");
  const licenseKey = `KLR1.${payloadB64}.${sigB64}`;

  console.log("\n=== Klarity License Issued ===");
  console.log("Customer :", payloadObj.email);
  console.log("Plan     :", payloadObj.plan, `(${payloadObj.seats} Mac${payloadObj.seats > 1 ? "s" : ""})`);
  console.log("Issued   :", payloadObj.issuedAt);
  console.log("\nLicense Key:\n" + licenseKey + "\n");
}

function verifyLicense(token) {
  if (!fs.existsSync(PUB_PATH)) {
    console.error("Error: Public key not found at", PUB_PATH);
    process.exit(1);
  }
  const parts = String(token).trim().split(".");
  if (parts.length !== 3 || parts[0] !== "KLR1") {
    console.error("Invalid license format.");
    process.exit(1);
  }
  const [, payloadB64, sigB64] = parts;
  const publicKey = crypto.createPublicKey(fs.readFileSync(PUB_PATH, "utf8"));
  const ok = crypto.verify(
    null,
    Buffer.from(payloadB64, "utf8"),
    publicKey,
    Buffer.from(sigB64, "base64url")
  );
  if (!ok) {
    console.error("INVALID signature.");
    process.exit(1);
  }
  const payload = JSON.parse(Buffer.from(payloadB64, "base64url").toString("utf8"));
  console.log("VALID Klarity License:", payload);
}

const args = parseArgs(process.argv);
if (args["init-keys"]) {
  initKeys();
} else if (args.verify) {
  verifyLicense(args.verify);
} else if (args.email) {
  issueLicense({ email: args.email, plan: args.plan || "personal", seats: args.seats || 1 });
} else {
  console.log("Usage:");
  console.log("  node scripts/generate-license.mjs --init-keys");
  console.log('  node scripts/generate-license.mjs --email "user@domain.com" --plan personal --seats 1');
  console.log('  node scripts/generate-license.mjs --verify "KLR1...."');
}
