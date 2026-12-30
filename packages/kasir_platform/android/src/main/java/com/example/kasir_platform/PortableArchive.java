package com.example.kasir_platform;

import com.google.crypto.tink.subtle.AesGcmHkdfStreaming;
import java.io.*;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.*;
import java.util.zip.*;

/** ZIP is streamed inside Tink AEAD: neither a plaintext database nor a
 * plaintext ZIP is written. Extraction authenticates through EOF before its
 * directory is returned; fixed member names and byte budgets prevent traversal
 * and decompression bombs. Untrusted file names never become filesystem paths.
 */
final class PortableArchive {
    private static final byte[] AAD = "kasir-portable-archive-v1".getBytes(StandardCharsets.UTF_8);
    private static final Set<String> NAMES = Set.of("manifest.json","database.db","logo.png","photos.bin");
    private static byte[] keyBytes(String hex) throws IOException {
        if (hex == null || !hex.matches("[0-9a-fA-F]{64}")) throw new IOException("Invalid recovery code");
        byte[] key = new byte[32];
        for (int i=0;i<32;i++) key[i]=(byte)Integer.parseInt(hex.substring(i*2,i*2+2),16);
        return key;
    }
    private static AesGcmHkdfStreaming primitive(String hex) throws Exception {
        byte[] key = keyBytes(hex);
        try { return new AesGcmHkdfStreaming(key,"HmacSha256",32,65536,0); }
        finally { Arrays.fill(key,(byte)0); }
    }
    private static byte[] header(String marker) throws IOException {
        String route = switch (marker) {
            case "A", "B" -> "1/" + marker;
            case "A2" -> "2/A";
            case "B2" -> "2/B";
            case "L2" -> "2/L";
            default -> throw new IOException("Unknown archive mode");
        };
        return ("SKYBEE-KASIR/" + route + "\n").getBytes(StandardCharsets.US_ASCII);
    }

    private static byte[] readHeader(BufferedInputStream file, String expected, String key) throws IOException {
        file.mark(17);
        byte[] bytes = new byte[17];
        new DataInputStream(file).readFully(bytes);
        if ((bytes[0] & 255) == 40 && (expected == null || "legacy".equals(expected))) {
            file.reset();
            return AAD;
        }
        for (String marker : new String[]{"A", "B", "A2", "B2", "L2"}) {
            if (Arrays.equals(bytes, header(marker)) && (expected == null || marker.equals(expected))) {
                if ("B2".equals(marker)) {
                    byte[] seed = new byte[32];
                    byte[] supplied = keyBytes(key);
                    try {
                        new DataInputStream(file).readFully(seed);
                        if (!MessageDigest.isEqual(seed, supplied)) {
                            throw new IOException("Changed archive material");
                        }
                        return portableHeader(bytes, seed);
                    } finally {
                        Arrays.fill(seed, (byte) 0);
                        Arrays.fill(supplied, (byte) 0);
                    }
                }
                return bytes;
            }
        }
        throw new IOException("Unknown or changed archive mode");
    }

    private static byte[] portableHeader(byte[] marker, byte[] seed) {
        byte[] result = Arrays.copyOf(marker, marker.length + seed.length);
        System.arraycopy(seed, 0, result, marker.length, seed.length);
        return result;
    }

    static void pack(File output, String key, String manifest, Map<String,File> files) throws Exception {
        pack(output, key, manifest, files, null);
    }
    static void pack(File output, String key, String manifest, Map<String,File> files, String marker) throws Exception {
        if (output.exists() || manifest.getBytes(StandardCharsets.UTF_8).length>65536 ||
            !files.containsKey("database.db") || files.containsKey("manifest.json") || !NAMES.containsAll(files.keySet())) throw new IOException("Invalid archive members");
        byte[] header = marker == null ? AAD : header(marker);
        if ("B2".equals(marker)) {
            byte[] seed = keyBytes(key);
            try { header = portableHeader(header, seed); }
            finally { Arrays.fill(seed, (byte) 0); }
        }
        try (FileOutputStream file=new FileOutputStream(output)) {
            if (marker != null) file.write(header);
            packPayload(file, key, manifest, files, header);
        } catch(Exception error) { output.delete();throw error; }
        try(RandomAccessFile file=new RandomAccessFile(output,"rw")){file.getFD().sync();}
    }

    private static void packPayload(OutputStream file, String key, String manifest, Map<String,File> files, byte[] aad) throws Exception {
        try (OutputStream encrypted=primitive(key).newEncryptingStream(file,aad);
             ZipOutputStream zip=new ZipOutputStream(encrypted)) {
            zip.putNextEntry(new ZipEntry("manifest.json"));
            zip.write(manifest.getBytes(StandardCharsets.UTF_8)); zip.closeEntry();
            byte[] buffer=new byte[65536];
            for (Map.Entry<String,File> member:files.entrySet()) {
                ZipEntry entry = new ZipEntry(member.getKey());
                if (member.getKey().equals("photos.bin")) {
                    // Already authenticated binary. Known size and CRC avoid
                    // a data descriptor and an extra deflate pass on Android.
                    CRC32 crc = new CRC32();
                    long length = 0;
                    try (InputStream source = new FileInputStream(member.getValue())) {
                        int n;
                        while ((n = source.read(buffer)) != -1) {
                            crc.update(buffer, 0, n);
                            length += n;
                        }
                    }
                    entry.setMethod(ZipEntry.STORED);
                    entry.setSize(length);
                    entry.setCompressedSize(length);
                    entry.setCrc(crc.getValue());
                }
                zip.putNextEntry(entry);
                try (InputStream source=new FileInputStream(member.getValue())) {
                    int n;while((n=source.read(buffer))!=-1) zip.write(buffer,0,n);
                }
                zip.closeEntry();
            }
            Arrays.fill(buffer,(byte)0);
        }
    }
    static void unpack(File input, File output, String key, long budget) throws Exception {
        unpack(input, output, key, budget, null);
    }
    static void unpack(File input, File output, String key, long budget, String marker) throws Exception {
        if (output.exists() || budget<1 || !output.mkdirs()) throw new IOException("Extraction staging unavailable");
        Set<String> found=new HashSet<>();long total=0;
        try (BufferedInputStream file=new BufferedInputStream(new FileInputStream(input));
             InputStream decrypted=primitive(key).newDecryptingStream(file,readHeader(file,marker,key));
             ZipInputStream zip=new ZipInputStream(decrypted)) {
            byte[] buffer=new byte[65536];ZipEntry entry;
            while((entry=zip.getNextEntry())!=null) {
                String name=entry.getName();
                if (!NAMES.contains(name) || entry.isDirectory() || !found.add(name)) throw new IOException("Invalid archive member");
                long length=0;
                try(FileOutputStream target=new FileOutputStream(new File(output,name))) {
                    int n;while((n=zip.read(buffer))!=-1) {
                        length+=n;total+=n;
                        if(total>budget || (name.equals("manifest.json") && length>65536) ||
                            (name.equals("logo.png") && length>4194304)) throw new IOException("Archive size budget exceeded");
                        target.write(buffer,0,n);
                    }
                    target.getFD().sync();
                }
                zip.closeEntry();
            }
            if(!found.containsAll(Set.of("manifest.json","database.db"))) throw new IOException("Incomplete archive");
            // ZIP reaches its central directory before the encrypted stream's
            // authenticated final segment. Drain it, never accept early EOF.
            while(decrypted.read(buffer)!=-1) {}
            Arrays.fill(buffer,(byte)0);
        } catch(Exception error) {
            for(String name:NAMES) new File(output,name).delete();
            output.delete();throw error;
        }
    }
}
