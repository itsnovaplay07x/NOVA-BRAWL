package games.novabrawl.lobby;
import android.security.keystore.KeyGenParameterSpec;
import android.security.keystore.KeyProperties;
import android.util.AtomicFile;
import java.io.*;
import java.security.KeyStore;
import java.nio.charset.StandardCharsets;
import java.util.Arrays;
import javax.crypto.*;
import javax.crypto.spec.GCMParameterSpec;

public final class NovaVault {
    private static final String ALIAS="nova.id.session.v1";
    private static SecretKey key() throws Exception {
        KeyStore store=KeyStore.getInstance("AndroidKeyStore");
        store.load(null);
        if (store.containsAlias(ALIAS)) return (SecretKey)store.getKey(ALIAS,null);
        KeyGenerator gen=KeyGenerator.getInstance("AES","AndroidKeyStore");
        gen.init(new KeyGenParameterSpec.Builder(ALIAS,KeyProperties.PURPOSE_ENCRYPT|KeyProperties.PURPOSE_DECRYPT)
            .setKeySize(256).setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE).build());
        return gen.generateKey();
    }
    public static synchronized String readVault(String dir) {
        AtomicFile file=new AtomicFile(new File(dir,"nova-session.bin"));
        try {
            byte[] bytes=file.readFully();
            Cipher c=Cipher.getInstance("AES/GCM/NoPadding");
            c.init(Cipher.DECRYPT_MODE,key(),new GCMParameterSpec(128,bytes,0,12));
            return new String(c.doFinal(bytes,12,bytes.length-12),StandardCharsets.UTF_8);
        } catch(FileNotFoundException ex){return "";}
          catch(Exception ex){return "!";}
    }
    public static synchronized boolean writeVault(String dir,String value){
        AtomicFile file=new AtomicFile(new File(dir,"nova-session.bin"));
        FileOutputStream out=null;
        try {
            if(value.isEmpty()){file.delete();return !file.getBaseFile().exists();}
            Cipher c=Cipher.getInstance("AES/GCM/NoPadding");
            c.init(Cipher.ENCRYPT_MODE,key());
            byte[] ciphertext=c.doFinal(value.getBytes(StandardCharsets.UTF_8));
            out=file.startWrite();
            out.write(c.getIV());
            out.write(ciphertext);
            file.finishWrite(out);
            out=null;
            return value.equals(readVault(dir));
        } catch(Exception ex){if(out!=null)file.failWrite(out);return false;}
    }
}
