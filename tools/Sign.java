import com.android.apksig.ApkSigner;
import com.android.apksig.ApkVerifier;
import java.io.File;
import java.io.FileInputStream;
import java.nio.file.Files;
import java.security.KeyStore;
import java.security.PrivateKey;
import java.security.cert.X509Certificate;
import java.util.Collections;

/** Signs an APK and checks the result. Arguments: input, output, keystore, password file. */
public class Sign {
    public static void main(String[] a) throws Exception {
        char[] pw = new String(Files.readAllBytes(new File(a[3]).toPath())).trim().toCharArray();
        KeyStore ks = KeyStore.getInstance("PKCS12");
        try (FileInputStream in = new FileInputStream(a[2])) { ks.load(in, pw); }
        String al = ks.aliases().nextElement();
        ApkSigner.SignerConfig sc = new ApkSigner.SignerConfig.Builder("catpet", (PrivateKey) ks.getKey(al, pw),
                Collections.singletonList((X509Certificate) ks.getCertificate(al))).build();
        new ApkSigner.Builder(Collections.singletonList(sc)).setInputApk(new File(a[0])).setOutputApk(new File(a[1])).build().sign();
        ApkVerifier.Result r = new ApkVerifier.Builder(new File(a[1])).build().verify();
        System.out.println("signature ok: " + r.isVerified() + ", v2 " + r.isVerifiedUsingV2Scheme() + ", errors " + r.getErrors());
        if (!r.isVerified()) System.exit(1);
    }
}
