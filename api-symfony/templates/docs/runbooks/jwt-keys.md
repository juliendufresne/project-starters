# JWT Key Management

Covers key pair generation for local development.

---

## Key pair generation

Generate an RSA key pair outside Docker using OpenSSL:

```bash
# Create a local working directory (not inside the repo — keys must not be committed)
mkdir -p /tmp/jwt-keys && cd /tmp/jwt-keys

# Generate private key with passphrase
openssl genrsa -aes256 -passout pass:"$JWT_PASSPHRASE" -out private.pem 4096

# Extract public key
openssl rsa -in private.pem -passin pass:"$JWT_PASSPHRASE" -pubout -out public.pem
```

Choose a strong random passphrase:

```bash
JWT_PASSPHRASE="$(openssl rand -hex 32)"
echo "Passphrase: $JWT_PASSPHRASE"
```

---

## Local development

Keys for local development are stored in `config/jwt/` (gitignored):

```bash
make jwt-keys        # generates config/jwt/private.pem and config/jwt/public.pem
make install         # runs jwt-keys as part of the full setup flow
```

The passphrase for local dev is committed in `.env` (`JWT_PASSPHRASE`). It is
harmless without the private key and is never used in production.
