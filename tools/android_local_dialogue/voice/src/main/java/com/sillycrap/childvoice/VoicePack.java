package com.sillycrap.childvoice;
import java.io.*;
import java.security.*;
import java.util.*;
import java.util.zip.*;

/** Strict import of the exact approved speech model, voice styles and English G2P data. */
final class VoicePack {
    static final Map<String,String> HASHES=new LinkedHashMap<>();
    static final Map<String,Long> SIZES=new LinkedHashMap<>();
    static {
        HASHES.put("model.onnx","7d5df8ecf7d4b1878015a32686053fd0eebe2bc377234608764cc0ef3636a6c5"); SIZES.put("model.onnx",325532387L);
        HASHES.put("af_bella.f32","f69d836209b78eb8c66e75e3cda491e26ea838a3674257e9d4e5703cbaf55c8b"); SIZES.put("af_bella.f32",522240L);
        HASHES.put("am_michael.f32","1d1f21dd8da39c30705cd4c75d039d265e9bc4a2a93ed09bc9e1b1225eb95ba1"); SIZES.put("am_michael.f32",522240L);
        HASHES.put("espeak-ng-data/en_dict","1053f74a34af38abb6fbd64b7838dacbc655a687c48ce1bb663d364a127b05de"); SIZES.put("espeak-ng-data/en_dict",168204L);
        HASHES.put("espeak-ng-data/phondata","a0b643b155cb6b12628d9e7865b57d9fca0d35844614f2594a5e009c80c80bb4"); SIZES.put("espeak-ng-data/phondata",554740L);
        HASHES.put("espeak-ng-data/phonindex","384e5fa6f714ba5356c58008249b78699c31c1ad044b243068d263fb806b7d73"); SIZES.put("espeak-ng-data/phonindex",43316L);
        HASHES.put("espeak-ng-data/phontab","1b40690667e1e9aa1ba5e5234773c799e7e72ea751426e5150423d53c3f24fa2"); SIZES.put("espeak-ng-data/phontab",58652L);
        HASHES.put("espeak-ng-data/intonations","031a105bf6bb2ebcd73a2c579ccfb42469b27266db0078af65ae298fd3588b21"); SIZES.put("espeak-ng-data/intonations",2312L);
        HASHES.put("espeak-ng-data/lang/gmw/en","4605d5330801de3641c6e366d15f129ea1f5ffbce8722642aba01ace07ab9c83"); SIZES.put("espeak-ng-data/lang/gmw/en",140L);
        HASHES.put("espeak-ng-data/lang/gmw/en-US","41534c2a22df5dd4f1052ff9e1a33a3ea7bff5a26b5c02bdad5ba8ddb7524704"); SIZES.put("espeak-ng-data/lang/gmw/en-US",257L);

    }
    static final String NARRATOR_FILE="am_fenrir.f32";
    static final long NARRATOR_SIZE=522240L;
    static final String NARRATOR_HASH="c27989f741f7ee34d273a39d8a595cc0837d35f5ced9a29b7cc162614616df43";
    static long size(){long n=NARRATOR_SIZE;for(long v:SIZES.values())n+=v;return n;}
    static boolean narratorPresent(File base) {
        File f=new File(base,NARRATOR_FILE);
        return f.isFile()&&f.length()==NARRATOR_SIZE;
    }
    static boolean narratorVerified(File base) throws Exception {
        if(!narratorPresent(base))return false;
        MessageDigest sha=MessageDigest.getInstance("SHA-256");
        try(InputStream in=new FileInputStream(new File(base,NARRATOR_FILE))){byte[] b=new byte[65536];int n;while((n=in.read(b))!=-1)sha.update(b,0,n);}
        return NARRATOR_HASH.equals(hex(sha.digest()));
    }
    static boolean present(File base) {
        for(Map.Entry<String,Long> e:SIZES.entrySet()) {
            File f=new File(base,e.getKey());
            if(!f.isFile() || f.length()!=e.getValue())return false;
        }
        return true;
    }
    static String hex(byte[] hash){
        StringBuilder b=new StringBuilder();
        for(byte x:hash)b.append(String.format(Locale.ROOT,"%02x",x&255));
        return b.toString();
    }
    static void unpack(InputStream source,File temporary) throws Exception {
        if(!temporary.mkdir()) throw new IOException("storage");
        Set<String> seen=new HashSet<>();
        try(ZipInputStream zip=new ZipInputStream(new BufferedInputStream(source))) {
            ZipEntry entry;byte[] bytes=new byte[65536];
            while((entry=zip.getNextEntry())!=null) {
                String name=entry.getName();
                if(entry.isDirectory() || (!HASHES.containsKey(name)&&!NARRATOR_FILE.equals(name)) || !seen.add(name)) throw new IOException("invalid pack filename");
                final long expectedSize=NARRATOR_FILE.equals(name)?NARRATOR_SIZE:SIZES.get(name);
                final String expectedHash=NARRATOR_FILE.equals(name)?NARRATOR_HASH:HASHES.get(name);
                File target=new File(temporary,name);
                File parent=target.getParentFile();if(!parent.isDirectory()&&!parent.mkdirs())throw new IOException("storage");
                MessageDigest digest=MessageDigest.getInstance("SHA-256");
                long total=0;
                try(FileOutputStream out=new FileOutputStream(target)) {
                    int read;
                    while((read=zip.read(bytes))!=-1) {
                        total+=read;if(total>expectedSize)throw new IOException("invalid file size");
                        digest.update(bytes,0,read);out.write(bytes,0,read);
                    }
                    out.getFD().sync();
                }
                if(total!=expectedSize || !hex(digest.digest()).equals(expectedHash))throw new IOException("invalid file hash");
                zip.closeEntry();
            }
        }
        if(!seen.containsAll(HASHES.keySet()))throw new IOException("incomplete pack");
    }
    static void remove(File f) {
        if(f.isDirectory()) {File[] files=f.listFiles();if(files!=null)for(File child:files)remove(child);}
        f.delete();
    }
}
