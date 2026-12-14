# OTPKI PKCS#11 broker on VM 490 (10.0.4.90:9443)

# The CardContact module remains local to the PicoHSM VM. Both UCM containers
# connect through OTPKI's native PKCS#11 client using separate mTLS identities.
# The broker owns the physical session pool and coordinates physical token login.
#
# The root and intermediate CAs share the physical PicoHSM token. Use distinct
# key labels/CKA_ID values; mTLS separates client identities but does not provide
# per-key authorization by itself.
#
# OTPKI native client v0.1.8 implements common PKCS#11 key, object, and signing
# operations. Some less-common functions return CKR_FUNCTION_NOT_SUPPORTED;
# validate the UCM workflows actually used before treating this as production-ready.
