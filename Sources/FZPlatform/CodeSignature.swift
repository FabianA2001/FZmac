import Foundation
import Security

/// Information about this app's own code signature.
public enum CodeSignature {
    /// True if the running app is ad-hoc signed (or unsigned). Ad-hoc identities change with every
    /// build, so macOS privacy grants (Accessibility) do not carry over to a rebuilt app.
    public static var isAdHoc: Bool {
        var code: SecCode?
        guard SecCodeCopySelf([], &code) == errSecSuccess, let code else { return true }
        var staticCode: SecStaticCode?
        guard SecCodeCopyStaticCode(code, [], &staticCode) == errSecSuccess, let staticCode else { return true }
        var info: CFDictionary?
        guard SecCodeCopySigningInformation(staticCode, SecCSFlags(rawValue: kSecCSSigningInformation), &info) == errSecSuccess,
              let dict = info as? [String: Any] else { return true }
        let flags = (dict[kSecCodeInfoFlags as String] as? NSNumber)?.uint32Value ?? 0
        let adhocFlag: UInt32 = 0x0002 // kSecCodeSignatureAdhoc
        return flags & adhocFlag != 0 || dict[kSecCodeInfoCertificates as String] == nil
    }

    /// Name of the signing certificate (leaf), or nil for ad-hoc.
    public static var signerName: String? {
        var code: SecCode?
        var staticCode: SecStaticCode?
        var info: CFDictionary?
        guard SecCodeCopySelf([], &code) == errSecSuccess, let code,
              SecCodeCopyStaticCode(code, [], &staticCode) == errSecSuccess, let staticCode,
              SecCodeCopySigningInformation(staticCode, SecCSFlags(rawValue: kSecCSSigningInformation), &info) == errSecSuccess,
              let dict = info as? [String: Any],
              let certs = dict[kSecCodeInfoCertificates as String] as? [SecCertificate], let leaf = certs.first
        else { return nil }
        return SecCertificateCopySubjectSummary(leaf) as String?
    }
}
