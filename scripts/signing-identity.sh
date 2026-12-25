#!/bin/bash

# Prints the fingerprint of this Mac's local iSnap signing certificate, creating it
# the first time. macOS ties the Screen Recording permission to an app's signature,
# so signing every build with the same certificate keeps the permission after updates.
#
# The certificate is self-signed and is not added to the trusted certificates.
# Its private key stays in the login keychain.

set -euo pipefail

certificate_name="iSnap Local Signing"
keychain="${ISNAP_KEYCHAIN:-$(security login-keychain | sed -E 's/^[[:space:]]*"(.*)"[[:space:]]*$/\1/')}"

find_identity() {
    # Untrusted self-signed certificates only appear without -v.
    security find-identity -p codesigning "$keychain" \
        | awk -v name="\"$certificate_name\"" 'index($0, name) && !found { print $2; found = 1 }'
}

identity="$(find_identity)"

if [[ -z "$identity" ]]; then
    printf '%s\n' "Creating the \"$certificate_name\" certificate in your login keychain..." >&2

    work_dir="$(mktemp -d "${TMPDIR:-/tmp}/isnap-signing.XXXXXX")"
    trap 'rm -rf "$work_dir"' EXIT

    cat > "$work_dir/certificate.cnf" <<CONFIG
[req]
distinguished_name = subject
x509_extensions = extensions
prompt = no
[subject]
CN = $certificate_name
[extensions]
basicConstraints = critical,CA:false
keyUsage = critical,digitalSignature
extendedKeyUsage = critical,codeSigning
CONFIG

    # Use the system OpenSSL: other versions can write files that Keychain rejects.
    /usr/bin/openssl req -x509 -newkey rsa:2048 -nodes -sha256 -days 7300 \
        -config "$work_dir/certificate.cnf" \
        -keyout "$work_dir/key.pem" -out "$work_dir/certificate.pem" 2>/dev/null
    /usr/bin/openssl pkcs12 -export -name "$certificate_name" \
        -inkey "$work_dir/key.pem" -in "$work_dir/certificate.pem" \
        -out "$work_dir/identity.p12" -passout pass:isnap

    # Only codesign is allowed to use the key.
    security import "$work_dir/identity.p12" -k "$keychain" -P isnap -T /usr/bin/codesign >&2
    identity="$(find_identity)"
fi

if [[ ! "$identity" =~ ^[0-9A-F]{40}$ ]]; then
    printf '%s\n' "The local signing certificate could not be created or found." >&2
    exit 1
fi

printf '%s\n' "$identity"
