// Test helpers: signs user JWTs the way Supabase Auth does, with a key the test controls.
const b64url = (bytes: Uint8Array) =>
  btoa(String.fromCharCode(...bytes)).replaceAll("+", "-").replaceAll("/", "_").replace(/=+$/, "");
const encode = (value: unknown) => b64url(new TextEncoder().encode(JSON.stringify(value)));

export interface SigningKey {
  jwks: { keys: JsonWebKey[] };
  sign(sub: string): Promise<string>;
}

export async function newSigningKey(kid: string): Promise<SigningKey> {
  const pair = await crypto.subtle.generateKey({ name: "ECDSA", namedCurve: "P-256" }, true, [
    "sign",
    "verify",
  ]);
  const publicJwk = await crypto.subtle.exportKey("jwk", pair.publicKey);
  return {
    jwks: { keys: [{ ...publicJwk, kid, alg: "ES256", use: "sig" } as JsonWebKey] },
    async sign(sub) {
      const now = Math.floor(Date.now() / 1000);
      const header = encode({ alg: "ES256", typ: "JWT", kid });
      const payload = encode({
        sub,
        role: "authenticated",
        aud: "authenticated",
        iat: now,
        exp: now + 3600,
      });
      const signature = await crypto.subtle.sign(
        { name: "ECDSA", hash: "SHA-256" },
        pair.privateKey,
        new TextEncoder().encode(`${header}.${payload}`),
      );
      return `${header}.${payload}.${b64url(new Uint8Array(signature))}`;
    },
  };
}
